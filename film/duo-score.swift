// Original score for the Residency film on iPhone Duo (duo.swift): synthesized, so there is nothing to license.
// About 86 BPM (0.7 s beats): the beat comes in as the phone opens flat (9.4 s), each of the app's views lands on a bar
// (every 2.8 s from 17.8 s), Siri, Muse and Claude get their own bars (31.8 s to 47.9 s); the camera flies low over the
// Command center, pulls back to the whole phone (52.25 s) and the fold closes on a soft click (53.65 s) before the end
// card (54.6 s). Each low glide over a screen (drone.swift) has its own flyby: air that swells and passes, its pitch
// rising and falling as the camera goes over, panned the way the camera travels.
// The film has since grown a "Meet" card, a cold open and a MacBook (stage.swift, `res`): the times here are the earlier
// film's, and T() places them on the film as it is now. The card (0-4.4 s) gets a chord and two bells; the cold open
// (4.4-13.3 s) its own sounds: a tick as a finger touches Scrub in and as the Touch ID sheet comes up, a chime as the
// finger matches, the incision as a long, fine slice drawn across the stereo field the way the cut runs with the
// camera's flyby under it, the lips parting, air settling as the camera comes down over the map, and a soft low note
// as it reaches the earlier film's own view of it. After the
// fold, a new chord carries the pull back to the Mac, a chime as it is found, and air into the lid's close.
// Writes a 48 kHz stereo 16-bit WAV.  Usage: swiftc -O -swift-version 5 duo-score.swift -o duo-score && ./duo-score out.wav [narration-duo]
import Foundation

// The film opens on its "Meet Residency" card (4.4 s), then the 8.9 s cold open, which takes the place of the earlier
// film's first second (30 frames); from the end card on, it is 12.8 s later again: the MacBook (5.2 s)
// and the wall of features (7.6 s, stage.swift's "the wall"). `shift` moves the sounds written
// for the film before it had the card and the longer cold open (when the earlier film ran 176 frames later).
let card = 4.4, open = 8.9, cutA = 4.5
let lead = card + open - 1.0, macHold = 5.2 + 7.6, shift = lead - 176.0 / 30
func T(_ x: Double) -> Double { x < 54.4 ? x + lead : x + lead + macHold }
let wallT = T(54.6) - 7.6                                 // the wall of features, up to the end card
let rate = 48_000.0, duration = T(59.4), beat = 0.7
let n = Int(duration * rate)
var L = [Double](repeating: 0, count: n), R = [Double](repeating: 0, count: n)
var sendL = [Double](repeating: 0, count: n), sendR = [Double](repeating: 0, count: n)
func hz(_ midi: Double) -> Double { 440 * pow(2, (midi - 69) / 12) }
func smooth(_ x: Double) -> Double { let t = min(1, max(0, x)); return t * t * (3 - 2 * t) }
var seed: UInt64 = 0x9E3779B97F4A7C15
func noise() -> Double { seed = seed &* 6364136223846793005 &+ 1442695040888963407; return Double(Int64(bitPattern: seed >> 1) % 2_000_001) / 1_000_000 - 1 }

