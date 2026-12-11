// Original score for "From boards to the OR", the journey film (journey.swift): synthesized, so there is nothing to license.
// 100 BPM (0.6 s beats). The pads open under the three opening titles, the pulse comes in with the first chapter (8.6 s),
// each chapter lands with an air swell, a low thump and a chime (8.6, 26.6, 44.4 s), and the beat lets go into
// "From boards to the OR." (75.9 s) before the end card (78.9 s).
// Writes a 48 kHz stereo 16-bit WAV.  Usage: swiftc -O -swift-version 5 journey-score.swift -o journey-score && ./journey-score out.wav [narration]
import Foundation

// Event times below are story times (the picture's, before journey.swift's holds); F() moves them onto the film's clock.
// The same holds as journey.swift: story [at, at + span] fills span + add seconds of film.
let holds: [(at: Double, span: Double, add: Double)] = [(10.1, 0.5, 3.0), (28.1, 0.5, 4.0), (45.9, 0.5, 4.0)]
func F(_ t: Double) -> Double {
    var out = t
    for h in holds where t > h.at { out += t >= h.at + h.span ? h.add : (t - h.at) / h.span * h.add }
    return out
}
let rate = 48_000.0, duration = F(84.5), beat = 0.6
let n = Int(duration * rate)
var L = [Double](repeating: 0, count: n), R = [Double](repeating: 0, count: n)
var sendL = [Double](repeating: 0, count: n), sendR = [Double](repeating: 0, count: n)
func hz(_ midi: Double) -> Double { 440 * pow(2, (midi - 69) / 12) }
func smooth(_ x: Double) -> Double { let t = min(1, max(0, x)); return t * t * (3 - 2 * t) }
var seed: UInt64 = 0x9E3779B97F4A7C15
func noise() -> Double { seed = seed &* 6364136223846793005 &+ 1442695040888963407; return Double(Int64(bitPattern: seed >> 1) % 2_000_001) / 1_000_000 - 1 }

