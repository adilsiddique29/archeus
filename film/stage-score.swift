// Original score for the Deck Tutor and OMFS films on Mac and iPhone Duo (stage.swift): synthesized, so there is
// nothing to license. Built from the Residency film's score (duo-score.swift): the same pad, pulse, bells and air, on
// each film's own cuts, and each film in its own key and tempo: Deck Tutor quicker and brighter (a whole tone up, 97
// BPM), OMFS slower and deeper (a fourth down, 75 BPM). Each opens on its "Meet" card: a soft chord and a bell under
// the icon, air rising into the film and a low hit as it starts; the plans below are on the film's own clock, after
// the card. The end card keeps one sound for every film: the same held chord and three bells, untransposed.
// Writes a 48 kHz stereo 16-bit WAV.
// Usage: swiftc -O -swift-version 5 stage-score.swift -o stage-score && ./stage-score <dt|omfs> out.wav [narration-dt]
import Foundation

struct Plan {
    var duration: Double; var chords: [(Double, Double, [Double])]
    var pulseOn: Double, pulseOff: Double, hatsOn: Double, arpOn: Double
    var chimes: [(Double, [Double])]
    var airs: [(Double, Double, Double, Bool)]          // at, length, gain, rising
    var flybys: [(Double, Double, Double, Double, Double, Double)]   // t0, t1, gain, pan from, pan to, lift
    var thumps: [(Double, Double)]; var clicks: [Double]
    var voice: [Double]                                  // start of line-01.wav, line-02.wav, ... (negative: not used)
    var ticks: [(Double, Double, Double, Double)] = []   // at, gain, pitch (Hz), pan: a soft haptic tick
    var beat = 0.7, transpose = 0.0, card = 0.0, meetVoice = 0.6   // the card's length; its line is the last in `voice`
    // the wall of features (stage.swift, "the wall") between the last shot and the end card: everything at or after `wallAt`
    // moves by `wallLen`; its pull back starts `pull` s in and takes 3 s; its line is `wallVoice`
    var wallAt = 0.0, wallLen = 0.0, pull = 0.0, wallVoice = "", unitTicks = false
}
let Dmaj9: [Double] = [57, 61, 64, 66], Bm9: [Double] = [57, 62, 66, 73], Gmaj9: [Double] = [59, 62, 66, 69]
let A69: [Double] = [61, 64, 66, 71], Bm7: [Double] = [57, 62, 66, 69], Gmaj7: [Double] = [59, 62, 66, 74]
let held: [Double] = [57, 61, 64, 69, 76]
let plans: [String: Plan] = [
    // Deck Tutor, phone first: Today on the folded Duo, it opens (2.2 to 3.8 s); at the Mac, taught aloud (6.2), Recall
    // (12.6), ink (17.2); the cover syncs (21.8, Sync pressed at 23.8, done at 24.7); the Mac (26.8); it opens on the ink
    // (28.9 to 30.5); both on the desk, the Duo folds (35.4 to 36.7) and the Mac stays open; end card (40.0).
    "dt": Plan(duration: 45.2,
        chords: [(0, 38, Dmaj9), (3.4, 31, Gmaj9), (6.2, 35, Bm9), (12.6, 31, Gmaj9), (17.2, 33, A69), (21.8, 35, Bm7),
                 (26.8, 31, Gmaj7), (28.6, 33, A69), (33.6, 38, Dmaj9), (40.0, 38, held)],
        pulseOn: 6.2, pulseOff: 39.6, hatsOn: 12.6, arpOn: 0.6,
        chimes: [(3.35, [76, 81]), (6.15, [78, 85]), (24.7, [81, 86]), (30.45, [78, 85]), (40.75, [81, 88, 93])],
        airs: [(2.2, 1.6, 0.12, true), (2.2, 1.0, 0.05, false), (28.9, 1.5, 0.13, true), (28.9, 1.0, 0.05, false),
               (35.4, 1.3, 0.08, true), (40.0, 1.2, 0.13, true), (40.65, 1.6, 0.09, false)],
        flybys: [(0.3, 6.0, 0.2, 0.4, 0.6, 0.8), (17.2, 21.6, 0.25, 0.45, 0.55, 0.9), (21.8, 26.6, 0.2, 0.4, 0.62, 0.9),
                 (33.6, 39.6, 0.25, 0.32, 0.7, 1.0)],
        thumps: [(3.8, 0.12), (6.2, 0.15), (30.5, 0.13), (36.7, 0.11), (40.0, 0.16)],
        clicks: [3.8, 30.5, 36.7],
        voice: [-1, 6.7, 13.0, 17.6, -1, 22.2, 29.0, 0.9, 34.4, 40.7, 0],
        ticks: [(23.8, 0.05, 2600, 0.5)],
        beat: 0.62, transpose: 2, card: 4.4, meetVoice: 0.6,
        wallAt: 40.0, wallLen: 7.6, pull: 0.7, wallVoice: "line-12.wav"),
    // OMFS, the lecture first: record (0 s), the words as they are said (2.8), slides from the lecture (9.4), taught aloud
    // (14.6), search (20.6); a slow, even pull back to the whole screen (25.6); it syncs and the recordings come over
    // (30.4); the Mac (38); the lecture plays (39.8); Timefold (46.8 to 62.4): the folded phone lies back flat (to 49.6),
    // opens (49.9 to 51.5) and the camera rises off its edge as the days scroll by (51.6 to 54.8), skims the cards as they
    // turn over one by one (55.2 to 59.4), and a month turns like a page (61.1); both, the fold (64.0 to 65.3) and the lid
    // (65.2 to 67.1); end card (68.6).
    "omfs": Plan(duration: 73.8,
        chords: [(0, 38, Dmaj9), (2.8, 35, Bm9), (9.4, 31, Gmaj9), (14.6, 33, A69), (20.6, 35, Bm7), (25.6, 31, Gmaj7),
                 (30.4, 33, A69), (38.0, 38, Dmaj9), (39.8, 35, Bm9), (46.8, 31, Gmaj7), (49.8, 33, A69), (55.2, 35, Bm9),
                 (59.4, 38, Dmaj9), (62.4, 31, Gmaj9), (68.6, 38, held)],
        pulseOn: 2.8, pulseOff: 68.2, hatsOn: 9.4, arpOn: 0.6,
        chimes: [(2.75, [76, 81]), (9.35, [78, 85]), (20.55, [76, 81]), (30.35, [81, 86]), (34.55, [78, 85]), (39.75, [76, 81]),
                 (51.45, [81, 85, 88]), (59.35, [78, 85]), (69.35, [81, 88, 93])],
        airs: [(25.6, 2.4, 0.09, true), (25.6, 1.4, 0.05, false), (49.6, 2.2, 0.07, true), (51.5, 1.6, 0.1, true),
               (51.5, 1.2, 0.05, false), (60.95, 0.7, 0.07, true), (61.0, 0.9, 0.05, false),
               (65.3, 1.2, 0.08, true), (67.1, 1.6, 0.11, true), (68.6, 1.2, 0.13, true), (69.25, 1.6, 0.09, false)],
        flybys: [(2.8, 9.2, 0.22, 0.4, 0.6, 0.8), (14.6, 20.4, 0.24, 0.35, 0.68, 0.9), (25.8, 30.4, 0.1, 0.52, 0.48, 0.4),
                 (30.4, 38.0, 0.23, 0.45, 0.55, 0.8), (39.8, 46.8, 0.24, 0.35, 0.65, 0.9),
                 (51.4, 55.4, 0.2, 0.5, 0.5, 0.6), (55.0, 59.6, 0.24, 0.3, 0.7, 1.0)],
        thumps: [(2.8, 0.15), (25.6, 0.12), (49.6, 0.09), (51.5, 0.1), (61.5, 0.07), (65.3, 0.11), (67.1, 0.14), (68.6, 0.16)],
        clicks: [51.5, 65.3, 67.1],
        voice: [21.0, 15.1, 0.5, 3.3, 9.9, 27.0, 31.0, 40.3, 63.2, 69.4, 50.9, 55.8, 59.9, 0],
        ticks: {
            var k: [(Double, Double, Double, Double)] = []
            // the days crossing as they scroll: the frames of the take (from 50.9 s) where each day passes the marker
            for (i, f) in [13, 30, 41, 53, 65, 77, 89, 100, 113].enumerated() {
                k.append((50.9 + Double(f) / 30, 0.05, 2600, 0.4 + 0.025 * Double(i)))
            }
            // each card turning over, one after another (frames 24 to 68 of the take, from 55.6 s): a little higher each time
            for (i, f) in [25, 30, 35, 40, 45, 50, 55, 61, 67].enumerated() {
                k.append((55.6 + Double(f) / 30, 0.055, 2300 * pow(2, Double(i) / 24), 0.3 + 0.4 * Double(i) / 8))
            }
            return k
        }(),
        beat: 0.8, transpose: -5, card: 4.4, meetVoice: 0.6,
        wallAt: 68.6, wallLen: 9.4, pull: 3.0, wallVoice: "line-15.wav", unitTicks: true),
]
let film = CommandLine.arguments[1]
guard let base = plans[film] else { print("film is dt or omfs"); exit(1) }
// The film's own clock starts after the card: everything moves by its length, the film's own key and the card's sounds
// come in, and the end card's chord and bells stay as they are.
let plan: Plan = {
    var p = base
    let c = base.card, k = base.transpose, W = base.wallAt, wl = base.wallLen
    func key(_ m: Double) -> Double { m + k }
    func root(_ m: Double) -> Double { let r = m + k; return r < 30 ? r + 12 : r }
    func at(_ t: Double) -> Double { t + c + (t >= W - 0.01 ? wl : 0) }       // the card before, the wall in the way
    let wall = W + c, back = wall + base.pull, there = back + 2.6             // the wall, its pull back, all of it in view
    p.duration = base.duration + c + wl
    p.chords = [(0, root(31), Gmaj9.map(key))] + base.chords.dropLast().map { (at($0.0), root($0.1), $0.2.map(key)) }
        + [(wall, root(35), Bm9.map(key)), (back, root(31), Gmaj9.map(key)), (there + 0.4, root(33), A69.map(key))]
        + [base.chords.last!].map { (at($0.0), $0.1, $0.2) }
    p.pulseOn += c; p.pulseOff += c + wl; p.hatsOn += c; p.arpOn += c
    p.chimes = [(0.35, [key(81), key(86)])] + base.chimes.dropLast().map { (at($0.0), $0.1.map(key)) }
        + [(there, [key(81), key(85), key(88)])] + [base.chimes.last!].map { (at($0.0), $0.1) }
    p.airs = [(c - 1.5, 1.5, 0.11, true)] + base.airs.map { (at($0.0), $0.1, $0.2, $0.3) }
        + [(back + 0.2, 1.6, 0.12, true), (back + 0.2, 1.8, 0.06, false)]
    p.flybys = base.flybys.map { ($0.0 + c, $0.1 + c, $0.2, $0.3, $0.4, $0.5) } + [(back, back + 3.0, 0.2, 0.5, 0.5, 0.7)]
    p.thumps = [(c, 0.13), (there, 0.12)] + base.thumps.map { (at($0.0), $0.1) }
    p.clicks = base.clicks.map { $0 + c }
    p.ticks = base.ticks.map { ($0.0 + c, $0.1, $0.2, $0.3) }
    if base.unitTicks {                                                       // each unit's icon as it lands (stage.swift: 0.35 s, then every 0.12)
        for i in 0..<12 { p.ticks.append((wall + 0.45 + 0.12 * Double(i), 0.055, 2000 * pow(2, Double(i) / 12), 0.3 + 0.13 * Double(i % 4))) }
    }
    p.voice = base.voice.enumerated().map { i, v in i == base.voice.count - 1 ? base.meetVoice : (v < 0 ? -1 : at(v)) }
    return p
}()
let rate = 48_000.0, duration = plan.duration, beat = plan.beat
let n = Int(duration * rate)
var L = [Double](repeating: 0, count: n), R = [Double](repeating: 0, count: n)
var sendL = [Double](repeating: 0, count: n), sendR = [Double](repeating: 0, count: n)
func hz(_ midi: Double) -> Double { 440 * pow(2, (midi - 69) / 12) }
func smooth(_ x: Double) -> Double { let t = min(1, max(0, x)); return t * t * (3 - 2 * t) }
var seed: UInt64 = 0x9E3779B97F4A7C15
func noise() -> Double { seed = seed &* 6364136223846793005 &+ 1442695040888963407; return Double(Int64(bitPattern: seed >> 1) % 2_000_001) / 1_000_000 - 1 }

