//
//  Configuration.swift
//  dt-discography
//
//  Created by Jose A. Mena on 4/1/24.
//

import Foundation

class DTConfiguration {
    static let artistId = 335_835

    /// Read from Info.plist, which is filled in from Secrets.xcconfig at build time.
    static let discogsParameters = [
        "key": infoValue("DiscogsAPIKey"),
        "secret": infoValue("DiscogsAPISecret"),
    ]

    private static func infoValue(_ key: String) -> String {
        Bundle.main.object(forInfoDictionaryKey: key) as? String ?? ""
    }
}
