import Foundation

/// Generates the app's musical responses during a practice jam session.
enum PracticeReply {
    static func pattern(beat: Double) -> [JamNote] {
        zip([60, 64, 67, 62], [0.0, 0.75, 1.5, 2.5])
            .map { JamNote(pitch: $0.0, time: $0.1 * beat) }
    }

    static func make(to phrase: [JamNote], beat: Double) -> [JamNote] {
        let tail = phrase.suffix(6)
        guard let first = tail.first else { return pattern(beat: beat) }
        var notes = tail.prefix(5).map {
            JamNote(pitch: $0.pitch + 12, time: min(($0.time - first.time) * 0.7, 4 * beat))
        }
        let last = notes.last?.time ?? 0
        notes.append(JamNote(pitch: 72, time: max(2 * beat, last + beat / 2)))
        return notes
    }
}