let chords = plan.chords
func chordEnd(_ i: Int) -> Double { i + 1 < chords.count ? chords[i + 1].0 : duration }
let pulseOn = plan.pulseOn, pulseOff = plan.pulseOff, hatsOn = plan.hatsOn, arpOn = plan.arpOn

// Sidechain: everything sustained dips a little after each kick.
func duck(_ t: Double) -> Double {
    guard t >= pulseOn && t < pulseOff + 0.6 else { return 1 }
    let tb = (t - pulseOn).truncatingRemainder(dividingBy: beat)
    return 1 - 0.32 * exp(-tb * 9)
}

// Pad: detuned soft-saw voices, slow attack, long release, panned by note.
for (i, chord) in chords.enumerated() {
    let s = chord.0, e = chordEnd(i)
    let a0 = max(0, Int((s - 0.2) * rate)), a1 = min(n, Int((e + 1.8) * rate))
    for (k, note) in chord.2.enumerated() {
        let f = hz(note), pan = 0.5 + 0.28 * (Double(k) / Double(max(1, chord.2.count - 1)) - 0.5)
        let gain = 0.055 * (i == 0 ? 0.8 : 1)
        for j in a0..<a1 {
            let t = Double(j) / rate, local = t - s
            let env = smooth(local / 1.3) * (t < e ? 1 : exp(-(t - e) / 0.7))
            if env < 1e-4 { continue }
            var v = 0.0
            for d in [-0.0011, 0.0011] {
                let ff = f * (1 + d)
                for h in 1...5 { v += sin(2 * .pi * ff * Double(h) * t + Double(h)) / Double(h) * exp(-Double(h - 1) * 0.65) }
            }
            let x = v * env * gain * duck(t) * (0.9 + 0.1 * sin(t * 0.7 + Double(k)))
            L[j] += x * (1 - pan); R[j] += x * pan
            sendL[j] += x * 0.6 * (1 - pan); sendR[j] += x * 0.6 * pan
        }
    }
    // Bass, entering with the pulse.
    let fb = hz(chord.1)
    for j in a0..<a1 {
        let t = Double(j) / rate
        guard t > pulseOn - 0.6 && t < duration else { continue }
        let env = smooth((t - max(s, pulseOn - 0.6)) / 0.4) * (t < e ? 1 : exp(-(t - e) / 0.25)) * smooth((t - (pulseOn - 0.6)) / 1.2)
        let endFade = t > pulseOff ? exp(-(t - pulseOff) / 1.6) : 1
        let x = (sin(2 * .pi * fb * t) + 0.35 * sin(4 * .pi * fb * t)) * 0.11 * env * endFade * duck(t)
        L[j] += x; R[j] += x
    }
}

