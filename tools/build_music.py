"""Generate the __sfx__ / __music__ sections for oldskool12.p8.

Run:  python tools/build_music.py      (rewrites the music in the cart)

Song layout (one pattern = 32 steps = 2 bars, speed 14 ~= 129 bpm, 3.72 s):
  pattern 0          intro: swell in from silence  (transition 0)
  per effect e=1..12 A: drop + groove   B: groove   C: transition e
  pattern 37         atmospheric credits loop

Arc: segments 1-2 are atmospheric (pads, drones, no snare), then drums,
bass and lead get denser and more syncopated until segments 10-12 are
full-on techno. Every segment has its own bass, lead and chord progression.

Transitions: each C pattern has its own channel mix (below, TRANS) and the
cart rewrites the notes of those sfx in RAM while that pattern plays
(stutters, tape stop, gates, fake drop, fades...), see tr={} in the cart.
The sfx ids here must match the helper functions in the cart:
  kick tier  K(e)   0-3        perc A/B  4+2j / 5+2j, j=min(5,(e-1)//2)
  bass  15+e        lead 27+e  transition sfx 40+t
  snare roll 53     kick roll 54
  pads 60 (intro + seg 1), 61 (seg 2)     credits 56-59
"""
import re, pathlib, random

SPEED = 14
TRI, TSAW, SAW, SQR, PULSE, ORGAN, NOISE, PHASER = range(8)
NONE, SLIDE, VIB, DROP, FIN, FOUT, ARPF, ARPS = range(8)
OFF = 0x40

def flt(noiz=0, buzz=0, detune=0, reverb=0, dampen=0):
    # sfx byte 64: bit1 noiz, bit2 buzz, then base-3 detune/reverb/dampen
    return noiz*2 + buzz*4 + detune*8 + reverb*24 + dampen*72

def sfx(notes, speed=SPEED, f=0):
    s = "%02x%02x0000" % (f, speed)
    for i in range(32):
        p, w, v, fx = notes.get(i, (0, 0, 0, 0))
        p = max(0, min(63, int(p))); v = max(0, min(7, int(v)))
        s += "%02x%x%x%x" % (p, w, v, fx)
    return s

S = {}
E2, E3, E4 = 28, 40, 52
SCALE = [0, 2, 3, 5, 7, 8, 10]            # e natural minor (from e)

