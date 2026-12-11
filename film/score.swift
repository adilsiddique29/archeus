// Original score for the "Ask archeus" film: synthesized, so there is nothing to license.
// 100 BPM (0.6 s beats) to match the cuts in cut.swift; the key and mouse clicks sit on the exact frames
// of the recording (shoot.cjs). Writes a 48 kHz stereo 16-bit WAV.
// Usage: swiftc -O -swift-version 5 score.swift -o score && ./score out.wav [narration-ask]
import Foundation

let rate = 48_000.0, duration = 70.2, beat = 0.6
let n = Int(duration * rate)
var L = [Double](repeating: 0, count: n), R = [Double](repeating: 0, count: n)
var sendL = [Double](repeating: 0, count: n), sendR = [Double](repeating: 0, count: n)
func hz(_ midi: Double) -> Double { 440 * pow(2, (midi - 69) / 12) }
func smooth(_ x: Double) -> Double { let t = min(1, max(0, x)); return t * t * (3 - 2 * t) }
var seed: UInt64 = 0x9E3779B97F4A7C15
func noise() -> Double { seed = seed &* 6364136223846793005 &+ 1442695040888963407; return Double(Int64(bitPattern: seed >> 1) % 2_000_001) / 1_000_000 - 1 }

// Chords: start time, bass root, pad notes.
let chords: [(Double, Double, [Double])] = [
    (0.0, 38, [57, 61, 64, 66]),   // Dmaj9: the question, the orb
    (6.0, 35, [57, 62, 66, 73]),   // Bm9: "Ask archeus", typing
    (10.2, 31, [59, 62, 66, 69]),  // Gmaj9: sent; the answer
    (15.6, 33, [61, 64, 66, 71]),  // A6/9: the source
    (20.4, 35, [57, 62, 66, 69]),  // Bm7: the note
    (24.6, 28, [55, 59, 62, 66]),  // Em9: choose your model
    (30.0, 31, [59, 62, 66, 69]),  // Gmaj9: beyond the slides
    (42.6, 33, [61, 64, 66, 71]),  // A6/9: vignette me
    (51.0, 35, [57, 62, 66, 73]),  // Bm9: keep what matters
    (61.2, 31, [59, 62, 66, 74]),  // Gmaj7: the phone
    (66.0, 38, [57, 61, 64, 69, 76]), // Dmaj9, held to the end
]
func chordEnd(_ i: Int) -> Double { i + 1 < chords.count ? chords[i + 1].0 : duration }
let pulseOn = 10.2, pulseOff = 66.0, hatsOn = 15.6, arpOn = 2.4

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
for (at, notes) in [(0.45, [76.0, 81]), (6.3, [81.0, 88]), (15.8, [78.0, 85]), (20.55, [81.0, 86]), (24.8, [79.0, 86]), (30.2, [81.0, 88]), (42.8, [78.0, 85]), (51.2, [81.0, 86]), (61.4, [78.0, 83]), (66.8, [81.0, 88, 93])] {
    for (k, m) in notes.enumerated() { bell(at + Double(k) * 0.06, m, 0.05, 1.1, 0.35 + 0.3 * Double(k) / Double(notes.count)) }
}

// Key clicks while typing (question, then the sticky note), and the tap on the source.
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
// Typing lands on the frames where each character appears (the same timing rules as shoot.cjs).
do {
    var k = 3.85 + 4.2
    for (i, ch) in "If afterload rises, what happens to ESV?".enumerated() {
        k += ch == " " ? 0.062 : 0.038 + (i % 7 == 3 ? 0.02 : 0) + (i % 5 == 1 ? 0.008 : 0)
        if ch != " " { click(k, 0.085 + 0.03 * noise()) } else { click(k, 0.05) }
    }
    k = 15.2 + 7.2
    for (i, ch) in "Afterload \u{2191} \u{2192} ESV \u{2191} \u{2192} stroke volume \u{2193}".enumerated() {
        k += ch == " " ? 0.04 : 0.043 + (i % 4 == 2 ? 0.014 : 0)
        click(k, ch == " " ? 0.045 : 0.08 + 0.03 * noise())
    }
    // the features recording (shoot2.cjs): two questions, the second counting on from the first
    var n2 = 0
    k = 5.05 + 27.6
    for ch in "Does afterload change cardiac output?" {
        k += ch == " " ? 0.058 : 0.036 + (n2 % 7 == 3 ? 0.018 : 0); n2 += 1
        click(k, ch == " " ? 0.05 : 0.08 + 0.03 * noise())
    }
    k = 23.65 + 29.4
    for ch in "Why does stroke volume fall when afterload rises?" {
        k += ch == " " ? 0.05 : 0.032 + (n2 % 6 == 2 ? 0.016 : 0); n2 += 1
        click(k, ch == " " ? 0.05 : 0.08 + 0.03 * noise())
    }
}
// Mouse: the orb, send, the source, and the double-click that drops the note.
for at in [4.2, 10.2, 18.6, 21.9, 22.02, 27.6, 29.4, 32.2, 34.7, 44.4, 47.4, 50.3, 52.7, 55.4, 58.1, 59.4] { click(at, 0.17) }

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
air(4.2, 0.5, 0.16, rising: false)     // the orb lifts off to the chat
air(10.2, 1.5, 0.15, rising: true)     // into the answer
air(66.0, 1.2, 0.16, rising: true)     // into the end card
air(66.65, 1.6, 0.10, rising: false)   // the orb opens into its wave
// A soft low thump where the beat comes in and where it lets go.
for at in [10.2, 66.0] {
    let j0 = Int(at * rate)
    for j in j0..<min(n, j0 + Int(1.2 * rate)) {
        let u = Double(j - j0) / rate
        let x = sin(2 * .pi * (38 * u + 30 / 14 * (1 - exp(-u * 14)))) * exp(-u * 3.2) * 0.19
        L[j] += x; R[j] += x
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

// The narration (ask-narration.md): one clip per line, 48 kHz mono WAV, loudness-matched, in the folder given as the
// second argument. Missing clips are skipped, so the score builds without a voice too. The music ducks under the voice.
let VOICE: [(Double, String)] = [(2.7, "line-01.wav"), (9.4, "line-02.wav"), (17.5, "line-03.wav"), (21.75, "line-04.wav"),
    (26.45, "line-05.wav"), (32.3, "line-06.wav"), (38.3, "line-06b.wav"), (44.2, "line-07.wav"), (53.2, "line-08.wav"),
    (62.5, "line-09.wav"), (66.5, "line-10.wav")]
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

// Master: mix, gentle saturation, fades, normalise to -1 dBFS. The voice skips the long closing fade.
var peak = 0.0
for j in 0..<n {
    let t = Double(j) / rate
    let fade = smooth(t / 0.4) * (1 - smooth((t - (duration - 1.6)) / 1.6))
    let vfade = smooth(t / 0.4) * (1 - smooth((t - (duration - 0.5)) / 0.5))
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
try! data.write(to: URL(fileURLWithPath: CommandLine.arguments[1]))
print("wrote \(CommandLine.arguments[1])")