// Kick on every beat, soft hats on the off-beats.
var t = pulseOn
while t < pulseOff - 0.01 {
    let j0 = Int(t * rate)
    for j in j0..<min(n, j0 + Int(0.4 * rate)) {
        let u = Double(j - j0) / rate
        let x = sin(2 * .pi * (48 * u + 70 / 32 * (1 - exp(-u * 32)))) * exp(-u * 9) * 0.32
        L[j] += x; R[j] += x
    }
    if t >= hatsOn {
        let h0 = Int((t + beat / 2) * rate)
        var prev = 0.0
        for j in h0..<min(n, h0 + Int(0.05 * rate)) {
            let w = noise(), hp = w - prev; prev = w
            let x = hp * exp(-Double(j - h0) / rate * 70) * 0.03
            L[j] += x * 0.8; R[j] += x * 1.2
        }
    }
    t += beat
}

// Bell: sine partials with a quick decay.
func bell(_ at: Double, _ midi: Double, _ gain: Double, _ decay: Double, _ pan: Double) {
    let f = hz(midi), j0 = Int(at * rate)
    for j in j0..<min(n, j0 + Int(decay * 5 * rate)) {
        let u = Double(j - j0) / rate
        let x = (sin(2 * .pi * f * u) + 0.28 * sin(2 * .pi * f * 2.01 * u) * exp(-u * 4) + 0.08 * sin(2 * .pi * f * 3.98 * u) * exp(-u * 9))
            * exp(-u / decay) * min(1, u / 0.004) * gain
        L[j] += x * (1 - pan); R[j] += x * pan
        sendL[j] += x * 0.9 * (1 - pan); sendR[j] += x * 0.9 * pan
    }
}
// Arpeggio in eighths from the first shot, quiet until the question is sent.
var step = 0
t = arpOn
while t < pulseOff - 0.01 {
    let i = chords.lastIndex(where: { $0.0 <= t + 0.001 })!
    let notes = chords[i].2.map { $0 + 12 }
    let pattern = [0, 2, 1, 3, 2, 1, 3, 2]
    let note = notes[pattern[step % pattern.count] % notes.count]
    let swell = smooth((t - arpOn) / 3) * (t < pulseOn ? 0.62 : 1) * (step % 2 == 0 ? 1 : 0.7)
    bell(t, note, 0.04 * swell, 0.32, step % 2 == 0 ? 0.35 : 0.65)
    step += 1; t += beat / 2
}
// A chime as each title lands.
for (at, notes) in plan.chimes {
    for (k, m) in notes.enumerated() { bell(at + Double(k) * 0.06, m, 0.05, 1.1, 0.35 + 0.3 * Double(k) / Double(notes.count)) }
}

