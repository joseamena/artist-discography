import AVFoundation
import Dependencies
import Observation

@MainActor
@Observable
final class PracticeJam {
    enum Phase {
        case ready, countIn, play, reply, demo, playback
    }

    static let pitches = [60, 62, 64, 67, 69]

    private static let beat = 60.0 / 104
    private static let beatCount = 52

    private(set) var phase = Phase.ready
    private(set) var round = 0
    private(set) var errorMessage: String?
    var canPlay: Bool { phase == .ready || phase == .play }
    var hasRecording: Bool { recording != nil }

    @ObservationIgnored @Dependency(\.jamAudio) private var audio
    @ObservationIgnored @Dependency(\.continuousClock) private var clock
    @ObservationIgnored private(set) var transport: Task<Void, Never>?
    @ObservationIgnored private var startTime: UInt64 = 0
    @ObservationIgnored private var phrase: [JamNote] = []
    private var recording: [JamNote]?

    func play(_ pitch: Int) {
        guard canPlay, startAudio() else { return }
        audio.playKey(pitch)
        if phase == .play {
            let now = audio.now
            let elapsed = now > startTime ? AVAudioTime.seconds(forHostTime: now - startTime) : 0
            phrase.append(JamNote(pitch: pitch, time: elapsed))
        }
    }

    func start() {
        guard phase == .ready, startAudio() else { return }
        let start = audio.playArrangement([], beat: Self.beat, beats: Self.beatCount)
        startTime = start
        phase = .countIn
        round = 0
        transport = Task { [weak self, clock, audio] in
            var notes: [JamNote] = []
            do {
                for round in 0..<3 {
                    let playerBeat = 4 + round * 16
                    try await Self.wait(until: Self.time(playerBeat, from: start), now: audio.now, clock: clock)
                    self?.round = round + 1
                    self?.phrase = []
                    self?.phase = .play

                    let replyBeat = playerBeat + 8
                    try await Self.wait(until: Self.time(replyBeat, from: start), now: audio.now, clock: clock)
                    guard let self else { return }
                    phase = .reply
                    let playerEnd = Double(replyBeat) * Self.beat
                    let playerNotes = phrase.filter { $0.time < playerEnd }
                    let reply = PracticeReply.make(to: playerNotes, beat: Self.beat)
                    let replyOffset = Double(replyBeat + 1) * Self.beat
                    audio.playPhrase(
                        reply, duration: 7 * Self.beat,
                        at: Self.time(replyBeat + 1, from: start)
                    )
                    notes += playerNotes + reply.map { JamNote(pitch: $0.pitch, time: $0.time + replyOffset) }
                }
                try await Self.wait(until: Self.time(Self.beatCount, from: start), now: audio.now, clock: clock)
                self?.recording = notes
                self?.stop()
            } catch is CancellationError {
                return
            } catch {
                self?.stop()
            }
        }
    }

    func demo() {
        let call = PracticeReply.pattern(beat: Self.beat)
        let reply = PracticeReply.make(to: call, beat: Self.beat)
        let notes = call + reply.map { JamNote(pitch: $0.pitch, time: $0.time + 5 * Self.beat) }
        playArrangement(notes, beats: 12, phase: .demo)
    }

    func replay() {
        guard let recording else { return }
        playArrangement(recording, beats: Self.beatCount, phase: .playback)
    }

    func stop() {
        transport?.cancel()
        transport = nil
        audio.stop()
        phrase = []
        phase = .ready
    }

    private func playArrangement(_ notes: [JamNote], beats: Int, phase: Phase) {
        guard self.phase == .ready, startAudio() else { return }
        self.phase = phase
        let start = audio.playArrangement(notes, beat: Self.beat, beats: beats)
        transport = Task { [weak self, clock, audio] in
            do {
                try await Self.wait(until: Self.time(beats, from: start), now: audio.now, clock: clock)
                self?.stop()
            } catch {
                return
            }
        }
    }

    private func startAudio() -> Bool {
        do {
            try audio.start()
            errorMessage = nil
            return true
        } catch {
            errorMessage = "Sound couldn't start. Check your audio output and try again."
            return false
        }
    }

    private static func time(_ beatNumber: Int, from start: UInt64) -> UInt64 {
        start + AVAudioTime.hostTime(forSeconds: Double(beatNumber) * beat)
    }

    private static func wait(until hostTime: UInt64, now: UInt64, clock: any Clock<Duration>) async throws {
        if hostTime > now {
            try await clock.sleep(for: .seconds(AVAudioTime.seconds(forHostTime: hostTime - now)))
        }
        try Task.checkCancellation()
    }
}
