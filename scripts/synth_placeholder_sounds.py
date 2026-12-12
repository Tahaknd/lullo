#!/usr/bin/env python3
"""Lullo için geçici (placeholder) doğa seslerini ffmpeg ile sentezler.

Gerçek CC0 kayıtlar gelene kadar uygulamanın tam çalışması için. Tamamen
kodla üretildiği için lisans gerektirmez. Kayıtlı bir ses eklendiğinde
o sesin dosyası `scripts/make_loop.sh` ile üzerine yazılır.

Kullanım:
    python3 scripts/synth_placeholder_sounds.py            # hepsi
    python3 scripts/synth_placeholder_sounds.py rain_light # sadece verilenler

Çıktı: raw_sounds/<id>.wav (63 sn, stereo). Ardından make_loop.sh ile
3 sn crossfade'li 60 sn'lik m4a döngüsüne çevrilir.
"""
import subprocess
import sys
from pathlib import Path

D = 63
ROOT = Path(__file__).resolve().parent.parent
RAW = ROOT / "raw_sounds"
OUT = ROOT / "Lullo" / "Resources" / "Sounds"


def noise(color, seed, label):
    """Kanalları farklı seed'li stereo gürültü"""
    return (
        f"anoisesrc=d={D}:c={color}:a=0.5:seed={seed}:r=44100[{label}l];"
        f"anoisesrc=d={D}:c={color}:a=0.5:seed={seed + 100}:r=44100[{label}r];"
        f"[{label}l][{label}r]join=inputs=2:channel_layout=stereo[{label}];"
    )


def expr(left, right, label):
    return f"aevalsrc=exprs='{left}|{right}':s=44100:d={D}[{label}];"


def mix(*labels, out="out"):
    ins = "".join(f"[{l}]" for l in labels)
    return f"{ins}amix=inputs={len(labels)}:normalize=0[{out}]"


def chirp(f0, depth, rate, period, off, length, amp):
    """Frekans modülasyonlu kuş cıvıltısı, `period` saniyede bir `length` saniye"""
    x = f"mod(t+{off},{period})"
    return (
        f"{amp}*sin(2*PI*({f0}*t+{depth}/(2*PI*{rate})*sin(2*PI*{rate}*t)))"
        f"*lt({x},{length})*sin(PI*{x}/{length})"
    )


def impulses(prob, seed):
    return f"if(lt(random({seed}),{prob}),random({seed + 1})*2-1,0)"


def gauss(center, width, amp):
    return f"{amp}*exp(-pow((t-{center})/{width},2))"


