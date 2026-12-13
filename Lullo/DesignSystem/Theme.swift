import SwiftUI

/// Lullo "gece" tasarım dili: yumuşak, yuvarlak, akıcı.
enum Theme {
    static let skyTop = Color(red: 0.149, green: 0.165, blue: 0.447)     // #262A72
    static let skyMid = Color(red: 0.082, green: 0.094, blue: 0.259)     // #151842
    static let skyBottom = Color(red: 0.039, green: 0.043, blue: 0.133)  // #0A0B22
    static let cream = Color(red: 0.961, green: 0.902, blue: 0.784)      // #F5E6C8
    static let lavender = Color(red: 0.725, green: 0.690, blue: 0.910)   // #B9B0E8
    static let mist = Color(red: 0.812, green: 0.784, blue: 0.941)       // #CFC8F0
    static let ink = Color(red: 0.106, green: 0.114, blue: 0.322)        // #1B1D52
    static let glass = Color.white.opacity(0.07)
    static let glassStrong = Color.white.opacity(0.12)

    static let spring = Animation.spring(response: 0.5, dampingFraction: 0.82)

    /// Her hazır miks için sabit, yumuşak bir gradyan.
    static func gradient(for id: String) -> LinearGradient {
        let palettes: [(Color, Color)] = [
            (Color(red: 0.29, green: 0.31, blue: 0.66), Color(red: 0.16, green: 0.18, blue: 0.43)),
            (Color(red: 0.18, green: 0.43, blue: 0.55), Color(red: 0.11, green: 0.24, blue: 0.37)),
            (Color(red: 0.45, green: 0.30, blue: 0.62), Color(red: 0.22, green: 0.15, blue: 0.40)),
            (Color(red: 0.55, green: 0.36, blue: 0.45), Color(red: 0.27, green: 0.16, blue: 0.30)),
            (Color(red: 0.22, green: 0.45, blue: 0.42), Color(red: 0.10, green: 0.25, blue: 0.27)),
            (Color(red: 0.36, green: 0.38, blue: 0.72), Color(red: 0.20, green: 0.16, blue: 0.42)),
        ]
        let index = id.unicodeScalars.reduce(0) { $0 &+ Int($1.value) } % palettes.count
        let (a, b) = palettes[index]
        return LinearGradient(colors: [a, b], startPoint: .topLeading, endPoint: .bottomTrailing)
    }
}

// MARK: - Arka plan

/// Yavaşça süzülen ışık lekeleri ve hafifçe parlayan yıldızlarla gece gökyüzü.
struct NightBackground: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private static let stars: [(x: Double, y: Double, r: Double, phase: Double)] = {
        var g = SeededGenerator(seed: 7)
        return (0..<46).map { _ in
            (Double.random(in: 0...1, using: &g), Double.random(in: 0...0.75, using: &g),
             Double.random(in: 0.6...1.8, using: &g), Double.random(in: 0...6.28, using: &g))
        }
    }()

    var body: some View {
        TimelineView(.animation(minimumInterval: 1 / 20, paused: reduceMotion)) { context in
            let t = reduceMotion ? 0 : context.date.timeIntervalSinceReferenceDate
            Canvas { ctx, size in
                ctx.fill(Path(CGRect(origin: .zero, size: size)), with: .linearGradient(
                    Gradient(colors: [Theme.skyTop, Theme.skyMid, Theme.skyBottom]),
                    startPoint: .zero, endPoint: CGPoint(x: 0, y: size.height)))

                // Süzülen yumuşak ışıklar
                var glow = ctx
                glow.addFilter(.blur(radius: 70))
                let blobs: [(Color, Double, Double, Double, Double)] = [
                    (Theme.lavender.opacity(0.30), 0.80, 0.10, 0.06, 0.5),
                    (Color(red: 0.30, green: 0.45, blue: 0.85).opacity(0.22), 0.15, 0.35, 0.05, 1.7),
                    (Theme.lavender.opacity(0.14), 0.55, 0.75, 0.04, 3.1),
                ]
                for (color, bx, by, speed, phase) in blobs {
                    let x = size.width * (bx + 0.08 * sin(t * speed + phase))
                    let y = size.height * (by + 0.05 * cos(t * speed * 0.8 + phase))
                    let d = size.width * 0.9
                    glow.fill(Path(ellipseIn: CGRect(x: x - d / 2, y: y - d / 2, width: d, height: d)),
                              with: .color(color))
                }

                // Yıldızlar
                for s in Self.stars {
                    let twinkle = 0.35 + 0.45 * (0.5 + 0.5 * sin(t * 0.9 + s.phase))
                    let rect = CGRect(x: s.x * size.width, y: s.y * size.height, width: s.r * 2, height: s.r * 2)
                    ctx.fill(Path(ellipseIn: rect), with: .color(Theme.cream.opacity(twinkle)))
                }
            }
        }
        .ignoresSafeArea()
        .accessibilityHidden(true)
    }
}

