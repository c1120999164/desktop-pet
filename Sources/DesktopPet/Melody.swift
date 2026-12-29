import Foundation

struct NoteEvent: Equatable {
    let midi: Int
    let start: TimeInterval
    let duration: TimeInterval
}

struct Melody: Equatable {
    let name: String
    let bpm: Double
    let notes: [NoteEvent]
    let length: TimeInterval

    static let all: [Melody] = [afternoonPractice, windowWaltz, dingDong]

    static let afternoonPractice = Melody(
        name: "午后练习",
        bpm: 108,
        notes: sequence(
            bpm: 108,
            steps: [
                (60, 1), (64, 1), (67, 1), (64, 1),
                (65, 1), (69, 1), (67, 2),
                (64, 1), (67, 1), (71, 1), (67, 1),
                (69, 1), (67, 1), (64, 2),
                (60, 1), (62, 1), (64, 1), (67, 1),
                (69, 1), (67, 1), (64, 1), (62, 1),
                (60, 2), (64, 1), (67, 1),
                (72, 2), (67, 1), (64, 1),
                (60, 4)
            ]
        ),
        length: 0
    ).normalized()

    static let windowWaltz = Melody(
        name: "窗边圆舞",
        bpm: 132,
        notes: sequence(
            bpm: 132,
            steps: [
                (67, 1), (64, 1), (60, 1),
                (65, 1), (62, 1), (59, 1),
                (64, 1), (67, 1), (72, 1),
                (71, 1), (67, 1), (64, 1),
                (65, 1), (69, 1), (72, 1),
                (71, 1), (69, 1), (67, 1),
                (64, 1), (62, 1), (60, 1),
                (62, 1), (64, 1), (67, 1),
                (72, 2), (67, 1),
                (64, 3)
            ]
        ),
        length: 0
    ).normalized()

    static let dingDong = Melody(
        name: "叮叮咚咚",
        bpm: 120,
        notes: sequence(
            bpm: 120,
            steps: [
                (72, 0.5), (72, 0.5), (67, 1),
                (69, 0.5), (69, 0.5), (64, 1),
                (65, 0.5), (67, 0.5), (69, 0.5), (71, 0.5),
                (72, 2),
                (71, 0.5), (69, 0.5), (67, 0.5), (65, 0.5),
                (64, 1), (67, 1),
                (60, 0.5), (64, 0.5), (67, 0.5), (72, 0.5),
                (76, 2),
                (72, 1), (67, 1),
                (64, 1), (60, 1),
                (60, 2)
            ]
        ),
        length: 0
    ).normalized()

    func normalized() -> Melody {
        let end = notes.map { $0.start + $0.duration }.max() ?? 0
        return Melody(name: name, bpm: bpm, notes: notes, length: end + 0.45)
    }

    private static func sequence(bpm: Double, steps: [(Int, Double)]) -> [NoteEvent] {
        let beat = 60.0 / bpm
        var t: TimeInterval = 0.15
        var notes: [NoteEvent] = []
        for (midi, beats) in steps {
            let duration = beats * beat * 0.86
            notes.append(NoteEvent(midi: midi, start: t, duration: duration))
            t += beats * beat
        }
        return notes
    }
}

enum PianoKeys {
    static let minMidi = 60
    static let maxMidi = 76

    static func isBlack(_ midi: Int) -> Bool {
        switch midi % 12 {
        case 1, 3, 6, 8, 10: return true
        default: return false
        }
    }

    static func clamped(_ midi: Int) -> Int {
        min(max(midi, minMidi), maxMidi)
    }

    static func frequency(_ midi: Int) -> Double {
        440.0 * pow(2.0, Double(midi - 69) / 12.0)
    }

    /// White-key index for C4...E5, used to place hands and draw keys.
    static func whiteIndex(for midi: Int) -> Int {
        let clampedMidi = clamped(midi)
        var index = 0
        for note in minMidi..<clampedMidi {
            if !isBlack(note) { index += 1 }
        }
        if isBlack(clampedMidi) {
            return max(0, index - 1)
        }
        return index
    }

    static let whiteCount: Int = {
        var count = 0
        for midi in minMidi...maxMidi where !isBlack(midi) {
            count += 1
        }
        return count
    }()
}