RECIPES = {
    # --- Ücretsiz katman ---
    "rain_light": noise("white", 2, "n")
    + "[n]highpass=f=1200,lowpass=f=8000,tremolo=f=11:d=0.15[out]",
    "waves": noise("brown", 6, "a")
    + noise("white", 7, "b")
    + "[a]lowpass=f=1500,volume='0.15+0.85*pow(sin(PI*t/10),2)':eval=frame[a2];"
    + "[b]highpass=f=3000,volume='0.25*pow(sin(PI*(t-0.8)/10),4)':eval=frame[b2];"
    + mix("a2", "b2"),
    "forest": noise("pink", 13, "a")
    + expr(
        chirp(3200, 600, 18, 5.3, 0, 0.35, 0.08) + "+" + chirp(2600, 400, 25, 7.9, 2, 0.5, 0.05),
        chirp(3800, 700, 12, 6.7, 1, 0.3, 0.06) + "+" + chirp(2900, 300, 30, 9.1, 4, 0.4, 0.04),
        "b",
    )
    + "[a]highpass=f=150,lowpass=f=1200,volume='0.35+0.15*sin(2*PI*t/6)':eval=frame[a2];"
    + mix("a2", "b"),
    "fireplace": noise("brown", 14, "a")
    + expr(
        "if(lt(random(0),0.0015),pow(random(1),3)*(random(2)*2-1),0)",
        "if(lt(random(3),0.0015),pow(random(4),3)*(random(5)*2-1),0)",
        "c",
    )
    + "[a]lowpass=f=350,volume=0.8[a2];[c]highpass=f=900,lowpass=f=6000,volume=6[c2];"
    + mix("a2", "c2"),
    "fan": noise("brown", 1, "n") + "[n]highpass=f=40,lowpass=f=700,volume=1.5[out]",
    # --- Su ---
    "rain_heavy": noise("pink", 3, "a")
    + noise("white", 4, "b")
    + "[a]lowpass=f=5000[a2];[b]highpass=f=2500,volume=0.6[b2];"
    + mix("a2", "b2"),
    "rain_roof": noise("white", 5, "a")
    + expr(impulses(0.004, 0), impulses(0.004, 2), "d")
    + "[a]highpass=f=1500,lowpass=f=7000,volume=0.5[a2];[d]bandpass=f=2800:w=1500,volume=4[d2];"
    + mix("a2", "d2"),
    "stream": noise("white", 8, "a")
    + noise("pink", 9, "b")
    + "[a]bandpass=f=1500:w=1200,tremolo=f=6:d=0.35,tremolo=f=2.3:d=0.2[a2];"
    + "[b]lowpass=f=600,volume=0.5[b2];"
    + mix("a2", "b2"),
    # --- Doğa ---
    "birds": noise("pink", 24, "a")
    + expr(
        "+".join([
            chirp(3400, 800, 22, 3.1, 0, 0.3, 0.12),
            chirp(2500, 500, 14, 4.7, 1.3, 0.45, 0.09),
            chirp(4200, 900, 30, 2.3, 0.6, 0.2, 0.07),
        ]),
        "+".join([
            chirp(3000, 700, 18, 3.7, 2.1, 0.35, 0.11),
            chirp(3900, 600, 26, 5.9, 0.4, 0.25, 0.08),
            chirp(2200, 300, 10, 6.3, 3.2, 0.6, 0.06),
        ]),
        "b",
    )
    + "[a]highpass=f=200,lowpass=f=1500,volume=0.15[a2];"
    + mix("a2", "b"),
    "crickets": noise("brown", 25, "a")
    + expr(
        "0.12*sin(2*PI*4400*t)*lt(mod(t,0.85),0.3)*lt(mod(t,0.04),0.018)"
        "+0.08*sin(2*PI*4700*t)*lt(mod(t+0.3,1.13),0.25)*lt(mod(t,0.035),0.015)",
        "0.1*sin(2*PI*4550*t)*lt(mod(t+0.5,0.97),0.28)*lt(mod(t,0.038),0.017)"
        "+0.07*sin(2*PI*4850*t)*lt(mod(t+0.1,1.31),0.22)*lt(mod(t,0.033),0.014)",
        "b",
    )
    + "[a]lowpass=f=300,volume=0.3[a2];"
    + mix("a2", "b"),
    "wind": noise("pink", 10, "a")
    + "[a]bandpass=f=450:w=500,volume='0.5+0.3*sin(2*PI*t/7)+0.2*sin(2*PI*t/2.9)':eval=frame[out]",
    "thunder": noise("brown", 11, "a")
    + noise("white", 12, "b")
    + "[a]lowpass=f=180,volume='0.1+"
    + "+".join([gauss(12, 2.5, 1.6), gauss(31, 3.5, 1.2), gauss(49, 3, 1.4)])
    + "':eval=frame[a2];"
    + "[b]highpass=f=1500,lowpass=f=7000,volume=0.15[b2];"
    + mix("a2", "b2"),
    # --- Mekan ---
    "cafe": noise("pink", 15, "a")
    + expr("if(lt(random(0),0.00012),1,0)", "if(lt(random(1),0.00012),1,0)", "c")
    + "[a]bandpass=f=600:w=800,"
    + "volume='0.5+0.25*sin(2*PI*t*1.7)*sin(2*PI*t*0.43)+0.15*sin(2*PI*t*3.1)':eval=frame[a2];"
    + "[c]bandpass=f=4200:w=80,volume=25[c2];"
    + mix("a2", "c2"),
    "train": noise("brown", 16, "a")
    + expr(
        "if(lt(mod(t,1.15),0.004)+between(mod(t,1.15),0.17,0.174),random(0)*2-1,0)",
        "if(lt(mod(t+0.02,1.15),0.004)+between(mod(t+0.02,1.15),0.17,0.174),random(1)*2-1,0)",
        "c",
    )
    + "[a]lowpass=f=250,volume=1.2[a2];[c]bandpass=f=700:w=600,volume=8[c2];"
    + mix("a2", "c2"),
    "airplane": noise("brown", 17, "a")
    + noise("pink", 18, "b")
    + "[a]lowpass=f=500[a2];[b]lowpass=f=2500,volume=0.4[b2];"
    + mix("a2", "b2"),
    "keyboard": noise("pink", 19, "a")
    + expr(impulses(0.00016, 0), impulses(0.00016, 2), "k")
    + "[a]lowpass=f=400,volume=0.1[a2];[k]highpass=f=1200,lowpass=f=8000,volume=5[k2];"
    + mix("a2", "k2"),
    "library": noise("pink", 20, "a")
    + noise("white", 21, "b")
    + "[a]lowpass=f=400,volume=0.4[a2];"
    + "[b]bandpass=f=3000:w=3000,volume='"
    + "+".join([gauss(17, 0.3, 0.6), gauss(41, 0.35, 0.5)])
    + "':eval=frame[b2];"
    + mix("a2", "b2"),
    "night_city": noise("brown", 22, "a")
    + noise("pink", 23, "b")
    + "[a]lowpass=f=350,volume='0.4+0.5*pow(sin(PI*t/8.5),6)+0.3*pow(sin(PI*(t+3)/13),8)':eval=frame[a2];"
    + "[b]lowpass=f=1500,volume=0.1[b2];"
    + mix("a2", "b2"),
    # --- Melodik ---
    "singing_bowl": expr(
        "exp(-mod(t,12)/4.5)*(1-exp(-mod(t,12)*40))*(0.25*sin(2*PI*220*t)+0.18*sin(2*PI*220.9*t)"
        "+0.12*sin(2*PI*596*t)+0.06*sin(2*PI*1103*t))",
        "exp(-mod(t,12)/4.5)*(1-exp(-mod(t,12)*40))*(0.25*sin(2*PI*220*t)+0.18*sin(2*PI*221.3*t)"
        "+0.12*sin(2*PI*597*t)+0.06*sin(2*PI*1105*t))",
        "out",
    ).rstrip(";"),
}

