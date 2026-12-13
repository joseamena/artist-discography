import Dependencies
@testable import dt_discography
import XCTest

final class PracticeJamTests: XCTestCase {
    @MainActor private func makeJam(audio: MockJamAudio) -> PracticeJam {
        withDependencies {
            $0.jamAudio = audio
            $0.continuousClock = ImmediateClock()
        } operation: {
            PracticeJam()
        }
    }

    @MainActor func testDemoPlaysAndReturnsToReady() async {
        let audio = MockJamAudio()
        let jam = makeJam(audio: audio)

        jam.demo()
        XCTAssert(jam.phase == .demo)
        await jam.transport?.value

        XCTAssert(jam.phase == .ready)
        XCTAssert(audio.arrangements.count == 1)
    }

    @MainActor func testFullJamRecordsThreeRounds() async {
        let audio = MockJamAudio()
        let jam = makeJam(audio: audio)

        jam.start()
        await jam.transport?.value

        XCTAssert(jam.phase == .ready)
        XCTAssert(jam.hasRecording)
        XCTAssert(audio.replyCount == 3)
    }

    @MainActor func testAudioFailureShowsError() {
        let audio = MockJamAudio()
        audio.startError = AppError.unknown
        let jam = makeJam(audio: audio)

        jam.play(60)

        XCTAssert(jam.errorMessage != nil)
        XCTAssert(audio.playedKeys.isEmpty)
    }
}
