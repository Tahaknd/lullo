#!/usr/bin/env python3
"""Compose captioned App Store screenshots (1320x2868) from raw simulator captures.

Usage: python3 scripts/make_store_screenshots.py
Reads Design/screenshots/raw/*.png, writes Design/screenshots/store/*.png via headless Chrome.
"""
import pathlib, subprocess, tempfile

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

def main():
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

if __name__ == "__main__":
    main()