// A click: the hinge settling as the phone closes.
func click(_ at: Double, _ gain: Double) {
    let j0 = Int(at * rate)
    var lp = 0.0
    for j in j0..<min(n, j0 + Int(0.03 * rate)) {
        let u = Double(j - j0) / rate
        lp += 0.35 * (noise() - lp)
        let x = (noise() - lp) * exp(-u * 260) * gain + sin(2 * .pi * 1900 * u) * exp(-u * 400) * gain * 0.4
        L[j] += x * 0.9; R[j] += x * 1.1
    }
}
// Air: a filtered-noise swell that rises into a moment and cuts off there, or falls away from it.
func air(_ at: Double, _ len: Double, _ gain: Double, rising: Bool) {
    let j0 = max(0, Int((rising ? at - len : at) * rate)), j1 = min(n, j0 + Int(len * rate))
    var lpL = 0.0, lpR = 0.0, hpL = 0.0, hpR = 0.0
    for j in j0..<j1 {
        let u = Double(j - j0) / (len * rate), shape = rising ? u * u * u : pow(1 - u, 3) * min(1, u * 40)
        let cut = 0.04 + 0.22 * (rising ? u : 1 - u)
        lpL += cut * (noise() - lpL); lpR += cut * (noise() - lpR)
        hpL += 0.01 * (lpL - hpL); hpR += 0.01 * (lpR - hpR)
        let l = (lpL - hpL) * shape * gain, r = (lpR - hpR) * shape * gain
        L[j] += l; R[j] += r; sendL[j] += l * 0.8; sendR[j] += r * 0.8
    }
}
for a in plan.airs { air(a.0, a.1, a.2, rising: a.3) }

