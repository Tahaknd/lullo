import SwiftUI
import RevenueCat

/// Lullo'nun kendi paywall'ı. Başlık, kullanıcının dokunduğu sese ya da onboarding'de seçtiği hedefe göre değişir;
/// deneme varsa ne zaman hatırlatılacağı ve ne zaman ücret alınacağı tarihiyle yazar.
/// (1.0.3 ve öncesi RevenueCat panelindeki şablonu kullanır.)
struct PaywallSheet: View {
    let context: PaywallContext
    @Environment(\.dismiss) private var dismiss
    @Environment(AppModel.self) private var model
    @State private var store = PaywallStore()
    @State private var selected: PaywallPlan.Kind = .yearly
    @State private var isWorking = false
    @State private var message: String?

    var body: some View {
        VStack(spacing: 0) {
            GeometryReader { geo in
            ScrollView {
                VStack(spacing: 22) {
                    header
                    benefits
                    if case .ready(let plans) = store.state {
                        // Küçük ekranda (SE) planlar kaydırmadan görünsün; takvim altına iner.
                        if geo.size.height < 560 {
                            planList(plans)
                            timeline(plans)
                        } else {
                            timeline(plans)
                            planList(plans)
                        }
                    }
                }
                .padding(.horizontal, 22)
                .padding(.top, 44)
                .padding(.bottom, 16)
                .frame(minHeight: geo.size.height)   // iPad'de içerik üstte yığılmasın
            }
            .scrollIndicators(.hidden)
            .scrollBounceBehavior(.basedOnSize)
            .mask(LinearGradient(stops: [.init(color: .black, location: 0.95), .init(color: .clear, location: 1)],
                                 startPoint: .top, endPoint: .bottom))
            }

            footer
                .padding(.horizontal, 22)
                .padding(.bottom, 8)
        }
        .readableWidth(560)
        .background(NightBackground())
        .overlay(alignment: .topTrailing) { closeButton }
        .fontDesign(.rounded)
        .preferredColorScheme(.dark)
        .task { await load() }
        .onAppear {
            model.shownPaywall = context
            model.paywallConverted = false
            Analytics.track(.paywallViewed, properties)
        }
        .alert(message ?? "", isPresented: Binding(get: { message != nil }, set: { if !$0 { message = nil } })) {}
        // Paywall açıkken eski bir Lifetime satın alımı senkronlanırsa, gereksiz ikinci ödemeyi önlemek için kapat.
        .onChange(of: model.entitlements.isLifetime, initial: true) { _, isLifetime in
            if isLifetime { dismiss() }
        }
    }

    // MARK: Bölümler

    @ViewBuilder private func timeline(_ plans: [PaywallPlan]) -> some View {
        if let plan = plan(in: plans), let days = plan.trialDays {
            TrialTimeline(days: days, price: plan.price).transition(.opacity)
        }
    }

    private func planList(_ plans: [PaywallPlan]) -> some View {
        VStack(spacing: 10) {
            ForEach(plans) { plan in
                PlanRow(plan: plan, isSelected: plan.kind == selected) {
                    withAnimation(Theme.spring) { selected = plan.kind }
                }
            }
        }
    }

