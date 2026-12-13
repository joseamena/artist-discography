//
//  ArtistViewModelTests.swift
//  dt-discographyTests
//
//  Created by Jose A. Mena on 3/30/24.
//

@testable import dt_discography
import XCTest

final class ArtistViewModelTests: XCTestCase {
    @MainActor private func makeViewModel(mockNetworkClient: MockNetworkClient) -> ArtistViewModel {
        ArtistViewModel(
            client: mockNetworkClient,
            persistenceController: MockPersistenceController()
        )
    }

    @MainActor func testFetchArtistError() async throws {
        let artistViewModel = makeViewModel(mockNetworkClient: MockNetworkClient())
        _ = await artistViewModel.fetchArtist()
        XCTAssert(artistViewModel.loadStatus == .error(AppError.unknown))
    }

    @MainActor func testFetchArtistSuccess() async throws {
        let mockNetworkClient = MockNetworkClient()
        let artistViewModel = makeViewModel(mockNetworkClient: mockNetworkClient)
        mockNetworkClient.mockValue = ArtistResponse(
            name: "Jose",
            id: 0,
            resourceUrl: "https://",
            uri: "https://",
            releasesUrl: "https://",
            images: [],
            profile: "profile",
            urls: nil,
            members: nil
        )
        _ = await artistViewModel.fetchArtist()
        XCTAssert(artistViewModel.loadStatus == .none)
    }
}