// Flyby: band-passed air that swells as the camera skims a screen and fades as it leaves. Its centre rises toward the
// middle of the pass and falls after, like something passing close; it pans the way the camera travels, and a low
// band under it gives the pass some body. Kept under the music: a soft whoosh, a dB or two above it at the closest point.
let flyGain = Double(ProcessInfo.processInfo.environment["FLYBY"] ?? "1") ?? 1   // FLYBY=0 leaves the flybys out, to compare
func flyby(_ t0: Double, _ t1: Double, _ gain: Double, pan: (Double, Double), lift: Double = 1) {
    let j0 = max(0, Int(t0 * rate)), j1 = min(n, Int(t1 * rate)), len = Double(j1 - j0)
    var lowL = 0.0, bandL = 0.0, lowR = 0.0, bandR = 0.0, subL = 0.0, subR = 0.0
    for j in j0..<j1 {
        let u = Double(j - j0) / len
        let sw: Double = sin(Double.pi * min(1.0, u * 1.08))
        let env: Double = sw * sw * (0.75 + 0.25 * u)                            // swells in, passes, fades
        let d: Double = (u - 0.55) / 0.28
        let pass: Double = exp(-d * d)                                           // nearest the lens past the middle
        let fc: Double = 420.0 + 1700.0 * pass * lift
        let f: Double = 2.0 * sin(Double.pi * fc / rate), q = 1.25
        let nl = noise(), nr = noise()
        var hi = nl - lowL - q * bandL; bandL += f * hi; lowL += f * bandL
        hi = nr - lowR - q * bandR; bandR += f * hi; lowR += f * bandR
        subL += 0.004 * (nl - subL); subR += 0.004 * (nr - subR)
        let p: Double = pan.0 + (pan.1 - pan.0) * smooth(u)
        let g: Double = env * gain * flyGain
        let l: Double = (bandL * 0.55 + tanh(subL * 6.0)) * g, r: Double = (bandR * 0.55 + tanh(subR * 6.0)) * g
        L[j] += l * (1 - p) * 2; R[j] += r * p * 2
        sendL[j] += l * 0.5; sendR[j] += r * 0.5
    }
}
for f in plan.flybys { flyby(f.0, f.1, f.2, pan: (f.3, f.4), lift: f.5) }
// A soft low thump on the first beat, the pull back, the phone lying flat or closing, the lid, and the end card.
for (at, g) in plan.thumps {
    let j0 = Int(at * rate)
    for j in j0..<min(n, j0 + Int(1.2 * rate)) {
        let u = Double(j - j0) / rate
        let x = sin(2 * .pi * (38 * u + 30 / 14 * (1 - exp(-u * 14)))) * exp(-u * 3.2) * g
        L[j] += x; R[j] += x
    }
}
for c in plan.clicks { click(c, 0.12); click(c + 0.03, 0.06) }
// A haptic tick: a short glassy ping over a tiny felt knock, like the Taptic Engine under a picker as it crosses each row.
for (at, g, f, pan) in plan.ticks {
    let j0 = Int(at * rate)
    for j in j0..<min(n, j0 + Int(0.12 * rate)) {
        let u = Double(j - j0) / rate
        let x = (sin(2 * .pi * f * u) * exp(-u * 55) + 0.5 * sin(2 * .pi * f * 2.76 * u) * exp(-u * 120)
                 + 1.4 * sin(2 * .pi * 180 * u) * exp(-u * 90)) * min(1, u / 0.0008) * g
        L[j] += x * (1 - pan) * 2; R[j] += x * pan * 2
        sendL[j] += x * 0.6 * (1 - pan); sendR[j] += x * 0.6 * pan
    }
}
// The narration (dt-narration.md, omfs-narration.md): one clip per line, 48 kHz mono WAV, loudness-matched, in the
// folder given as the third argument. Missing clips are skipped, so the score builds without a voice too. The music
// ducks under the voice.
let VOICE: [(Double, String)] = plan.voice.enumerated().map { ($0.element, String(format: "line-%02d.wav", $0.offset + 1)) }.filter { $0.0 >= 0 }
    + [(plan.wallAt + plan.card + 0.45, plan.wallVoice)]
