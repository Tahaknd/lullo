#!/usr/bin/env python3
"""Compose captioned App Store screenshots (1320x2868) from raw simulator captures.

Usage: python3 scripts/make_store_screenshots.py          # iPhone 6.9" (1320x2868)
       python3 scripts/make_store_screenshots.py --ipad   # iPad 13" (2064x2752)
Reads Design/screenshots/raw[-ipad]/*.png, writes Design/screenshots/store[-ipad]/*.png via headless Chrome.
"""
import pathlib, subprocess, sys, tempfile

ROOT = pathlib.Path(__file__).resolve().parent.parent
RAW = ROOT / "Design/screenshots/raw"
OUT = ROOT / "Design/screenshots/store"
CHROME = "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
W, H = 1320, 2868

SLIDES = [
    ("01_mix", "Mix your perfect<br><em>sleep sound</em>", "1_mixer.png"),
    ("02_locked", "Plays all night,<br><em>even locked</em>", None),
    ("03_timer", "Fade out gently<br><em>as you drift off</em>", "3_timer.png"),
    ("04_mixes", "One-tap mixes for<br><em>sleep &amp; focus</em>", "4_mixes.png"),
    ("05_sounds", "25+ sounds,<br><em>endless noise</em>", "5_sounds.png"),
]

CSS = f"""
* {{ margin:0; padding:0; box-sizing:border-box; }}
html,body {{ width:{W}px; height:{H}px; overflow:hidden; }}
body {{
  font-family: -apple-system, 'SF Pro Display', 'Helvetica Neue', sans-serif;
  background: radial-gradient(1200px 900px at 80% 0%, #3A3A8C 0%, rgba(58,58,140,0) 60%),
              linear-gradient(180deg, #23266A 0%, #14163A 55%, #0B0C24 100%);
  color:#F5E6C8; position:relative;
}}
.star {{ position:absolute; border-radius:50%; background:#F5E6C8; }}
h1 {{ position:absolute; top:190px; left:0; right:0; text-align:center;
  font-size:118px; line-height:1.08; font-weight:700; letter-spacing:-2px; }}
h1 em {{ font-style:normal; color:#B9B0E8; }}
.phone {{ position:absolute; left:50%; top:560px; transform:translateX(-50%);
  width:1080px; height:2347px; border-radius:150px; padding:26px;
  background:#05060F; box-shadow:0 0 0 6px #2E3170, 0 60px 160px rgba(0,0,0,.65); }}
.screen {{ width:100%; height:100%; border-radius:126px; overflow:hidden; position:relative; }}
.screen img {{ width:100%; height:100%; display:block; }}
"""

STARS = "".join(
    f'<div class="star" style="left:{x}px;top:{y}px;width:{s}px;height:{s}px;opacity:{o}"></div>'
    for x, y, s, o in [(110,90,8,.8),(300,420,5,.5),(1180,140,10,.9),(1010,470,6,.6),
                       (620,70,5,.5),(70,600,6,.4),(1250,700,5,.5),(860,40,4,.6)])

LOCK = """
<div class="screen" style="background:
  radial-gradient(900px 700px at 70% 20%, #34357E 0%, rgba(52,53,126,0) 70%),
  linear-gradient(180deg,#1B1D52 0%,#0C0D29 100%);">
  <svg viewBox="0 0 1024 1024" style="position:absolute;left:760px;top:110px;width:200px;opacity:.9">
    <defs><mask id="c"><rect width="1024" height="1024" fill="black"/>
    <circle cx="448" cy="416" r="256" fill="white"/><circle cx="576" cy="333" r="230" fill="black"/></mask></defs>
    <rect width="1024" height="1024" fill="#F5E6C8" mask="url(#c)"/></svg>
  <div style="position:absolute;top:300px;width:100%;text-align:center;color:#F5E6C8">
    <div style="font-size:52px;font-weight:600;opacity:.85">Saturday, January 10</div>
    <div style="font-size:300px;font-weight:700;letter-spacing:-6px;line-height:1">23:47</div>
  </div>
  <div style="position:absolute;left:50px;right:50px;top:1180px;border-radius:70px;padding:56px 60px;
       background:rgba(255,255,255,.14);backdrop-filter:blur(30px);color:#fff">
    <div style="display:flex;align-items:center;gap:40px">
      <img src="ICON" style="width:150px;height:150px;border-radius:34px">
      <div><div style="font-size:56px;font-weight:600">Rain by the Sea</div>
           <div style="font-size:46px;opacity:.65;margin-top:6px">Lullo</div></div>
    </div>
    <div style="margin-top:56px;height:12px;border-radius:6px;background:rgba(255,255,255,.25)">
      <div style="width:38%;height:100%;border-radius:6px;background:#fff"></div></div>
    <div style="display:flex;justify-content:space-between;font-size:38px;opacity:.6;margin-top:16px">
      <span>17:14</span><span>-27:46</span></div>
    <div style="display:flex;justify-content:center;gap:150px;margin-top:40px;font-size:110px">
      <span>&#9664;&#9664;</span><span>&#10074;&#10074;</span><span>&#9654;&#9654;</span></div>
  </div>
  <div style="position:absolute;bottom:40px;left:50%;transform:translateX(-50%);width:380px;height:14px;border-radius:7px;background:#fff"></div>
</div>"""

