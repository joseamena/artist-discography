import AVFoundation
import Dependencies

/// What `PracticeJam` needs from the audio engine.
@MainActor
protocol JamAudioPlaying: Sendable {
    /// The current host time, on the same timeline arrangements are scheduled on.
    var now: UInt64 { get }
    func start() throws
    func stop()
    func playKey(_ pitch: Int)
    func playArrangement(_ notes: [JamNote], beat: Double, beats: Int) -> UInt64
    func playPhrase(_ notes: [JamNote], duration: Double, at hostTime: UInt64)
}

/// Wraps `AVAudioEngine`: schedules backing tracks, key presses, and
/// generated phrases onto player nodes at precise host times.
@MainActor
final class JamAudio: JamAudioPlaying {
    private let engine = AVAudioEngine()
    private let backing = AVAudioPlayerNode()
    private let reply = AVAudioPlayerNode()
    private let keys = (0..<6).map { _ in AVAudioPlayerNode() }
    private let format = AVAudioFormat(standardFormatWithSampleRate: 44_100, channels: 1)!
    private var keySounds: [Int: AVAudioPCMBuffer] = [:]
    private var nextKey = 0

    var now: UInt64 { mach_absolute_time() }

    init() {
        for node in [backing, reply] + keys {
            engine.attach(node)
            engine.connect(node, to: engine.mainMixerNode, format: format)
        }
    }

    func start() throws {
        guard !engine.isRunning else { return }
        try AVAudioSession.sharedInstance().setCategory(.ambient)
        try engine.start()
    }

    func stop() {
        for node in [backing, reply] + keys { node.stop() }
        engine.stop()
    }

    func playKey(_ pitch: Int) {
        let node = keys[nextKey]
        nextKey = (nextKey + 1) % keys.count
        let sound = keySounds[pitch] ?? makePhrase([JamNote(pitch: pitch, time: 0)], duration: 0.32)
        keySounds[pitch] = sound
        node.stop()
        node.scheduleBuffer(sound)
        node.play()
    }

    func playArrangement(_ notes: [JamNote], beat: Double, beats: Int) -> UInt64 {
        let backingBuffer = makeBacking(beat: beat, beats: beats)
        let phraseBuffer = notes.isEmpty ? nil : makePhrase(notes, duration: Double(beats) * beat)
        let hostTime = mach_absolute_time() + AVAudioTime.hostTime(forSeconds: 0.1)
        let start = AVAudioTime(hostTime: hostTime)
        if let phraseBuffer {
            reply.scheduleBuffer(phraseBuffer)
            reply.play(at: start)
        }
        backing.scheduleBuffer(backingBuffer)
        backing.play(at: start)
        return hostTime
    }

    private func makeBacking(beat: Double, beats: Int) -> AVAudioPCMBuffer {
        let buffer = makeBuffer(duration: beat * Double(beats))
        for index in 0..<beats {
            let time = Double(index) * beat
            let downbeat = index.isMultiple(of: 4)
            mixTone(
                into: buffer, frequency: downbeat ? 330 : 220,
                time: time, length: 0.055, volume: downbeat ? 0.14 : 0.08
            )
            if index >= 4, index.isMultiple(of: 2) {
                mixTone(into: buffer, frequency: downbeat ? 65.4 : 98, time: time, length: 0.25, volume: 0.13)
            }
        }
        return buffer
    }

    func playPhrase(_ notes: [JamNote], duration: Double, at hostTime: UInt64) {
        let buffer = makePhrase(notes, duration: duration)
        reply.stop()
        reply.scheduleBuffer(buffer)
        reply.play(at: AVAudioTime(hostTime: hostTime))
    }

    private func makePhrase(_ notes: [JamNote], duration: Double) -> AVAudioPCMBuffer {
        let buffer = makeBuffer(duration: duration)
        for note in notes {
            let frequency = 440 * pow(2, Double(note.pitch - 69) / 12)
            mixTone(into: buffer, frequency: frequency, time: note.time, length: 0.31, volume: 0.18)
        }
        return buffer
    }

    private func makeBuffer(duration: Double) -> AVAudioPCMBuffer {
        let count = AVAudioFrameCount((duration * format.sampleRate).rounded(.up))
        let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: count)!
        buffer.frameLength = count
        buffer.floatChannelData![0].initialize(repeating: 0, count: Int(count))
        return buffer
    }

    private func mixTone(
        into buffer: AVAudioPCMBuffer, frequency: Double, time: Double, length: Double, volume: Double
    ) {
        let samples = buffer.floatChannelData![0]
        let rate = format.sampleRate
        let start = Int(time * rate)
        let count = min(Int(length * rate), Int(buffer.frameLength) - start)
        guard count > 0 else { return }
        for index in 0..<count {
            let elapsed = Double(index) / rate
            let envelope = min(elapsed / 0.006, 1) * pow(max(0, 1 - elapsed / length), 2)
            let phase = 2 * Double.pi * frequency * elapsed
            let sample = samples[start + index] + Float(volume * envelope * (sin(phase) + 0.22 * sin(2 * phase)))
            samples[start + index] = min(0.95, max(-0.95, sample))
        }
    }
}

// MARK: - Dependency -

private enum JamAudioKey: DependencyKey {
    static var liveValue: any JamAudioPlaying { MainActor.assumeIsolated { JamAudio() } }
}

extension DependencyValues {
    var jamAudio: any JamAudioPlaying {
        get { self[JamAudioKey.self] }
        set { self[JamAudioKey.self] = newValue }
    }
}