var V = [Double](repeating: 0, count: n)
func wavSamples(_ path: String) -> [Double] {
    let d = try! Data(contentsOf: URL(fileURLWithPath: path))
    func u32(_ o: Int) -> Int { Int(d[o]) | Int(d[o + 1]) << 8 | Int(d[o + 2]) << 16 | Int(d[o + 3]) << 24 }
    var o = 12
    while o + 8 <= d.count {
        let id = String(decoding: d[o..<o + 4], as: UTF8.self), len = u32(o + 4)
        if id == "fmt " { precondition(u32(o + 12) == 48_000 && d[o + 10] == 1, "voice clips must be 48 kHz mono") }
        if id == "data" {
            return stride(from: o + 8, to: min(d.count - 1, o + 8 + len), by: 2).map { Double(Int16(bitPattern: UInt16(d[$0]) | UInt16(d[$0 + 1]) << 8)) / 32768 }
        }
        o += 8 + len + (len & 1)
    }
    return []
}
let voiceDir = CommandLine.arguments.count > 3 ? CommandLine.arguments[3] : "."
var voiced = false
for (at, file) in VOICE where CommandLine.arguments.count > 3 && FileManager.default.fileExists(atPath: voiceDir + "/" + file) {
    let x = wavSamples(voiceDir + "/" + file), j0 = Int(at * rate)
    for (i, v) in x.enumerated() where j0 + i < n { V[j0 + i] += v }
    voiced = true
}
// With a voice, the music sits 6 dB lower overall and dips 9 dB more under each line, so the voice reads ~10 dB clear.
let musicGain = voiced ? 0.5 : 1.0, duckDepth = 0.65
var duckEnv = [Double](repeating: 1, count: n)
do {
    var lvl = 0.0, hold = 0
    let att = 1 - exp(-1 / (0.03 * rate)), rel = 1 - exp(-1 / (0.45 * rate))
    for j in 0..<n {
        if abs(V[j]) > 0.02 { hold = Int(0.25 * rate) }
        let target = hold > 0 ? 1.0 : 0.0
        if hold > 0 { hold -= 1 }
        lvl += (target - lvl) * (target > lvl ? att : rel)
        duckEnv[j] = voiced ? 1 - duckDepth * lvl : 1
    }
}