IPAD_SLIDES = [
    ("01_mix", "Mix your perfect <em>sleep sound</em>", "1_mixer.png"),
    ("02_timer", "Fade out gently <em>as you drift off</em>", "3_timer.png"),
    ("03_mixes", "One-tap mixes for <em>sleep &amp; focus</em>", "4_mixes.png"),
]

IPAD_W, IPAD_H = 2064, 2752
IPAD_CSS = f"""
* {{ margin:0; padding:0; box-sizing:border-box; }}
html,body {{ width:{IPAD_W}px; height:{IPAD_H}px; overflow:hidden; }}
body {{
  font-family: -apple-system, 'SF Pro Display', 'Helvetica Neue', sans-serif;
  background: radial-gradient(1700px 1200px at 80% 0%, #3A3A8C 0%, rgba(58,58,140,0) 60%),
              linear-gradient(180deg, #23266A 0%, #14163A 55%, #0B0C24 100%);
  color:#F5E6C8; position:relative;
}}
.star {{ position:absolute; border-radius:50%; background:#F5E6C8; }}
h1 {{ position:absolute; top:150px; left:120px; right:120px; text-align:center;
  font-size:124px; line-height:1.1; font-weight:700; letter-spacing:-2px; }}
h1 em {{ font-style:normal; color:#B9B0E8; }}
.tablet {{ position:absolute; left:50%; top:500px; transform:translateX(-50%);
  width:1700px; height:2247px; border-radius:96px; padding:30px;
  background:#05060F; box-shadow:0 0 0 6px #2E3170, 0 60px 160px rgba(0,0,0,.65); }}
.screen {{ width:100%; height:100%; border-radius:68px; overflow:hidden; }}
.screen img {{ width:100%; height:100%; display:block; }}
"""

IPAD_STARS = "".join(
    f'<div class="star" style="left:{x}px;top:{y}px;width:{s}px;height:{s}px;opacity:{o}"></div>'
    for x, y, s, o in [(140,90,9,.8),(420,430,6,.5),(1900,130,11,.9),(1640,440,7,.6),
                       (980,60,6,.5),(70,560,7,.4),(1990,640,6,.5),(1340,40,5,.6)])

def render(html, out, w, h, tmp):
    page = pathlib.Path(tmp) / f"{out.stem}.html"
    page.write_text(html)
    subprocess.run([CHROME, "--headless=new", "--disable-gpu", "--hide-scrollbars",
                    "--force-device-scale-factor=1", "--allow-file-access-from-files",
                    f"--window-size={w},{h}", f"--screenshot={out}", page.as_uri()],
                   check=True, capture_output=True)
    print("wrote", out.relative_to(ROOT))

def main_ipad():
    raw, out_dir = ROOT / "Design/screenshots/raw-ipad", ROOT / "Design/screenshots/store-ipad"
    out_dir.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory() as tmp:
        for name, caption, shot in IPAD_SLIDES:
            html = (f"<!DOCTYPE html><html><head><meta charset='utf-8'><style>{IPAD_CSS}</style></head>"
                    f"<body>{IPAD_STARS}<h1>{caption}</h1><div class='tablet'><div class='screen'>"
                    f"<img src='{(raw / shot).as_uri()}'></div></div></body></html>")
            render(html, out_dir / f"{name}.png", IPAD_W, IPAD_H, tmp)

def main():
    if "--ipad" in sys.argv:
        return main_ipad()
    OUT.mkdir(parents=True, exist_ok=True)
    icon = (ROOT / "Design/lullo-icon-1024.png").as_uri()
    with tempfile.TemporaryDirectory() as tmp:
        for name, caption, raw in SLIDES:
            screen = (f'<div class="screen"><img src="{(RAW / raw).as_uri()}"></div>'
                      if raw else LOCK.replace("ICON", icon))
            html = (f"<!DOCTYPE html><html><head><meta charset='utf-8'><style>{CSS}</style></head>"
                    f"<body>{STARS}<h1>{caption}</h1><div class='phone'>{screen}</div></body></html>")
            page = pathlib.Path(tmp) / f"{name}.html"
            page.write_text(html)
            out = OUT / f"{name}.png"
            subprocess.run([CHROME, "--headless=new", "--disable-gpu", "--hide-scrollbars",
                            "--force-device-scale-factor=1", "--allow-file-access-from-files",
                            f"--window-size={W},{H}", f"--screenshot={out}", page.as_uri()],
                           check=True, capture_output=True)
            print("wrote", out.relative_to(ROOT))