// Chords: start time, bass root, pad notes.
let chords: [(Double, Double, [Double])] = [
    (0, 38, [57, 61, 64, 66]),   // Boards.
    (2.25, 35, [57, 62, 66, 73]),   // The OR.
    (5.6, 31, [59, 62, 66, 69]),   // one suite
    (8.6, 38, [57, 61, 64, 66]),   // chapter 1: Boards
    (11.0, 35, [57, 62, 66, 73]),   // Deck Tutor home
    (13.4, 31, [59, 62, 66, 69]),   // search
    (16.4, 33, [61, 64, 66, 71]),   // Teach
    (19.4, 38, [57, 61, 64, 66]),
    (22.4, 35, [57, 62, 66, 73]),   // Recall
    (24.8, 31, [59, 62, 66, 74]),
    (26.6, 33, [61, 64, 66, 71]),   // chapter 2: The Match
    (29.0, 38, [57, 61, 64, 66]),   // the map
    (31.4, 35, [57, 62, 66, 73]),
    (33.8, 31, [59, 62, 66, 69]),
    (36.8, 33, [61, 64, 66, 71]),   // a program, Compare
    (39.2, 38, [57, 61, 64, 66]),
    (41.6, 35, [57, 62, 66, 73]),
    (44.4, 31, [59, 62, 66, 69]),   // chapter 3: The OR
    (46.8, 38, [57, 61, 64, 66]),   // OMFS search
    (49.4, 35, [57, 62, 66, 73]),
    (52.2, 31, [59, 62, 66, 69]),   // Teach
    (55.4, 33, [61, 64, 66, 71]),
    (58.8, 35, [57, 62, 66, 69]),   // Record the lecture.
    (60.8, 31, [59, 62, 66, 74]),   // recording
    (63.2, 38, [57, 61, 64, 66]),
    (65.6, 35, [57, 62, 66, 73]),
    (68.0, 31, [59, 62, 66, 69]),
    (70.2, 33, [61, 64, 66, 71]),   // Keep what was said.
    (72.0, 38, [57, 61, 64, 66]),   // review
    (74.6, 35, [57, 62, 66, 73]),
    (75.9, 31, [59, 62, 66, 69]),   // From boards to the OR.
    (78.9, 38, [57, 61, 64, 69, 76]), // Dmaj9, held to the end
].map { (F($0.0), $0.1, $0.2) }
func chordEnd(_ i: Int) -> Double { i + 1 < chords.count ? chords[i + 1].0 : duration }
let pulseOn = F(8.6), pulseOff = F(75.8), hatsOn = F(11.0), arpOn = 0.6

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
for (at, notes) in [(0.5, [74.0, 78]), (1.4, [76.0, 81]), (2.3, [78.0, 85]), (8.95, [78.0, 85]), (26.95, [76.0, 81]), (44.75, [81.0, 86]), (58.9, [78.0, 83]), (70.3, [76.0, 81]), (76.15, [78.0, 85]), (79.65, [81.0, 88, 93])] {
    for (k, m) in notes.enumerated() { bell(F(at) + Double(k) * 0.06, m, 0.05, 1.1, 0.35 + 0.3 * Double(k) / Double(notes.count)) }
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
for at in [8.6, 26.6, 44.4].map(F) { air(at, 1.8, 0.15, rising: true); air(at, 1.4, 0.07, rising: false) }   // into each chapter
air(F(75.9), 1.8, 0.12, rising: true)     // the beat lets go
air(F(78.9), 1.2, 0.14, rising: true)     // into the end card
air(F(79.55), 1.6, 0.09, rising: false)   // the orb opens into its wave
// A soft low thump on each chapter and where the beat lets go.
for (at, g) in [(8.6, 0.19), (26.6, 0.17), (44.4, 0.19), (75.9, 0.13), (78.9, 0.17)] {
    let j0 = Int(F(at) * rate)
    for j in j0..<min(n, j0 + Int(1.2 * rate)) {
        let u = Double(j - j0) / rate
        let x = sin(2 * .pi * (38 * u + 30 / 14 * (1 - exp(-u * 14)))) * exp(-u * 3.2) * g
        L[j] += x; R[j] += x
    }
}
// The narration (journey-narration.md): one clip per line, 48 kHz mono WAV, loudness-matched, in the folder given as the
// second argument. Missing clips are skipped, so the score builds without a voice too. The music ducks under the voice.
// Film times (after the holds).
let VOICE: [(Double, String)] = [(1.4, "line-01.wav"), (6.0, "line-02.wav"), (8.95, "line-03.wav"), (11.66, "line-04.wav"),
    (15.2, "line-05.wav"), (20.0, "line-06.wav"), (25.7, "line-07.wav"), (29.95, "line-08.wav"),
    (34.13, "line-09.wav"), (37.4, "line-10.wav"), (44.3, "line-11.wav"), (51.85, "line-12.wav"),
    (55.14, "line-13.wav"), (59.3, "line-14.wav"), (64.2, "line-15.wav"), (70.3, "line-16.wav"),
    (74.4, "line-17.wav"), (81.6, "line-18.wav"), (87.15, "line-19.wav"), (91.8, "line-20.wav")]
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
for (at, file) in VOICE where FileManager.default.fileExists(atPath: voiceDir + "/" + file) {
    let x = wavSamples(voiceDir + "/" + file), j0 = Int(at * rate)
    for (i, v) in x.enumerated() where j0 + i < n { V[j0 + i] += v }
    voiced = true
}
// With a voice, the music sits 6 dB lower overall and dips 9 dB more under each line, so the voice reads ~10 dB clear.
let musicGain = voiced ? 0.5 : 1.0, duckDepth = voiced ? 0.65 : 0.5
// duck: follow the voice's level (fast attack, slow release) and pull the music down under it
var duckEnv = [Double](repeating: 1, count: n)
do {
    var lvl = 0.0
    let att = 1 - exp(-1 / (0.03 * rate)), rel = 1 - exp(-1 / (0.45 * rate))
    var hold = 0
    for j in 0..<n {
        let a = abs(V[j])
        if a > 0.02 { hold = Int(0.25 * rate) }
        let target = hold > 0 ? 1.0 : 0.0
        if hold > 0 { hold -= 1 }
        lvl += (target - lvl) * (target > lvl ? att : rel)
        duckEnv[j] = 1 - duckDepth * lvl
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
    L[j] = tanh(((L[j] + wetL[j] * 0.55) * duckEnv[j] * musicGain + V[j]) * 1.1) * fade
    R[j] = tanh(((R[j] + wetR[j] * 0.55) * duckEnv[j] * musicGain + V[j]) * 1.1) * fade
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
