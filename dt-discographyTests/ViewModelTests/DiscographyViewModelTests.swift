//
//  DiscographyViewModelTests.swift
//  dt-discographyTests
//
//  Created by Jose A. Mena on 3/30/24.
//

import Dependencies
@testable import dt_discography
import XCTest

final class DiscographyViewModelTests: XCTestCase {
    @MainActor private func makeViewModel(mockNetworkClient: MockNetworkClient) -> DiscographyViewModel {
        withDependencies {
            $0.networkClient = mockNetworkClient
            $0.persistenceController = MockPersistenceController()
        } operation: {
            DiscographyViewModel()
        }
    }

    @MainActor func testFetchReleasesError() async throws {
        let discographyViewModel = makeViewModel(mockNetworkClient: MockNetworkClient())
        _ = await discographyViewModel.fetchReleases()
        XCTAssert(discographyViewModel.loadStatus == .error(AppError.unknown))
    }

    @MainActor func testFetchReleasesSuccess() async throws {
        let mockNetworkClient = MockNetworkClient()
        let discographyViewModel = makeViewModel(mockNetworkClient: mockNetworkClient)
        mockNetworkClient.mockValue = ArtistReleasesResponse(
            pagination: ArtistReleasesResponse.Pagination(
                page: 0,
                pages: 0,
                perPage: 3,
                items: 2,
                urls: ArtistReleasesResponse.Urls(last: nil, next: nil)
            ),
            releases: []
        )
        _ = await discographyViewModel.fetchReleases()
        XCTAssert(discographyViewModel.loadStatus == .none)
    }
}