CHIMES = [(1047, 3.7, 0), (1175, 5.3, 1.1), (1319, 6.1, 2.3), (1568, 4.4, 0.7), (1760, 7.9, 3.1)]


def chime(f, p, o):
    x = f"mod(t+{o},{p})"
    return f"0.12*sin(2*PI*{f}*t)*exp(-{x}*1.2)*(1-exp(-{x}*200))"


RECIPES["wind_chimes"] = (
    noise("pink", 26, "a")
    + expr(
        "+".join(chime(*c) for c in CHIMES[0::2]),
        "+".join(chime(*c) for c in CHIMES[1::2]),
        "b",
    )
    + "[a]bandpass=f=400:w=400,volume=0.15[a2];"
    + mix("a2", "b")
)


def render(sound_id):
    RAW.mkdir(exist_ok=True)
    OUT.mkdir(parents=True, exist_ok=True)
    wav = RAW / f"{sound_id}.wav"
    subprocess.run(
        ["ffmpeg", "-hide_banner", "-loglevel", "error", "-y",
         "-filter_complex", RECIPES[sound_id], "-map", "[out]",
         "-t", str(D), "-ac", "2", "-ar", "44100", str(wav)],
        check=True,
    )
    subprocess.run(
        [str(ROOT / "scripts" / "make_loop.sh"), str(wav), str(OUT / f"{sound_id}.m4a")],
        check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL,
    )
    print(f"ok {sound_id}")


if __name__ == "__main__":
    ids = sys.argv[1:] or list(RECIPES)
    unknown = [i for i in ids if i not in RECIPES]
    if unknown:
        sys.exit(f"bilinmeyen id: {', '.join(unknown)}")
    for i in ids:
        render(i)
