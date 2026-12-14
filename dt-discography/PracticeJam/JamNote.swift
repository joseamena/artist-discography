import Foundation

/// A single musical note within a phrase, scheduled at `time` seconds
/// relative to the start of the arrangement.
struct JamNote {
    let pitch: Int
    let time: Double
}