// Reverb on the send: a small Schroeder network per side.
func reverb(_ input: [Double], _ offset: Int) -> [Double] {
    var out = [Double](repeating: 0, count: n)
    for (ms, fb) in [(29.7, 0.84), (37.1, 0.83), (41.1, 0.82), (43.7, 0.81)] {
        let d = Int(ms * 48) + offset
        var buf = [Double](repeating: 0, count: d), idx = 0, damp = 0.0
        for j in 0..<n {
            let y = buf[idx]
            damp = y * 0.6 + damp * 0.4
            buf[idx] = input[j] + damp * fb
            idx = (idx + 1) % d
            out[j] += y * 0.25
        }
    }
    for ms in [5.0, 1.7] {
        let d = Int(ms * 48) + offset / 3
        var buf = [Double](repeating: 0, count: d), idx = 0
        for j in 0..<n {
            let y = buf[idx], x = out[j]
            buf[idx] = x + y * 0.5
            out[j] = y - 0.5 * x
            idx = (idx + 1) % d
        }
    }
    return out
}
let wetL = reverb(sendL, 0), wetR = reverb(sendR, 23)

// Master: mix, gentle saturation, fades, normalise to -1 dBFS.
var peak = 0.0
for j in 0..<n {
    let t = Double(j) / rate
    let fade = smooth(t / 0.4) * (1 - smooth((t - (duration - 1.6)) / 1.6))
    let vfade = smooth(t / 0.4) * (1 - smooth((t - (duration - 0.5)) / 0.5))   // the voice skips the long closing fade
    L[j] = tanh(((L[j] + wetL[j] * 0.55) * duckEnv[j] * musicGain * fade + V[j] * vfade) * 1.1)
    R[j] = tanh(((R[j] + wetR[j] * 0.55) * duckEnv[j] * musicGain * fade + V[j] * vfade) * 1.1)
    peak = max(peak, abs(L[j]), abs(R[j]))
}
let scale = 0.89 / peak
var data = Data()
func put32(_ v: UInt32) { withUnsafeBytes(of: v.littleEndian) { data.append(contentsOf: $0) } }
func put16(_ v: UInt16) { withUnsafeBytes(of: v.littleEndian) { data.append(contentsOf: $0) } }
data.append(contentsOf: Array("RIFF".utf8)); put32(UInt32(36 + n * 4)); data.append(contentsOf: Array("WAVEfmt ".utf8))
put32(16); put16(1); put16(2); put32(48_000); put32(48_000 * 4); put16(4); put16(16)
data.append(contentsOf: Array("data".utf8)); put32(UInt32(n * 4))
var pcm = [Int16](repeating: 0, count: n * 2)
for j in 0..<n { pcm[2 * j] = Int16(L[j] * scale * 32767); pcm[2 * j + 1] = Int16(R[j] * scale * 32767) }
pcm.withUnsafeBytes { data.append(contentsOf: $0) }
try! data.write(to: URL(fileURLWithPath: CommandLine.arguments[2]))
print("wrote \(CommandLine.arguments[2])")