// Chords: start time, bass root, pad notes.
let chords: [(Double, Double, [Double])] = ([
    (0.0, 38, [57, 61, 64, 66]),   // Dmaj9: close on the map
    (4.8, 35, [57, 62, 66, 73]),   // Bm9: "114 programs. One map."
    (7.6, 31, [59, 62, 66, 69]),   // Gmaj9: it unfolds
    (12.2, 33, [61, 64, 66, 71]),  // A6/9: into your list
    (15.0, 35, [57, 62, 66, 69]),  // Bm7: narrowed to your list
    (17.8, 31, [59, 62, 66, 74]),  // Gmaj7: a program in depth
    (20.6, 38, [57, 61, 64, 66]),  // Dmaj9: Compare
    (23.4, 35, [57, 62, 66, 73]),  // Bm9: Deadlines
    (26.2, 31, [59, 62, 66, 69]),  // Gmaj9: Externships
    (29.0, 33, [61, 64, 66, 71]),  // A6/9: the Rank list
    (31.8, 38, [57, 61, 64, 66]),  // Dmaj9: ask Siri
    (34.6, 35, [57, 62, 66, 73]),  // Bm9: Siri answers
    (37.4, 31, [59, 62, 66, 69]),  // Gmaj9: Muse
    (41.6, 33, [61, 64, 66, 71]),  // A6/9: Claude
    (45.1, 31, [59, 62, 66, 74]),  // Gmaj7: Recent changes, with Undo
    (47.9, 35, [57, 62, 66, 69]),  // Bm7: low over the Command center
    (52.1, 31, [59, 62, 66, 74]),  // Gmaj7: it folds; "Folded or open."
    (54.6, 38, [57, 61, 64, 69, 76]), // Dmaj9, held to the end
].map { (T($0.0), $0.1, $0.2) } + [
    (0.0, 31, [59, 62, 66, 69]),      // Gmaj9: the card, "Meet Residency"
    (card, 38, [50, 57, 64]),         // the cold open: open fifths, low, over the door
    (card + cutA, 35, [50, 57, 62, 66]),   // Bm(add11): the cut
    (wallT, 35, [57, 62, 66, 73]), (wallT + 0.7, 31, [59, 62, 66, 69]), (wallT + 3.7, 33, [61, 64, 66, 71]),   // the wall, its pull back, all of it
    (60.5 + shift, 33, [61, 64, 66, 71]),  // A6/9: back from the phone to the Mac beside it
]).sorted { $0.0 < $1.0 }
func chordEnd(_ i: Int) -> Double { i + 1 < chords.count ? chords[i + 1].0 : duration }
let pulseOn = T(9.4), pulseOff = T(54.2), hatsOn = T(13.6), arpOn = T(1.2)

// Sidechain: everything sustained dips a little after each kick.
func duck(_ t: Double) -> Double {
    if t >= wallT && t < wallT + 7.8 { return 1 - 0.32 * exp(-(t - wallT).truncatingRemainder(dividingBy: beat) * 9) }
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
        let endFade = t >= wallT ? smooth((t - wallT) / 0.5) * (t > wallT + 7.2 ? exp(-(t - wallT - 7.2) / 1.6) : 1) : t > pulseOff ? exp(-(t - pulseOff) / 1.6) : 1
        let x = (sin(2 * .pi * fb * t) + 0.35 * sin(4 * .pi * fb * t)) * 0.11 * env * endFade * duck(t)
        L[j] += x; R[j] += x
    }
}

