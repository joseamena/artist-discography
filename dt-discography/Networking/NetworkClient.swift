//
//  NetworkClient.swift
//  dt-discography
//
//  Created by Jose A. Mena on 3/27/24.
//

import Dependencies
import Foundation
import Network
import os

// MARK: - Protocol -

@MainActor
protocol NetworkClient: Sendable {
    /// Waits for the first network path report, so it is never a premature `false`.
    var connectivity: Bool { get async }
    func buildRequest<T: Decodable>(target: NetworkTarget, type _: T.Type, ignoreCache: Bool) async throws -> T
}

final class DTDiscographyClient: NetworkClient {
    nonisolated static let shared = DTDiscographyClient()

    private let session: URLSession = .shared
    private let cache = Cache<String, Data>()
    private let monitor = NWPathMonitor()
    private let connectionState = OSAllocatedUnfairLock(initialState: ConnectionState())

    private struct ConnectionState {
        /// `nil` until the monitor reports for the first time.
        var isConnected: Bool?
        var waiters: [CheckedContinuation<Bool, Never>] = []
    }

    private nonisolated init() {
        monitor.pathUpdateHandler = { [connectionState] path in
            let isConnected = path.status == .satisfied
            let waiters = connectionState.withLock { state in
                state.isConnected = isConnected
                defer { state.waiters = [] }
                return state.waiters
            }
            waiters.forEach { $0.resume(returning: isConnected) }
        }
        monitor.start(queue: DispatchQueue(label: "NetworkMonitor"))
    }

    var connectivity: Bool {
        get async {
            await withCheckedContinuation { continuation in
                let known = connectionState.withLock { state in
                    if state.isConnected == nil {
                        state.waiters.append(continuation)
                    }
                    return state.isConnected
                }
                if let known {
                    continuation.resume(returning: known)
                }
            }
        }
    }

    func buildRequest<T: Decodable>(target: NetworkTarget, type _: T.Type, ignoreCache: Bool) async throws -> T {
        // Check if there is cached data
        if !ignoreCache, let cachedData = cache.value(forKey: target.cacheKey) {
            return try decode(from: cachedData)
        }

        guard await connectivity else {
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

// MARK: - Dependency -

private enum NetworkClientKey: DependencyKey {
    static var liveValue: any NetworkClient { DTDiscographyClient.shared }
}

extension DependencyValues {
    var networkClient: any NetworkClient {
        get { self[NetworkClientKey.self] }
        set { self[NetworkClientKey.self] = newValue }
    }
}