# ---------------------------------------------------------------------------
# Localized store screenshots: --locales [locale ...]
# Captions come from docs/app-store/locales/<locale>.json, raw captures from
# Design/screenshots/raw/<app_lang>/{iphone,ipad}/ (scripts/capture_screenshots.sh).
# Output: Design/screenshots/store/<locale>/{iphone,ipad}/NN_name.png
# ---------------------------------------------------------------------------
import html as _html, json

FIT = """<script>
for (const h of document.querySelectorAll('h1')) {
  let size = parseFloat(getComputedStyle(h).fontSize);
  const max = h.clientWidth;
  for (const line of h.querySelectorAll('span')) {
    while (line.scrollWidth > max && size > 40) { size -= 2; h.style.fontSize = size + 'px'; }
  }
}
</script>"""

PHONE_SCENES = [("01_mix", 0, "mixer"), ("02_locked", 1, None), ("03_timer", 2, "timer"),
                ("04_mixes", 3, "mixes"), ("05_sounds", 4, "sounds")]
IPAD_SCENES = [("01_mix", 0, "mixer"), ("02_timer", 2, "timer"), ("03_mixes", 3, "mixes"),
               ("04_sounds", 4, "sounds")]

def caption_html(c, rtl):
    l1, l2 = _html.escape(c["line1"]), _html.escape(c["line2"])
    d = " dir='rtl'" if rtl else ""
    return (f"<h1{d}><span style='display:block;white-space:nowrap'>{l1}</span>"
            f"<span style='display:block;white-space:nowrap'><em>{l2}</em></span></h1>")

def mix_title(app_lang):
    cat = json.loads((ROOT / "Lullo/Resources/Localizable.xcstrings").read_text())
    loc = cat["strings"]["nowplaying.custom_mix"]["localizations"]
    return (loc.get(app_lang) or loc["en"])["stringUnit"]["value"]

def main_locales(only):
    files = sorted((ROOT / "docs/app-store/locales").glob("*.json"))
    icon = (ROOT / "Design/lullo-icon-1024.png").as_uri()
    with tempfile.TemporaryDirectory() as tmp:
        for f in files:
            locale = f.stem
            if only and locale not in only:
                continue
            meta = json.loads(f.read_text())
            lang, caps = meta["app_lang"], meta["captions"]
            rtl = lang == "ar"
            raw = ROOT / "Design/screenshots/raw" / lang
            out = ROOT / "Design/screenshots/store" / locale
            for kind, scenes, css, stars, w, h, frame in [
                ("iphone", PHONE_SCENES, CSS, STARS, W, H, "phone"),
                ("ipad", IPAD_SCENES, IPAD_CSS, IPAD_STARS, IPAD_W, IPAD_H, "tablet")]:
                (out / kind).mkdir(parents=True, exist_ok=True)
                for name, ci, scene in scenes:
                    if scene:
                        shot = raw / kind / f"{scene}.png"
                        if not shot.exists():
                            sys.exit(f"missing {shot}")
                        screen = f'<div class="screen"><img src="{shot.as_uri()}"></div>'
                    else:
                        screen = (LOCK.replace("ICON", icon)
                                  .replace("Saturday, January 10", "")
                                  .replace("Rain by the Sea", _html.escape(mix_title(lang))))
                    html = (f"<!DOCTYPE html><html><head><meta charset='utf-8'><style>{css}</style></head>"
                            f"<style>h1{{left:70px!important;right:70px!important}}</style>"
                            f"<body>{stars}{caption_html(caps[ci], rtl)}<div class='{frame}'>{screen}</div>"
                            f"{FIT}</body></html>")
                    page = pathlib.Path(tmp) / f"{locale}-{kind}-{name}.html"
                    page.write_text(html)
                    target = out / kind / f"{name}.png"
                    subprocess.run([CHROME, "--headless=new", "--disable-gpu", "--hide-scrollbars",
                                    "--force-device-scale-factor=1", "--allow-file-access-from-files",
                                    f"--window-size={w},{h}", f"--screenshot={target}", page.as_uri()],
                                   check=True, capture_output=True)
            print("wrote", out.relative_to(ROOT))

if __name__ == "__main__":
    if "--locales" in sys.argv:
        main_locales(sys.argv[sys.argv.index("--locales") + 1:])
    else:
        main()
