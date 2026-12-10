import AppKit
import EventKit
import os

/// Finds a video-call link in an event's URL, location, or notes.
enum MeetingLink {
    private static let hosts = [
        "zoom.us", "meet.google.com", "teams.microsoft.com", "teams.live.com",
        "webex.com", "whereby.com", "facetime.apple.com", "chime.aws", "gotomeeting.com",
    ]
    private static let detector = try? NSDataDetector(types: NSTextCheckingResult.CheckingType.link.rawValue)

    static func find(in event: EKEvent) -> URL? {
        let sources = [event.url?.absoluteString, event.location, event.notes].compactMap { $0 }
        for text in sources {
            let matches = detector?.matches(in: text, range: NSRange(text.startIndex..., in: text)) ?? []
            for match in matches {
                guard let url = match.url, let host = url.host?.lowercased() else { continue }
                if hosts.contains(where: { host == $0 || host.hasSuffix("." + $0) }) {
                    return url
                }
            }
        }
        return nil
    }

    private static let log = Logger(subsystem: "com.cconway.ForeCal", category: "join")

    /// Opens the link, logging the click and how macOS answered, so a Join that does nothing leaves a trace.
    /// Only the host is logged: meeting links often carry the meeting's password.
    static func open(_ url: URL) {
        let host = url.host ?? url.scheme ?? "unknown"
        log.notice("Join clicked: \(host, privacy: .public)")
        NSWorkspace.shared.open(url, configuration: NSWorkspace.OpenConfiguration()) { app, error in
            if let error {
                // The domain and code, not the description, which can quote the full URL.
                let error = error as NSError
                log.error("Join failed to open \(host, privacy: .public): \(error.domain, privacy: .public) \(error.code)")
            } else {
                log.notice("Join opened \(host, privacy: .public) in \(app?.bundleIdentifier ?? "unknown", privacy: .public)")
            }
        }
    }
}
