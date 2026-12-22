// Original score for every film: Deck Tutor, OMFS and Residency on Mac and iPhone Duo (stage.swift): synthesized, so there is
// nothing to license. Built from the Residency film's score (duo-score.swift): the same pad, pulse, bells and air, on
// each film's own cuts, and each film in its own key and tempo: Deck Tutor quicker and brighter (a whole tone up, 97
// BPM), OMFS slower and deeper (a fourth down, 75 BPM). Each opens on its "Meet" card: a soft chord and a bell under
// the icon, air rising into the film and a low hit as it starts; the plans below are on the film's own clock, after
// the card. The end card keeps one sound for every film: the same held chord and three bells, untransposed.
// Writes a 48 kHz stereo 16-bit WAV.
// Usage: swiftc -O -swift-version 5 stage-score.swift -o stage-score && ./stage-score <dt|omfs|res|ask|tour|suite> out.wav [narration-dt]
import Foundation

struct Plan {
    var duration: Double; var chords: [(Double, Double, [Double])]
    var pulseOn: Double, pulseOff: Double, hatsOn: Double, arpOn: Double
    var chimes: [(Double, [Double])]
    var airs: [(Double, Double, Double, Bool)]          // at, length, gain, rising
    var flybys: [(Double, Double, Double, Double, Double, Double)]   // t0, t1, gain, pan from, pan to, lift
    var thumps: [(Double, Double)]; var clicks: [Double]
    var voice: [(Double, Int)], meet: Int                // when each line-NN.wav starts, and the Meet card's own line
    var ticks: [(Double, Double, Double, Double)] = []   // at, gain, pitch (Hz), pan: a soft haptic tick
    var beat = 0.7, transpose = 0.0, card = 0.0, meetVoice = 0.6   // the card's length, and when `meet` is spoken on it
    // the wall of features (stage.swift, "the wall") between the last shot and the end card: everything at or after `wallAt`
    // moves by `wallLen`; its pull back starts `pull` s in and takes 3 s; its line is `wallVoice`
    var wallAt = 0.0, wallLen = 0.0, pull = 0.0, wallVoice = "", unitTicks = false
    var bare = false                                     // no card and no wall: the times below are the film's own
    var lines: [(Double, String)] = []                   // more lines by file, from the narration folder or a path under film/
}
let Dmaj9: [Double] = [57, 61, 64, 66], Bm9: [Double] = [57, 62, 66, 73], Gmaj9: [Double] = [59, 62, 66, 69]
let A69: [Double] = [61, 64, 66, 71], Bm7: [Double] = [57, 62, 66, 69], Gmaj7: [Double] = [59, 62, 66, 74]
// Timefold's cards turning over, a tick for each, rising a little: `t` is when the turn starts
func cardTurns(_ t: Double) -> [(Double, Double, Double, Double)] {
    [25, 30, 35, 40, 45, 50, 55, 61, 67].enumerated().map { i, f in (t + Double(f) / 30, 0.055, 2300 * pow(2, Double(i) / 24), 0.3 + 0.4 * Double(i) / 8) }
}
// The drum of months (film/recorder/omfs/months/plan.py): a tick as each comes to the middle, softer as it slows to today.
func monthTurns(_ t0: Double) -> [(Double, Double, Double, Double)] {
    (0..<11).map { i in
        let want = (Double(i) + 0.5) / 11
        var a = 0.0, b = 1.0
        for _ in 0..<40 { let m = (a + b) / 2; if 6 * m * m - 8 * m * m * m + 3 * m * m * m * m < want { a = m } else { b = m } }
        return (t0 + 0.25 + 5.5 * a, 0.05, 2100 * pow(2, Double(i) / 24), 0.3 + 0.35 * Double(i) / 10)
    }
}
let held: [Double] = [57, 61, 64, 69, 76]
let plans: [String: Plan] = [
    // Every time is on the film's own clock (stage.swift), after the card. Deck Tutor: every system (0 s), high-yield (6.7),
    // taught aloud (15.9), Recall (21.5), ink (25.2); the cover syncs (30.2, pressed 31.8, done 33.2), opens on the ink
    // (35.3 to 36.9); both on the desk (41.3), the Duo folds (42.1 to 43.4); the wall and the end card (46.5).
    "dt": Plan(duration: 51.3,
        chords: [(0, 38, Dmaj9), (6.7, 31, Gmaj9), (10.1, 33, A69), (15.9, 35, Bm9), (21.5, 31, Gmaj9), (25.2, 33, A69),
                 (30.2, 35, Bm7), (35.1, 31, Gmaj7), (38.5, 33, A69), (41.3, 38, Dmaj9), (46.5, 38, held)],
        pulseOn: 2.4, pulseOff: 46.1, hatsOn: 15.9, arpOn: 0.4,
        chimes: [(6.65, [76, 81]), (11.4, [78, 85]), (15.85, [76, 81]), (33.2, [81, 86]), (36.85, [78, 85]), (47.25, [81, 88, 93])],
        airs: [(35.3, 1.3, 0.1, true), (35.3, 1.0, 0.05, false), (42.1, 1.2, 0.07, true), (46.5, 1.2, 0.13, true), (47.15, 1.6, 0.09, false)],
        flybys: [(35.1, 38.4, 0.2, 0.4, 0.6, 0.8), (41.3, 46.2, 0.22, 0.65, 0.35, 0.9)],
        thumps: [(2.4, 0.12), (15.9, 0.12), (36.9, 0.13), (43.4, 0.11), (46.5, 0.16)], clicks: [36.9, 43.4],
        voice: [(0.6, 13), (7.2, 14), (16.2, 2), (21.7, 3), (25.8, 4), (30.5, 6), (35.5, 7), (43.1, 9), (47.2, 10)], meet: 11,
        ticks: [(31.8, 0.05, 2600, 0.5)],
        beat: 0.62, transpose: 2, card: 3.2, meetVoice: 0.25,
        wallAt: 46.5, wallLen: 7.6, pull: 0.7, wallVoice: "line-12.wav"),
    // OMFS: the library and a search (0 s), taught aloud (6.4), asked (12.2, the source opened 19.9); a lecture recorded
    // (22.3), its slides (31.7), the same lecture on the phone (36.7, opened 38.3); Timefold (43.9 to 65.1): the months turn
    // on its cover (to 49.7), it lies back flat (to 52.7), opens (53 to 54.6), its cards turn over (from 58), a month turns
    // (61.9); both (65.1), the lid (68.3 to 70.1); the wall and the end card (70.5).
    "omfs": Plan(duration: 75.3,
        chords: [(0, 38, Dmaj9), (6.4, 35, Bm9), (12.2, 31, Gmaj9), (19.9, 33, A69), (22.3, 35, Bm7), (31.7, 31, Gmaj7),
                 (36.7, 33, A69), (40.5, 38, Dmaj9), (43.9, 35, Bm9), (47, 38, Dmaj9), (49.9, 31, Gmaj7), (52.9, 33, A69), (57.7, 35, Bm9), (61.9, 38, Dmaj9),
                 (65.1, 31, Gmaj9), (70.5, 38, held)],
        pulseOn: 2.5, pulseOff: 70.1, hatsOn: 12.2, arpOn: 0.4,
        chimes: [(6.35, [76, 81]), (19.85, [78, 85]), (31.65, [76, 81]), (38.7, [78, 85]), (54.55, [81, 85, 88]),
                 (62.9, [78, 85]), (71.25, [81, 88, 93])],
        airs: [(52.8, 2.2, 0.07, true), (54.5, 1.4, 0.1, true), (54.5, 1.2, 0.05, false), (62.1, 0.7, 0.07, true),
               (62.1, 0.9, 0.05, false), (70.1, 1.6, 0.1, true), (70.5, 1.2, 0.13, true), (71.15, 1.6, 0.09, false)],
        flybys: [(43.9, 49.9, 0.13, 0.7, 0.5, 0.9), (49.9, 52.9, 0.16, 0.6, 0.45, 0.6), (54, 57.6, 0.2, 0.5, 0.5, 0.6), (57.7, 61.8, 0.2, 0.35, 0.65, 0.8),
                 (65.1, 70, 0.2, 0.4, 0.6, 0.8)],
        thumps: [(2.5, 0.12), (12.2, 0.1), (22.3, 0.1), (52.7, 0.09), (54.6, 0.11), (70.1, 0.14), (70.5, 0.16)],
        clicks: [54.6, 70.1],
        voice: [(44.4, 17), (0.8, 1), (6.8, 2), (12.8, 16), (22.7, 3), (28.0, 4), (32.3, 5), (37.0, 6), (39.6, 8), (52.8, 11), (57.9, 12),
                (62.2, 13), (66, 9), (71.2, 10)], meet: 14,
        ticks: [(38.3, 0.05, 2600, 0.5)] + cardTurns(58.0) + monthTurns(43.9),   // each card turning over
        beat: 0.8, transpose: -5, card: 3.2, meetVoice: 0.2,
        wallAt: 70.5, wallLen: 9.4, pull: 3.0, wallVoice: "line-15.wav", unitTicks: true),
    // Residency: the door, Touch ID (touched 1.72, matched 3.3), the incision (the blade 4.5 to 6.7, open by 8.9); the Map
    // and the phone opening (10.3 to 11.9); a program (16.1), compare (20.5), dates (23.5), externships (27.7), the rank list
    // (30.5); Claude's to-do (34.7, lands 37.8); asked on the Mac (41.7); both (48.9), the lid (51.9 to 53.7); the end (54.1).
    "res": Plan(duration: 58.9,
        chords: [(0, 35, Bm9), (4.5, 31, Gmaj9), (8.9, 38, Dmaj9), (12.2, 33, A69), (16.1, 35, Bm7), (20.5, 31, Gmaj7),
                 (23.5, 33, A69), (30.5, 38, Dmaj9), (34.7, 31, Gmaj9), (41.7, 35, Bm9), (48.9, 31, Gmaj7), (54.1, 38, held)],
        pulseOn: 8.9, pulseOff: 53.7, hatsOn: 16.1, arpOn: 8.9,
        chimes: [(3.3, [78, 85]), (8.85, [76, 81]), (11.85, [81, 85, 88]), (37.8, [81, 86]), (45.0, [78, 85]), (54.85, [81, 88, 93])],
        airs: [(4.5, 0.8, 0.09, true), (8.6, 2.0, 0.12, true), (8.7, 1.4, 0.06, false), (10.3, 1.3, 0.08, true),
               (53.7, 1.6, 0.1, true), (54.1, 1.2, 0.13, true), (54.75, 1.6, 0.09, false)],
        flybys: [(3.6, 8.9, 0.26, 0.3, 0.7, 1.0), (10.2, 12.4, 0.18, 0.4, 0.6, 0.8), (48.9, 53.6, 0.2, 0.4, 0.6, 0.8)],
        thumps: [(4.5, 0.1), (6.7, 0.16), (11.9, 0.12), (53.7, 0.14), (54.1, 0.16)], clicks: [11.9, 53.7],
        voice: [(0.3, 12), (9.0, 1), (11.5, 2), (17.2, 3), (24.2, 4), (31.0, 5), (35.1, 7), (43.9, 15), (50.0, 9), (54.8, 13)], meet: 11,
        ticks: [(1.72, 0.05, 2600, 0.5), (3.3, 0.05, 3000, 0.5), (12.4, 0.05, 2600, 0.45)],
        beat: 0.7, transpose: 0, card: 3.2, meetVoice: 0.2,
        wallAt: 54.1, wallLen: 7.6, pull: 0.7, wallVoice: "line-14.wav"),
    // "Ask archeus" (cut.swift): the orb tapped (3.1 s), the question sent (7.3), the source (13.9), a note (16.0); Beyond sent
    // (24.0); the vignette (33.6), answered (36.6), graded (39.5); the end card (40.2).
    "ask": Plan(duration: 44.8,
        chords: [(0, 38, Dmaj9), (4.9, 31, Gmaj9), (8.2, 35, Bm9), (13.1, 33, A69), (18.9, 31, Gmaj7), (24.0, 35, Bm7),
                 (31.1, 31, Gmaj9), (36.6, 33, A69), (40.2, 38, held)],
        pulseOn: 4.9, pulseOff: 39.8, hatsOn: 13.1, arpOn: 0.3,
        chimes: [(0.5, [76, 81]), (3.15, [81, 86]), (8.2, [76, 81]), (13.95, [78, 85]), (19.05, [76, 81]), (31.25, [78, 85]),
                 (36.85, [81, 86]), (40.95, [81, 88, 93])],
        airs: [(4.9, 1.5, 0.11, true), (21.1, 1.0, 0.07, true), (40.2, 1.2, 0.13, true), (40.85, 1.6, 0.09, false)],
        flybys: [], thumps: [(4.9, 0.13), (21.1, 0.1), (33.0, 0.1), (40.2, 0.16)], clicks: [],
        voice: [(2.5, 1), (7.4, 2), (13.4, 3), (16.4, 4), (21.6, 6), (33.4, 7), (40.95, 10)], meet: 0,
        ticks: [(3.1, 0.05, 2600, 0.6), (7.3, 0.05, 2600, 0.6), (13.9, 0.05, 2600, 0.6), (24.0, 0.05, 2600, 0.6), (35.4, 0.05, 2600, 0.6), (36.8, 0.05, 2600, 0.6)],
        beat: 0.6, bare: true, lines: [(27.8, "line-06b.wav")]),
    // "Deck Tutor, start to finish" (tour.swift): every system (2.4 s), Teach in the app's own voice (10.0), the figure and the
    // pen (16.2), Recall (21.6), notes (25.8), asked (32.0); the end card (38.6).
    "tour": Plan(duration: 43.2,
        chords: [(0, 38, Dmaj9), (2.4, 31, Gmaj9), (9.1, 35, Bm9), (16.2, 33, A69), (21.6, 31, Gmaj7), (25.8, 35, Bm7),
                 (30.0, 31, Gmaj9), (35.0, 33, A69), (38.6, 38, held)],
        pulseOn: 2.4, pulseOff: 38.2, hatsOn: 16.2, arpOn: 0.3,
        chimes: [(0.4, [76, 81]), (7.5, [78, 85]), (16.15, [76, 81]), (21.55, [78, 85]), (30.15, [81, 86]), (39.35, [81, 88, 93])],
        airs: [(2.4, 1.4, 0.11, true), (32.0, 1.0, 0.07, true), (38.6, 1.2, 0.13, true), (39.25, 1.6, 0.09, false)],
        flybys: [], thumps: [(2.4, 0.13), (16.2, 0.12), (32.0, 0.1), (38.6, 0.16)], clicks: [],
        voice: [(2.9, 5), (7.9, 2), (16.6, 3), (21.9, 4), (26.2, 6), (34.9, 7), (39.2, 8)], meet: 0,
        ticks: [(7.5, 0.05, 2600, 0.4), (10.0, 0.05, 2600, 0.5), (32.8, 0.05, 2600, 0.6)],
        beat: 0.6, transpose: 0, bare: true, lines: [(10.0, "teach-0.wav"), (13.13, "teach-1.wav")]),
    // "From boards to the OR" (journey.swift): the three stages (0 to 5.4 s), one suite (5.4); Deck Tutor (card 8.4, shots from
    // 12.0), Residency (31.2, 34.8), OMFS (58.2, 62.4), its Timefold (91.6 to 109.6, as in OMFS's own film); the line (109.6) and the end card (113.0).
    "suite": Plan(duration: 117.8,
        chords: [(0, 38, Dmaj9), (5.4, 31, Gmaj9), (8.4, 35, Bm9), (12.0, 38, Dmaj9), (16.9, 31, Gmaj9), (22.5, 33, A69), (26.2, 35, Bm7),
                 (31.2, 31, Gmaj7), (34.8, 38, Dmaj9), (42.0, 33, A69), (47.0, 35, Bm9), (51.2, 31, Gmaj9), (58.2, 33, A69),
                 (62.4, 38, Dmaj9), (68.8, 35, Bm7), (78.9, 31, Gmaj7), (86.6, 33, A69), (91.6, 35, Bm9), (94.7, 38, Dmaj9), (97.6, 31, Gmaj7), (100.6, 33, A69), (105.4, 35, Bm9),
                 (109.6, 31, Gmaj9), (113, 38, held)],
        pulseOn: 12.0, pulseOff: 112.4, hatsOn: 34.8, arpOn: 0.3,
        chimes: [(0.5, [76]), (1.4, [81]), (2.3, [85, 88]), (8.6, [81, 86]), (31.4, [81, 86]), (37.5, [78, 85]), (54.3, [81, 86]),
                 (58.4, [81, 86]), (76.5, [78, 85]), (102.25, [81, 85, 88]), (109.75, [81, 85, 88]), (113.75, [81, 88, 93])],
        airs: [(8.4, 1.0, 0.07, true), (12.0, 1.5, 0.11, true), (34.8, 1.4, 0.1, true), (62.4, 1.4, 0.1, true),
               (100.5, 2.2, 0.07, true), (102.2, 1.4, 0.1, true), (102.2, 1.2, 0.05, false),
               (113, 1.2, 0.13, true), (113.65, 1.6, 0.09, false)],
        flybys: [(91.6, 97.6, 0.13, 0.7, 0.5, 0.9), (36.0, 38.4, 0.18, 0.4, 0.6, 0.8), (97.6, 100.6, 0.16, 0.6, 0.45, 0.6), (101.7, 105.3, 0.2, 0.5, 0.5, 0.6), (105.4, 109.5, 0.2, 0.35, 0.65, 0.8)],
        thumps: [(12.0, 0.14), (34.8, 0.13), (37.8, 0.11), (62.4, 0.13), (100.4, 0.09), (102.3, 0.11), (113, 0.16)], clicks: [37.8, 102.3],
        voice: [(1.1, 1), (5.6, 2), (8.8, 4), (17.4, 6), (22.6, 7), (26.9, 8), (31.5, 9), (35.2, 10), (42.4, 11), (55.2, 12),
                (58.7, 13), (62.8, 14), (79.4, 16), (82.8, 17), (87.0, 18), (109.7, 19), (113.8, 20)], meet: 0, ticks: cardTurns(105.7) + monthTurns(91.6),
        beat: 0.7, bare: true,
        lines: [(12.4, "../narration-dt/line-13.wav"), (51.4, "../narration-duo/line-07.wav"), (69.5, "../narration-omfs/line-16.wav"),
                (92.1, "../narration-omfs/line-17.wav"), (100.5, "../narration-omfs/line-11.wav"), (105.6, "../narration-omfs/line-12.wav")]),
]
let film = CommandLine.arguments[1]
guard let base = plans[film] else { print("film is dt, omfs, res, ask, tour or suite"); exit(1) }
// The film's own clock starts after the card: everything moves by its length, the film's own key and the card's sounds
// come in, and the end card's chord and bells stay as they are.
let plan: Plan = {
    var p = base
    if base.bare { return p }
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
    p.voice = [(base.meetVoice, base.meet)] + base.voice.map { (at($0.0), $0.1) }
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
let VOICE: [(Double, String)] = plan.voice.map { ($0.0, String(format: "line-%02d.wav", $0.1)) }
    + (plan.bare ? [] : [(plan.wallAt + plan.card + 0.45, plan.wallVoice)]) + plan.lines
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