    private var header: some View {
        VStack(spacing: 14) {
            Image(systemName: "moon.stars.fill")
                .font(.system(size: 40))
                .foregroundStyle(Theme.cream)
                .accessibilityHidden(true)
            headline
                .font(.title.weight(.semibold))
                .foregroundStyle(Theme.cream)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var headline: Text {
        if let subject = model.paywallSubject { return Text("paywall.headline.keep_listening \(subject.name)") }
        switch context {
        case .layerLimit: return Text("paywall.headline.layer_limit")
        case .timerLimit: return Text("paywall.headline.timer_limit")
        case .mixLimit: return Text("paywall.headline.mix_limit")
        default:
            return Text(LocalizedStringResource(stringLiteral: "paywall.headline.goal.\(model.primaryGoal.rawValue)"))
        }
    }

    private var benefits: some View {
        VStack(alignment: .leading, spacing: 10) {
            benefit("speaker.wave.2.fill", Text("paywall.benefit.sounds \(model.catalog.sounds.count)"))
            benefit("square.stack.3d.up.fill", Text("paywall.benefit.layers"))
            benefit("moon.zzz.fill", Text("paywall.benefit.timer"))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func benefit(_ icon: String, _ text: Text) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon).foregroundStyle(Theme.lavender).frame(width: 26)
            text.foregroundStyle(Theme.mist).fixedSize(horizontal: false, vertical: true)
        }
        .font(.subheadline.weight(.medium))
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder private var footer: some View {
        VStack(spacing: 12) {
            switch store.state {
            case .loading:
                ProgressView().tint(Theme.cream).frame(height: 56)
            case .failed:
                Text("paywall.unavailable").font(.footnote).foregroundStyle(Theme.mist)
                Button { Task { await load() } } label: { Text("paywall.retry") }.buttonStyle(CreamButtonStyle())
            case .ready(let plans):
                if let plan = plan(in: plans) {
                    terms(for: plan)
                        .font(.footnote)
                        .foregroundStyle(Theme.mist)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                    Button { Task { await purchase(plan) } } label: {
                        ZStack {
                            cta(for: plan).opacity(isWorking ? 0 : 1)
                            if isWorking { ProgressView().tint(Theme.ink) }
                        }
                    }
                    .buttonStyle(CreamButtonStyle())
                    .disabled(isWorking)
                }
            }
            FlowLayout(spacing: 18, lineSpacing: 6, centered: true) {
                Button { Task { await restore() } } label: { Text("settings.restore") }.disabled(isWorking)
                Link(destination: URL(string: "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/")!) {
                    Text("settings.terms")
                }
                Link(destination: URL(string: "https://tahaknd.github.io/lullo/privacy/")!) { Text("settings.privacy") }
            }
            .font(.caption)
            .foregroundStyle(Theme.mist.opacity(0.8))
            .tint(Theme.mist.opacity(0.8))
        }
        .padding(.top, 10)
    }

    private func terms(for plan: PaywallPlan) -> Text {
        switch plan.kind {
        case .lifetime: Text("paywall.terms.lifetime")
        case .weekly: Text("paywall.terms.weekly \(plan.price)")
        case .yearly: plan.trialDays == nil ? Text("paywall.terms.yearly \(plan.price)")
                                            : Text("paywall.terms.trial \(plan.price)")
        }
    }

    private func cta(for plan: PaywallPlan) -> Text {
        if plan.trialDays != nil { return Text("paywall.cta.trial") }
        return plan.kind == .lifetime ? Text("paywall.cta.lifetime") : Text("paywall.cta.subscribe")
    }

    private var closeButton: some View {
        Button { dismiss() } label: {
            Image(systemName: "xmark")
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(Theme.cream.opacity(0.8))
                .frame(width: 36, height: 36)
                .background(.white.opacity(0.1), in: Circle())
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .accessibilityLabel(Text("common.close"))
        .padding(.trailing, 12)
        .padding(.top, 4)
    }

    // MARK: Eylemler

    private func plan(in plans: [PaywallPlan]) -> PaywallPlan? {
        plans.first { $0.kind == selected } ?? plans.first
    }

    private func load() async {
        await store.load()
        if case .ready(let plans) = store.state, let first = plan(in: plans) { selected = first.kind }
    }

    private var properties: [String: Any] {
        var result: [String: Any] = ["context": context.rawValue, "goal": model.primaryGoal.rawValue, "design": "native_v1"]
        if let subject = model.paywallSubject { result["subject"] = subject.id }
        return result
    }

    private func purchase(_ plan: PaywallPlan) async {
        guard let package = plan.package, !isWorking else { return }
        isWorking = true
        defer { isWorking = false }
        var event = properties
        event["product_id"] = package.storeProduct.productIdentifier
        Analytics.track(.purchaseStarted, event)
        do {
            let result = try await Purchases.shared.purchase(package: package)
            guard !result.userCancelled else { Analytics.track(.purchaseCancelled, event); return }
            model.entitlements.apply(result.customerInfo)
            model.paywallConverted = true
            let premium = result.customerInfo.entitlements[RevenueCatEntitlementService.entitlementId]
            let isTrial = premium?.isActive == true && premium?.periodType == .trial
            event["trial"] = isTrial
            Analytics.track(.purchaseCompleted, event)
            if isTrial { Task { await TrialReminder.schedule(trialDays: plan.trialDays ?? 3) } }
            model.playPurchasedSubject()
            dismiss()
        } catch {
            event["error_code"] = (error as NSError).code
            Analytics.track(.purchaseFailed, event)
            message = error.localizedDescription
        }
    }

    private func restore() async {
        guard !isWorking else { return }
        isWorking = true
        defer { isWorking = false }
        do {
            try await model.entitlements.restore()
            model.paywallConverted = model.entitlements.isPremium
            Analytics.track(.restoreCompleted, ["is_premium": model.entitlements.isPremium])
            if model.entitlements.isPremium {
                model.playPurchasedSubject()
                dismiss()
            } else { message = String(localized: "settings.restore_none") }
        } catch { message = String(localized: "settings.restore_failed") }
    }
}

/// Bugün → hatırlatma → ilk ücret. Tarihler TrialReminder ile aynı hesaptan gelir.
private struct TrialTimeline: View {
    let days: Int
    let price: String

    private func date(_ offset: Int) -> Text {
        Text(Calendar.current.date(byAdding: .day, value: offset, to: .now) ?? .now, format: .dateTime.day().month(.wide))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            step("lock.open.fill", Text("paywall.timeline.today"), Text("paywall.timeline.today_body"))
            if days > 1 { step("bell.fill", date(days - 1), Text("paywall.timeline.reminder_body")) }
            step("creditcard.fill", date(days), Text("paywall.timeline.charge_body \(price)"))
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassCard()
    }

    private func step(_ icon: String, _ title: Text, _ detail: Text) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon)
                .font(.footnote)
                .foregroundStyle(Theme.ink)
                .frame(width: 28, height: 28)
                .background(Theme.lavender, in: Circle())
            VStack(alignment: .leading, spacing: 2) {
                title.font(.subheadline.weight(.semibold)).foregroundStyle(Theme.cream)
                detail.font(.footnote).foregroundStyle(Theme.mist)
            }
            .fixedSize(horizontal: false, vertical: true)
        }
        .accessibilityElement(children: .combine)
    }
}

