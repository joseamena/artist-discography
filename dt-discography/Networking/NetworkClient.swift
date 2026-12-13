//
//  NetworkClient.swift
//  dt-discography
//
//  Created by Jose A. Mena on 3/27/24.
//

import Foundation
import Network
import os

// MARK: - Protocol -

@MainActor
protocol NetworkClient {
    var connectivity: Bool { get }
    func buildRequest<T: Decodable>(target: NetworkTarget, type _: T.Type, ignoreCache: Bool) async throws -> T
}

final class DTDiscographyClient: NetworkClient {
    static let shared = DTDiscographyClient()

    private let session: URLSession = .shared
    private let cache = Cache<String, Data>()
    private let monitor = NWPathMonitor()
    private let connectionState = OSAllocatedUnfairLock(initialState: false)

    private init() {
        monitor.pathUpdateHandler = { [connectionState] path in
            connectionState.withLock { $0 = path.status == .satisfied }
        }
        monitor.start(queue: DispatchQueue(label: "NetworkMonitor"))
    }

    var connectivity: Bool {
        connectionState.withLock { $0 }
    }

    func buildRequest<T: Decodable>(target: NetworkTarget, type _: T.Type, ignoreCache: Bool) async throws -> T {
        // Check if there is cached data
        if !ignoreCache, let cachedData = cache.value(forKey: target.cacheKey) {
            return try decode(from: cachedData)
        }

        guard connectivity else {
            throw AppError.notConnectedToInternet
        }
        guard let request = target.urlRequest else {
            throw AppError.requestCreationFailed
        }

        let (data, response) = try await session.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw AppError.unknown
        }
        guard 200 ..< 300 ~= httpResponse.statusCode else {
            throw AppError.httpError(httpResponse.statusCode)
        }
        do {
            let decoded: T = try decode(from: data)
            if target.shouldCache {
                cache.insert(data, forKey: target.cacheKey)
            }
            return decoded
        } catch {
            throw AppError.decodingError(error as? DecodingError)
        }
    }

    private func decode<T: Decodable>(
        type _: T.Type = T.self,
        from data: Data
    ) throws -> T {
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        return try decoder.decode(T.self, from: data)
    }
}