// Kick on every beat, soft hats on the off-beats.
var t = pulseOn
while t < pulseOff - 0.01 || (t >= wallT && t < wallT + 7.2) {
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
    if t >= pulseOff - 0.01 && t < wallT { t = wallT }                       // and again under the wall
    if t >= wallT + 7.2 { break }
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
while t < pulseOff - 0.01 || (t >= wallT && t < wallT + 7.2) {
    let i = chords.lastIndex(where: { $0.0 <= t + 0.001 })!
    let notes = chords[i].2.map { $0 + 12 }
    let pattern = [0, 2, 1, 3, 2, 1, 3, 2]
    let note = notes[pattern[step % pattern.count] % notes.count]
    let swell = smooth((t - arpOn) / 3) * (t < pulseOn ? 0.62 : 1) * (step % 2 == 0 ? 1 : 0.7)
    bell(t, note, 0.04 * swell, 0.32, step % 2 == 0 ? 0.35 : 0.65)
    step += 1; t += beat / 2
    if t >= pulseOff - 0.01 && t < wallT { t = wallT }
}
// A chime as each title lands.
for (at, notes) in [(4.75, [76.0, 81]), (9.45, [78.0, 85]), (17.75, [81.0, 86]), (31.75, [78.0, 85]), (37.35, [76.0, 81]), (41.55, [78.0, 83]), (45.05, [76.0, 81]), (52.05, [81.0, 86]), (55.4, [81.0, 88, 93])] {
    for (k, m) in notes.enumerated() { bell(T(at) + Double(k) * 0.06, m, 0.05, 1.1, 0.35 + 0.3 * Double(k) / Double(notes.count)) }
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
air(T(9.4), 1.8, 0.16, rising: true)      // the cover half swings open
air(T(9.4), 1.4, 0.08, rising: false)
air(T(53.65), 1.6, 0.12, rising: true)    // and closes again
air(T(54.6), 1.2, 0.14, rising: true)     // into the end card
air(T(55.25), 1.6, 0.09, rising: false)   // the orb opens into its wave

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
// FLYBY_ONLY="t0-t1" writes just one flyby (that long, panned left to right) to the output, unnormalised, to mix into
// another film's soundtrack: the journey film (journey.swift) plays these glides under its own score.
if let only = ProcessInfo.processInfo.environment["FLYBY_ONLY"] {
    let p = only.split(separator: "-").map { Double($0)! }
    for j in 0..<n { L[j] = 0; R[j] = 0 }
    flyby(p[0], p[1], 0.33, pan: (0.3, 0.7))
    var out = Data("RIFF".utf8)
    func le<T: FixedWidthInteger>(_ v: T) { withUnsafeBytes(of: v.littleEndian) { out.append(contentsOf: $0) } }
    let frames = Int((p[1] + 0.1) * rate)
    le(UInt32(36 + frames * 4)); out.append(contentsOf: Data("WAVEfmt ".utf8)); le(UInt32(16)); le(UInt16(1)); le(UInt16(2))
    le(UInt32(48_000)); le(UInt32(48_000 * 4)); le(UInt16(4)); le(UInt16(16)); out.append(contentsOf: Data("data".utf8)); le(UInt32(frames * 4))
    for j in 0..<frames { le(Int16(max(-1, min(1, L[j])) * 32767)); le(Int16(max(-1, min(1, R[j])) * 32767)) }
    try! out.write(to: URL(fileURLWithPath: CommandLine.arguments[1]))
    exit(0)
}
flyby(T(17.4), T(20.8), 0.33, pan: (0.3, 0.7))              // along a program's training
flyby(T(20.4), T(23.6), 0.29, pan: (0.32, 0.68))             // across Compare
flyby(T(23.2), T(26.4), 0.29, pan: (0.45, 0.55), lift: 0.8)  // down Deadlines
flyby(T(26.0), T(29.2), 0.29, pan: (0.32, 0.66))             // over Externships
flyby(T(28.8), T(32.3), 0.29, pan: (0.45, 0.56), lift: 0.8)  // down the Rank list
flyby(T(47.3), T(51.2), 0.36, pan: (0.3, 0.72))              // low over the Command center
air(T(52.25), 1.4, 0.13, rising: true)                    // the pull back to the whole phone
air(T(52.25), 1.1, 0.05, rising: false)
// A soft low thump as it lies flat, as it closes, and where the beat lets go.
for (at, g) in [(T(9.4), 0.19), (T(53.65), 0.13), (T(54.6), 0.17), (card, 0.12), (card + open, 0.13)] {   // and a soft one as it reaches the film's own view
    let j0 = Int(at * rate)
    for j in j0..<min(n, j0 + Int(1.2 * rate)) {
        let u = Double(j - j0) / rate
        let x = sin(2 * .pi * (38 * u + 30 / 14 * (1 - exp(-u * 14)))) * exp(-u * 3.2) * g
        L[j] += x; R[j] += x
    }
}
click(T(53.65), 0.12); click(T(53.68), 0.06)

// The cold open. A slice: band-passed noise whose centre climbs as the blade runs, panned from bottom left to top right.
func slice(_ at: Double, _ len: Double, _ gain: Double) {
    let j0 = Int(at * rate), j1 = min(n, j0 + Int(len * rate))
    var low = 0.0, band = 0.0, lowR = 0.0, bandR = 0.0
    for j in j0..<j1 {
        let u = Double(j - j0) / Double(j1 - j0)
        let env = pow(sin(Double.pi * min(1, u * 1.15)), 2) * (0.6 + 0.4 * u)
        let fc = 2200 + 5200 * u, f = 2 * sin(Double.pi * fc / rate), q = 0.7
        var hi = noise() - low - q * band; band += f * hi; low += f * band
        hi = noise() - lowR - q * bandR; bandR += f * hi; lowR += f * bandR
        let p = 0.2 + 0.6 * u
        L[j] += band * env * gain * (1 - p) * 2; R[j] += bandR * env * gain * p * 2
        sendL[j] += band * env * gain * 0.6; sendR[j] += bandR * env * gain * 0.6
    }
}
bell(0.35, 81, 0.04, 1.1, 0.4); bell(0.41, 86, 0.03, 1.1, 0.6)  // the card
air(card - 1.5, 1.5, 0.1, rising: true)                         // into the cold open
click(card + 1.78, 0.04)                                        // a touch on Scrub in
click(card + 2.15, 0.05); bell(card + 2.15, 86, 0.018, 0.25, 0.5)   // the Touch ID sheet comes up
bell(card + 3.35, 81, 0.045, 0.9, 0.45); bell(card + 3.41, 88, 0.035, 0.9, 0.55)   // the finger matches
air(card + 3.55, 1.0, 0.07, rising: true)                      // the glide down to the corner
slice(card + cutA - 0.05, 2.45, 0.075)                         // the blade's run, corner to corner, slowed
flyby(card + cutA - 0.1, card + cutA + 2.5, 0.3, pan: (0.35, 0.65), lift: 0.9)   // and the camera low behind it
air(card + cutA + 1.95, 1.5, 0.12, rising: false)              // the lips spring apart
air(card + cutA + 2.0, 1.3, 0.06, rising: true)
air(card + open - 2.2, 2.2, 0.1, rising: false)                // settling down over the map
// The ending, after the fold: back from the phone to find the Mac, a chime as it is there, air into the lid's close.
air(61.9 + shift, 1.7, 0.09, rising: true); air(61.9 + shift, 1.3, 0.04, rising: false)
for (k, m) in [81.0, 85, 88].enumerated() { bell(63.35 + shift + Double(k) * 0.07, m, 0.035, 1.0, 0.35 + 0.15 * Double(k)) }
air(65.45 + shift, 1.6, 0.09, rising: true); click(65.45 + shift, 0.1); click(65.48 + shift, 0.05)
// The wall of features: the beat comes back under it; air and a pass as the camera pulls back, a chime as it is all there.
air(wallT + 0.9, 1.6, 0.12, rising: true); air(wallT + 0.9, 1.8, 0.06, rising: false)
flyby(wallT + 0.7, wallT + 3.7, 0.2, pan: (0.5, 0.5), lift: 0.7)
for (k, m) in [81.0, 85, 88].enumerated() { bell(wallT + 3.3 + Double(k) * 0.06, m, 0.05, 1.1, 0.35 + 0.15 * Double(k)) }
// The narration (duo-narration.md): one clip per line, 48 kHz mono WAV, loudness-matched, in the folder given as the
// second argument. Missing clips are skipped, so the score builds without a voice too (journey.swift uses these shots
// under its own narration). The music ducks under the voice.
let VOICE: [(Double, String)] = [(1.0, "line-01.wav"), (9.7, "line-02.wav"), (18.1, "line-03.wav"), (23.7, "line-04.wav"),
    (29.2, "line-05.wav"), (34.5, "line-06.wav"), (37.7, "line-07.wav"), (45.5, "line-08.wav"), (51.95, "line-09.wav"),
    (55.7, "line-13.wav")].map { (T($0.0), $0.1) } + [(0.6, "line-11.wav"), (card + cutA - 0.1, "line-12.wav"), (wallT + 0.45, "line-14.wav")]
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
let voiceDir = CommandLine.arguments.count > 2 ? CommandLine.arguments[2] : "."
var voiced = false
for (at, file) in VOICE where CommandLine.arguments.count > 2 && FileManager.default.fileExists(atPath: voiceDir + "/" + file) {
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
    let cold = 1 + 1.3 * (1 - smooth((t - 6.0) / 0.4))                  // the cold open has no voice to sit under
    L[j] = tanh(((L[j] + wetL[j] * 0.55) * duckEnv[j] * musicGain * fade * cold + V[j] * vfade) * 1.1)
    R[j] = tanh(((R[j] + wetR[j] * 0.55) * duckEnv[j] * musicGain * fade * cold + V[j] * vfade) * 1.1)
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
try! data.write(to: URL(fileURLWithPath: CommandLine.arguments[1]))
print("wrote \(CommandLine.arguments[1])")