private struct PlanRow: View {
    let plan: PaywallPlan
    let isSelected: Bool
    let onTap: () -> Void

    private var title: LocalizedStringKey {
        switch plan.kind {
        case .yearly: "paywall.plan.yearly"
        case .weekly: "paywall.plan.weekly"
        case .lifetime: "paywall.plan.lifetime"
        }
    }

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 12) {
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .font(.title3)
                    .foregroundStyle(isSelected ? Theme.cream : Theme.lavender.opacity(0.5))
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(.body.weight(.semibold)).foregroundStyle(Theme.cream)
                    if plan.trialDays != nil {
                        Text("paywall.plan.free_trial").font(.caption).foregroundStyle(Theme.lavender)
                    } else if plan.kind == .lifetime {
                        Text("paywall.plan.pay_once").font(.caption).foregroundStyle(Theme.lavender)
                    }
                }
                Spacer(minLength: 8)
                VStack(alignment: .trailing, spacing: 2) {
                    Text(plan.price).font(.body.weight(.semibold)).foregroundStyle(Theme.cream)
                    if let monthly = plan.monthlyPrice {
                        Text("paywall.plan.per_month \(monthly)").font(.caption).foregroundStyle(Theme.mist)
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 13)
            .background(isSelected ? Theme.glassStrong : Theme.glass,
                        in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous)
                .strokeBorder(isSelected ? Theme.lavender : .clear, lineWidth: 1.5))
            .contentShape(Rectangle())
        }
        .buttonStyle(SoftPressStyle())
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