def triad(root):
    d = SCALE.index(root % 12)
    return [SCALE[(d+k) % 7] + 12*((d+k)//7) + (root - root % 12) for k in (0, 2, 4)]

PROG = {   # 4 chords x 2 beats per pattern, semitones from e
    1: [0, 0, 8, 8],      2: [0, 0, 10, 10],    3: [0, 8, 3, 10],
    4: [0, 0, 10, 10],    5: [0, 0, 3, 10],     6: [8, 8, 10, 10],
    7: [0, 3, 10, 8],     8: [0, 0, 5, 3],      9: [0, 8, 3, 10],
    10: [5, 3, 0, 10],    11: [0, 0, 8, 10],    12: [0, 3, 5, 10],
}
def broot(r):
    p = E2 + r
    return p - 12 if p > 35 else p
def chord(e, i):
    return PROG[e][i // 8]

def K(e):  return 0 if e <= 3 else min(3, (e - 1) // 3)
def J(e):  return min(5, (e - 1) // 2)
def PA(e): return 4 + 2 * J(e)
def PB(e): return 5 + 2 * J(e)
def BS(e): return 15 + e
def LD(e): return 27 + e

# ---------------- drums ----------------
def kick(tier):
    vol = [4, 5, 6, 6][tier]
    n = {i: (36, TRI, vol, DROP) for i in range(0, 32, 4)}
    if tier >= 2: n[14] = n[30] = (36, TRI, 5, DROP)     # pickups
    if tier >= 3: n[27] = (36, TRI, 4, DROP)
    return sfx(n)
for t in range(4):
    S[t] = kick(t)

# 80s gated-reverb snare: a darker noise hit, then a flat, reverb-washed
# tail held for two steps and cut dead (the "gate"), instead of a long,
# bright noise decay. Pitches are low so the noise is warm, not hissy.
SNARE_GATE = [(31, 0), (27, -1), (25, -1)]     # (noise pitch, volume offset)

def perc(j, drop):
    n = {}
    for i in range(32):
        if i % 4 == 2:
            n[i] = (56, NOISE, [1, 1, 2, 2, 2, 2][j], FOUT)    # soft offbeat hat
        elif i % 2 == 1 and j >= 2:
            n[i] = (60, NOISE, 1, FOUT)                        # quiet 16th ghosts
    if j >= 1:
        for b in (4, 12, 20, 28):                              # backbeat
            if j == 1:
                n[b] = (36, NOISE, 2, FOUT)                    # soft clap
                continue
            top = min(5, 3 + j // 2)
            for k, (p, dv) in enumerate(SNARE_GATE):
                n[b + k] = (p, NOISE, top + dv, NONE)          # flat gated body
            n[b + 3] = (0, 0, 0, 0)                            # gate slams shut
    if j >= 4:
        for i in (11, 27): n[i] = (48, TRI, 2, DROP)           # soft tom blip
    if j >= 5:
        n[15] = (24, NOISE, 2, DROP)                           # low thud
    if drop and j >= 1:
        cv = [2, 3, 3, 4, 4, 5][j]                             # gentler crash
        for k in range(4):                                     # ends before the snare
            n[k] = (44, NOISE, max(1, cv - k), FOUT if k == 3 else NONE)
    return sfx(n, f=flt(reverb=2, dampen=1))
for j in range(6):
    S[4 + 2*j] = perc(j, True)
    S[5 + 2*j] = perc(j, False)

# ---------------- bass, one per segment ----------------
def bass(e):
    rnd = random.Random(e * 101)
    n = {}
    wave = [TRI, TRI, TSAW, SAW, SAW, SQR, SAW, SAW, SQR, SAW, SAW, SAW][e-1]
    vol = [2, 3, 4, 4, 4, 5, 5, 5, 5, 5, 5, 5][e-1]
    for i in range(32):
        r = broot(chord(e, i)); k = i % 4
        if e == 1:
            n[i] = (r, wave, vol, NONE)                                    # drone
        elif e == 2:
            if k == 2: n[i] = (r, wave, vol, NONE)                        # offbeat pulse
        elif e == 3:
            if k in (2, 3): n[i] = (r, wave, vol - (k == 3), NONE)
        elif e <= 5:
            if k: n[i] = (r + (12 if e == 5 and k == 2 else 0), wave, vol - (k == 3), NONE)
        elif e == 6:
            if k: n[i] = (r + [0, 0, 12, 7][k], wave, vol, SLIDE if k == 3 else NONE)
        else:  # acid 16ths: chord tones, octave jumps, slides, accents
            if k == 0 and rnd.random() < (0.9 if e < 10 else 0.7):
                continue
            ch = triad(chord(e, i))
            p = r + rnd.choice([0, 0, 12, ch[1]-ch[0], ch[2]-ch[0], 12])
            acc = vol if rnd.random() < 0.55 else vol - 2
            fx = SLIDE if rnd.random() < 0.06 * (e - 4) else NONE
            n[i] = (p, wave, acc, fx)
    f = flt(detune=0 if e < 6 else 1,                  # no buzz: keeps it smooth
            reverb=2 if e <= 2 else 0, dampen=2 if e < 3 else 1)
    return sfx(n, f=f)
for e in range(1, 13):
    S[BS(e)] = bass(e)

# ---------------- lead, one per segment: simple -> complex/danceable ----
def lead(e):
    rnd = random.Random(e * 977 + 3)
    n = {}
    def put(i, p, w, v, fx=NONE):
        if 0 <= i < 32: n[i] = (p, w, v, fx)
    def ct(i, k):                       # chord tone k (0-2, wraps up octaves)
        ch = triad(chord(e, i))
        return E4 + ch[k % 3] + 12 * (k // 3) - 12
    def st(i, k):                       # scale tone k above the chord root
        r = chord(e, i)
        d = SCALE.index(r % 12) + k
        return E4 - 12 + SCALE[d % 7] + 12 * (d // 7) + (r - r % 12)
    if e == 1:      # two long, quiet notes
        for b, k in ((0, 2), (16, 1)):
            for i in range(b, b + 12): put(i, ct(b, k), TRI, 2 if i < b + 9 else 1)
        w, f = TRI, flt(reverb=2, dampen=2)
    elif e == 2:    # quarter-note motif with a delay echo
        for b in (0, 16):
            for q, k in enumerate((0, 2, 1, 2)):
                i = b + q * 4
                put(i, ct(i, k), TRI, 3); put(i + 1, ct(i, k), TRI, 2)
                put(i + 3, ct(i, k), TRI, 1)
        w, f = TRI, flt(reverb=2, dampen=2)
    elif e == 3:    # 8th motif from chord tones + echo
        mot = [rnd.choice([0, 1, 2, 3]) for _ in range(8)]
        for i in range(0, 32, 2):
            k = mot[(i // 2) % 8]
            put(i, ct(i, k), ORGAN, 3); put(i + 1, ct(i, k), ORGAN, 1)
        w, f = ORGAN, flt(reverb=2, dampen=1)
    elif e == 4:    # 3-3-2 stab riff
        for b in (0, 16):
            for s, k in zip((0, 3, 6, 8, 11, 14), (0, 0, 2, 1, 0, 2)):
                put(b + s, ct(b + s, k), SQR, 3, FOUT)
        w, f = SQR, flt(reverb=1, dampen=1)
    elif e == 5:    # offbeat stabs + pickups
        for b in (0, 16):
            for s in (2, 6, 10, 14): put(b + s, ct(b + s, rnd.choice([0, 1, 2])), PULSE, 3, FOUT)
            for s in (7, 15): put(b + s, ct(b + s, 3), PULSE, 2, FOUT)
        w, f = PULSE, flt(reverb=1, dampen=1)
    elif e == 6:    # gated up-down 16th arp
        shape = [0, 1, 2, 3, 2, 1]
        for i in range(32):
            if i % 4 != 3: put(i, ct(i, shape[i % 6]), PULSE, 3)
        w, f = PULSE, flt(dampen=1)
    elif e == 7:    # syncopated 1-bar riff, repeated, with slides
        rh = [0, 3, 6, 7, 10, 12, 14]
        mot = [rnd.choice([0, 2, 4, 4, 7]) for _ in rh]
        for b in (0, 16):
            for s, k in zip(rh, mot): put(b + s, st(b + s, k), PULSE, 4, SLIDE if s == 7 else NONE)
        w, f = PULSE, flt(detune=1, dampen=1)
    elif e == 8:    # call (bar 1) and response (bar 2)
        rh = [0, 2, 3, 6, 8, 10, 11, 14]
        mot = [rnd.choice([0, 2, 4, 5, 7]) for _ in rh]
        for s, k in zip(rh, mot): put(s, st(s, k), PHASER, 4)
        for idx, (s, k) in enumerate(zip(rh, mot)):
            k2 = k + 2 if idx < 6 else rnd.choice([7, 9])
            put(16 + s, st(16 + s, k2), PHASER, 4)
        w, f = PHASER, flt(detune=1, dampen=1)
    elif e == 9:    # acid lead
        for i in range(32):
            if rnd.random() < .8:
                put(i, st(i, rnd.choice([0, 2, 3, 4, 7, 9])), SQR,
                    4 if rnd.random() < .5 else 2, SLIDE if rnd.random() < .3 else NONE)
        w, f = SQR, flt(dampen=1)
    elif e == 10:   # 3-against-4 rolling riff, octave every 3rd note
        mot = [0, 4, 2]
        for i in range(32):
            put(i, st(i, mot[i % 3]) + (12 if i % 6 == 3 else 0), PULSE, 4 if i % 3 == 0 else 2)
        w, f = PULSE, flt(detune=1, dampen=1)
    elif e == 11:   # 3-3-2 hook + 16th fills
        for b in (0, 16):
            for s, k in zip((0, 3, 6), (7, 7, 4)): put(b + s, st(b + s, k), TSAW, 4)
            for s in range(8, 16): put(b + s, st(b + s, [0, 2, 4, 2][s % 4] + (3 if b else 0)), TSAW, 2)
        w, f = TSAW, flt(detune=1, reverb=1, dampen=1)
    else:           # 12: polyrhythmic motif + octave answer + vibrato
        mot = [0, 4, 7]
        for i in range(32):
            p = st(i, mot[i % 3]) + (12 if (i // 8) % 2 else 0)
            put(i, p, TSAW, 4 if i % 4 == 0 else 2, VIB if i % 8 == 7 else NONE)
        w, f = TSAW, flt(detune=1, reverb=1, dampen=1)
    return sfx(n, f=f)
for e in range(1, 13):
    S[LD(e)] = lead(e)

# ---------------- pads (atmospheric start) ----------------
def pad(e, seed):
    n = {}
    for i in range(32):
        ch = triad(chord(e, i))
        k = [0, 1, 2, 1][(i // 2) % 4]
        n[i] = (E3 + ch[k], ORGAN, 2, VIB if i % 2 else NONE)
    return sfx(n, f=flt(reverb=2, dampen=2))
S[60] = pad(1, 1)
S[61] = pad(2, 2)

# ---------------- transition sfx (one-shots: risers, downlifters...) ----
def ramp(a, b, i, n):
    return a + (b - a) * i / max(1, n - 1)
T = {}
# t0 intro: tonal swell in from silence, gap at the end
T[0] = {i: (ramp(28, 52, i, 28), TRI, ramp(0, 4, i, 28), SLIDE) for i in range(28)}
# t1: soft downward glide fading away
T[1] = {i: (ramp(52, 28, i, 32), TRI, ramp(3, 0, i, 32), SLIDE) for i in range(32)}
# t2: reverse-cymbal swell, cut at the gap
T[2] = {i: (46, NOISE, ramp(0, 4, i - 8, 20), NONE) for i in range(8, 28)}
# t4: classic noise riser
T[4] = {i: (ramp(16, 52, i, 28), NOISE, ramp(1, 4, i, 28), SLIDE) for i in range(28)}
# t6: long noise riser into a 2-step gap
T[6] = {i: (ramp(20, 52, i, 30), NOISE, ramp(1, 5, i, 30), SLIDE) for i in range(30)}
# t7: noise downlifter
T[7] = {i: (ramp(50, 16, i, 28), NOISE, ramp(4, 1, i, 28), SLIDE) for i in range(28)}
# t10: tonal swell from silence, vibrato
T[10] = {i: (ramp(28, 60, i, 28), TSAW, ramp(0, 4, i, 28), VIB) for i in range(28)}
# t11: noise riser interleaved with a rising phaser tone
T[11] = {i: ((ramp(12, 52, i, 28), NOISE, ramp(2, 5, i, 28), SLIDE) if i % 2 == 0
             else (ramp(40, 58, i, 28), PHASER, ramp(1, 4, i, 28), NONE)) for i in range(28)}
# t12: long downlifter out to silence
T[12] = {i: (ramp(52, 10, i, 32), NOISE, ramp(4, 0, i, 32), SLIDE) for i in range(32)}
for t, notes in T.items():
    S[40 + t] = sfx(notes, f=flt(reverb=2 if t in (0, 1, 2, 12) else 1))

# shared: snare roll (8ths -> 16ths, crescendo, gap) and kick roll
n = {}
for i in range(28):
    if i < 16 and i % 2: continue
    n[i] = (26 + i // 3, NOISE, round(ramp(1, 5, i, 28)), NONE)   # darker, softer roll
S[53] = sfx(n, f=flt(reverb=1, dampen=1))
n = {i: (36, TRI, 5, DROP) for i in range(0, 16, 4)}
n.update({i: (36, TRI, 5, DROP) for i in range(16, 24, 2)})
n.update({i: (36, TRI, 6, DROP) for i in range(24, 30)})
S[54] = sfx(n)

# ---------------- credits: atmospheric, slow ----------------
CS = 24
n = {}
for c, r in enumerate([28, 24, 31, 26]):
    for k in range(8): n[c*8+k] = (r, TRI, 2, NONE)                   # drone
S[56] = sfx(n, CS, f=flt(reverb=2, dampen=2))
n = {}
for c, ch in enumerate([[52, 55, 59], [48, 52, 55], [55, 59, 62], [50, 54, 57]]):
    for k in range(8): n[c*8+k] = (ch[[0, 1, 2, 1][k // 2]], ORGAN, 2, VIB if k % 2 else NONE)
S[57] = sfx(n, CS, f=flt(reverb=2, dampen=1))
n = {}
for i, p in ((0, 64-1), (5, 59), (11, 62), (16, 57), (21, 59), (27, 55)):
    n[i] = (p, TRI, 2, FOUT); n[i + 1] = (p, TRI, 1, FOUT)            # sparse bells
S[58] = sfx(n, CS, f=flt(reverb=2))
n = {i: (ramp(20, 34, i % 16, 16), NOISE, 1, SLIDE) for i in range(32)}   # wind
S[59] = sfx(n, CS, f=flt(reverb=2, dampen=2))

EMPTY = "00100000" + "0" * 160
sfx_lines = [S.get(i, EMPTY) for i in range(64)]

def pat(chs, flags=0):
    return "%02x %s" % (flags, "".join("%02x" % c for c in chs))

# transition patterns: channel mix per transition t (ch0 is never looped)
TRANS = {
    0:  lambda: [40, 60, OFF, OFF],
    1:  lambda: [41, 60, BS(1), LD(1)],
    2:  lambda: [42, K(2), BS(2), LD(2)],
    3:  lambda: [K(3), PB(3), BS(3), LD(3)],
    4:  lambda: [44, 53, BS(4), LD(4)],
    5:  lambda: [K(5), PB(5), BS(5), LD(5)],
    6:  lambda: [54, 46, BS(6), PB(6)],
    7:  lambda: [K(7), 47, BS(7), LD(7)],
    8:  lambda: [K(8), PB(8), BS(8), LD(8)],
    9:  lambda: [K(9), 53, BS(9), LD(9)],
    10: lambda: [50, 53, BS(10), LD(10)],
    11: lambda: [54, 53, BS(11), 51],
    12: lambda: [52, PB(12), BS(12), LD(12)],
}

music = [pat(TRANS[0]())]
for e in range(1, 13):
    if e == 1:
        a = b = [60, OFF, BS(1), LD(1)]                # pure atmosphere
    elif e == 2:
        a = b = [K(2), 61, BS(2), LD(2)]               # soft kick enters
    else:
        a = [K(e), PA(e), BS(e), LD(e)]
        b = [K(e), PB(e), BS(e), LD(e)]
    music += [pat(a), pat(b), pat(TRANS[e]())]
music.append(pat([56, 57, 58, 59], 3))     # 37: credits loop

cart = pathlib.Path(__file__).resolve().parent.parent / "oldskool12.p8"
txt = cart.read_text()
txt = re.split(r"\n__sfx__\n", txt)[0].rstrip("\n") + "\n"
txt += "__sfx__\n" + "\n".join(sfx_lines) + "\n__music__\n" + "\n".join(music) + "\n\n"
cart.write_text(txt, newline="\n")
print(f"wrote {len(S)} sfx, {len(music)} patterns to {cart.name}")
