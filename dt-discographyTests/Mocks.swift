//
//  Mocks.swift
//  dt-discographyTests
//
//  Created by Jose A. Mena on 3/30/24.
//

@testable import dt_discography
import Foundation

class MockNetworkClient: NetworkClient {
    var connectivity: Bool = true
    var mockValue: Any?

    func buildRequest<T: Decodable>(target _: NetworkTarget, type _: T.Type, ignoreCache _: Bool) async throws -> T {
        guard let response = mockValue as? T else {
            throw AppError.unknown
        }
        return response
    }
}

class MockPersistenceController: PersistenceController {
    func fetchArtist(with id: String) throws -> dt_discography.Artist {
        return Artist(id: 0, name: "name", profile: "a profile")
    }

    func saveArtist(artist _: dt_discography.Artist) {}

    func fetchReleases(for _: String) throws -> [dt_discography.Release] {
        []
    }

    func saveReleases(releases _: [dt_discography.Release], for _: String) {}

    func fetchReleaseDetails(with id: String) throws -> dt_discography.ReleaseDetails {
        return ReleaseDetails(id: 0, imageUrl: nil, imageSize: .zero, title: "", rating: nil, tracks: [])
    }

    func saveReleaseDetails(releaseDetails _: dt_discography.ReleaseDetails) {}
}

extension Release {
    static var mock: Release {
        Release(
            id: 0,
            mainRelease: nil,
            format: nil,
            title: "",
            label: nil,
            resourceUrl: "",
            year: nil,
            thumb: ""
        )
    }
}

final class MockJamAudio: JamAudioPlaying {
    var now: UInt64 = 0
    var startError: Error?
    private(set) var playedKeys: [Int] = []
    private(set) var arrangements: [[JamNote]] = []
    private(set) var replyCount = 0

    func start() throws {
        if let startError { throw startError }
    }

    func stop() {}

    func playKey(_ pitch: Int) {
        playedKeys.append(pitch)
    }

    func playArrangement(_ notes: [JamNote], beat _: Double, beats _: Int) -> UInt64 {
        arrangements.append(notes)
        return 0
    }

    func playPhrase(_: [JamNote], duration _: Double, at _: UInt64) {
        replyCount += 1
    }
}
