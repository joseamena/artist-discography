//
//  ReleaseDetailsViewModelTests.swift
//  dt-discographyTests
//
//  Created by Jose A. Mena on 3/30/24.
//

import Dependencies
@testable import dt_discography
import XCTest

final class ReleaseDetailsViewModelTests: XCTestCase {
    @MainActor private func makeViewModel(mockNetworkClient: MockNetworkClient) -> ReleaseDetailsViewModel {
        withDependencies {
            $0.networkClient = mockNetworkClient
            $0.persistenceController = MockPersistenceController()
        } operation: {
            ReleaseDetailsViewModel()
        }
    }

    @MainActor func testFetchReleasesError() async throws {
        let releaseDetailsViewModel = makeViewModel(mockNetworkClient: MockNetworkClient())
        _ = await releaseDetailsViewModel.fetchReleaseDetails(release: .mock)
        XCTAssert(releaseDetailsViewModel.loadStatus == .error(AppError.unknown))
    }

    @MainActor func testFetchReleasesSuccess() async throws {
        let mockNetworkClient = MockNetworkClient()
        let releaseDetailsViewModel = makeViewModel(mockNetworkClient: mockNetworkClient)
        mockNetworkClient.mockValue = ReleaseResponse(
            id: 0,
            title: "amazing",
            year: 0,
            tracklist: [],
            images: [],
            formats: nil,
            genres: [],
            styles: [],
            community: nil
        )
        _ = await releaseDetailsViewModel.fetchReleaseDetails(release: .mock)
        XCTAssert(releaseDetailsViewModel.loadStatus == .none)
    }
}