/// Yıldız konumlarının her açılışta aynı kalması için.
struct SeededGenerator: RandomNumberGenerator {
    private var state: UInt64
    init(seed: UInt64) { state = seed &+ 0x9E3779B97F4A7C15 }
    mutating func next() -> UInt64 {
        state &+= 0x9E3779B97F4A7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58476D1CE4E5B9
        z = (z ^ (z >> 27)) &* 0x94D049BB133111EB
        return z ^ (z >> 31)
    }
}

// MARK: - Akıcı düzen

/// Öğeleri satır satır, sığdığı kadar dizen ve taşanı alt satıra akıtan düzen.
struct FlowLayout: Layout {
    var spacing: CGFloat = 10
    var lineSpacing: CGFloat = 10
    var centered = false

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width ?? .infinity
        let rows = arrange(subviews, width: width)
        let height = rows.reduce(0) { $0 + $1.height } + lineSpacing * CGFloat(max(rows.count - 1, 0))
        let used = rows.map(\.width).max() ?? 0
        return CGSize(width: proposal.width ?? used, height: height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var y = bounds.minY
        for row in arrange(subviews, width: bounds.width) {
            var x = bounds.minX + (centered ? (bounds.width - row.width) / 2 : 0)
            for (index, size) in row.items {
                subviews[index].place(at: CGPoint(x: x, y: y + (row.height - size.height) / 2),
                                      proposal: ProposedViewSize(size))
                x += size.width + spacing
            }
            y += row.height + lineSpacing
        }
    }

    private struct Row { var items: [(Int, CGSize)] = []; var width: CGFloat = 0; var height: CGFloat = 0 }

    private func arrange(_ subviews: Subviews, width: CGFloat) -> [Row] {
        var rows: [Row] = [Row()]
        for (i, view) in subviews.enumerated() {
            let size = view.sizeThatFits(ProposedViewSize(width: width, height: nil))
            let needed = rows[rows.count - 1].items.isEmpty ? size.width : rows[rows.count - 1].width + spacing + size.width
            if needed > width, !rows[rows.count - 1].items.isEmpty {
                rows.append(Row())
            }
            var row = rows[rows.count - 1]
            row.width = row.items.isEmpty ? size.width : row.width + spacing + size.width
            row.height = max(row.height, size.height)
            row.items.append((i, size))
            rows[rows.count - 1] = row
        }
        return rows.filter { !$0.items.isEmpty }
    }
}

// MARK: - Bileşenler

/// Kapsül biçimli, sürüklenebilir yumuşak ses düzeyi kontrolü.
struct SoftSlider: View {
    @Binding var value: Float
    var tint: Color = Theme.ink

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(tint.opacity(0.18))
                Capsule().fill(tint.opacity(0.75))
                    .frame(width: max(8, geo.size.width * CGFloat(value)))
            }
            .contentShape(Rectangle())
            .gesture(DragGesture(minimumDistance: 0).onChanged { g in
                value = Float(min(max(g.location.x / geo.size.width, 0), 1))
            })
        }
        .frame(height: 8)
        .padding(.vertical, 8)
        .accessibilityElement()
        .accessibilityLabel(Text("accessibility.volume"))
        .accessibilityValue(Text(value, format: .percent.precision(.fractionLength(0))))
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment: value = min(value + 0.1, 1)
            case .decrement: value = max(value - 0.1, 0)
            @unknown default: break
            }
        }
    }
}

/// Ekranların başındaki büyük, yumuşak başlık.
struct ScreenHeader: View {
    let eyebrow: Text?
    let title: Text

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            if let eyebrow {
                eyebrow.font(.subheadline.weight(.medium)).foregroundStyle(Theme.lavender)
            }
            title.font(.largeTitle.weight(.semibold)).foregroundStyle(Theme.cream)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 22)
        .padding(.top, 12)
    }
}

/// Krem renkli ana eylem düğmesi.
struct CreamButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundStyle(Theme.ink)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 17)
            .background(Theme.cream, in: Capsule())
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(Theme.spring, value: configuration.isPressed)
    }
}

/// Basınca hafifçe küçülen yumuşak dokunuş.
struct SoftPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.95 : 1)
            .animation(Theme.spring, value: configuration.isPressed)
    }
}

extension View {
    /// iPad gibi geniş ekranlarda içeriği ortada okunur genişlikte tutar; iPhone'da etkisi yoktur.
    func readableWidth(_ maxWidth: CGFloat = 680) -> some View {
        frame(maxWidth: maxWidth).frame(maxWidth: .infinity)
    }

    /// Yumuşak cam kart zemini.
    func glassCard(cornerRadius: CGFloat = 26) -> some View {
        background(Theme.glass, in: RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
    }

    /// Kaydırırken öğelerin yumuşakça belirip kaybolması.
    func softScrollTransition() -> some View {
        scrollTransition(.interactive, axis: .vertical) { content, phase in
            content
                .opacity(phase.isIdentity ? 1 : 0.35)
                .scaleEffect(phase.isIdentity ? 1 : 0.94)
                .blur(radius: phase.isIdentity ? 0 : 2)
        }
    }
}
