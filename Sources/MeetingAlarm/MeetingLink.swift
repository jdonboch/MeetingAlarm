import EventKit
import Foundation

/// Finds a video-call link in a calendar event's invite details
/// (URL field, location, and the notes/description that carry the invite email body).
enum MeetingLink {
    struct Link {
        let url: URL
        let service: String
    }

    private static let patterns: [(String, String)] = [
        ("Google Meet", #"https://meet\.google\.com/[a-z]{3}-[a-z]{4}-[a-z]{3}"#),
        ("Google Meet", #"https://meet\.google\.com/lookup/[A-Za-z0-9_-]+"#),
        ("Zoom", #"https://[A-Za-z0-9.-]*zoom\.us/(?:j|my|w)/[A-Za-z0-9?=&._-]+"#),
        ("Teams", #"https://teams\.microsoft\.com/l/meetup-join/[^\s<>"]+"#),
    ]

    static func find(in event: EKEvent) -> Link? {
        let haystack = [event.url?.absoluteString, event.location, event.notes]
            .compactMap { $0 }
            .joined(separator: "\n")
        return find(in: haystack)
    }

    static func find(in text: String) -> Link? {
        for (service, pattern) in patterns {
            if let range = text.range(of: pattern, options: .regularExpression),
               let url = URL(string: String(text[range])) {
                return Link(url: url, service: service)
            }
        }
        return nil
    }
}
