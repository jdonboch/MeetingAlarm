import AppKit
import EventKit
import Foundation

struct Meeting: Identifiable, Equatable {
    let id: String           // eventIdentifier + start, unique per occurrence
    let title: String
    let start: Date
    let end: Date
    let calendarTitle: String
    let calendarColor: NSColor
    let location: String?
    let link: MeetingLink.Link?

    static func == (a: Meeting, b: Meeting) -> Bool {
        a.id == b.id && a.title == b.title && a.start == b.start && a.link?.url == b.link?.url
    }

    init(_ e: EKEvent) {
        id = "\(e.calendarItemIdentifier)|\(e.startDate.timeIntervalSince1970)"
        title = e.title?.isEmpty == false ? e.title! : "(No title)"
        start = e.startDate
        end = e.endDate
        calendarTitle = e.calendar?.title ?? ""
        calendarColor = e.calendar?.color ?? .systemBlue
        location = e.location
        link = MeetingLink.find(in: e)
    }

    /// Test meeting used by the "Test alert" button.
    init(testStartingIn seconds: TimeInterval) {
        id = "test|\(Date().timeIntervalSince1970)"
        title = "Test meeting"
        start = Date().addingTimeInterval(seconds)
        end = start.addingTimeInterval(1800)
        calendarTitle = "MeetingAlarm"
        calendarColor = .systemPurple
        location = nil
        link = MeetingLink.find(in: "https://meet.google.com/abc-defg-hij")
    }
}

@MainActor
final class CalendarMonitor: ObservableObject {
    enum Access { case unknown, granted, denied }

    @Published private(set) var access: Access = .unknown
    @Published private(set) var upcoming: [Meeting] = []
    @Published private(set) var calendars: [EKCalendar] = []

    let store = EKEventStore()
    let presenter = AlertPresenter()

    private var alerted: Set<String> = []        // meetings we've already alerted for
    private var timer: Timer?
    private var observers: [NSObjectProtocol] = []

    /// Don't pop an alert for a meeting that started more than this long ago
    /// (e.g. after the Mac wakes from sleep).
    private let staleAfterStart: TimeInterval = 5 * 60

    func start() {
        Task {
            let granted: Bool
            do { granted = try await store.requestFullAccessToEvents() } catch { granted = false }
            access = granted ? .granted : .denied
            guard granted else { return }
            refresh()
        }

        let nc = NotificationCenter.default
        observers.append(nc.addObserver(forName: .EKEventStoreChanged, object: store, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.refresh() }
        })
        let wnc = NSWorkspace.shared.notificationCenter
        observers.append(wnc.addObserver(forName: NSWorkspace.didWakeNotification, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.refresh(); self?.tick() }
        })

        timer = Timer.scheduledTimer(withTimeInterval: 5, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.tick() }
        }
        // Re-fetch periodically so we pick up the next day's events, etc.
        Timer.scheduledTimer(withTimeInterval: 300, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.refresh() }
        }
    }

    func refresh() {
        guard access == .granted else { return }
        calendars = store.calendars(for: .event).sorted { $0.title < $1.title }
        let disabled = Prefs.disabled
        let active = calendars.filter { !disabled.contains($0.calendarIdentifier) }
        guard !active.isEmpty else { upcoming = []; return }

        let now = Date()
        let predicate = store.predicateForEvents(
            withStart: now.addingTimeInterval(-staleAfterStart),
            end: now.addingTimeInterval(36 * 3600),
            calendars: active)
        upcoming = store.events(matching: predicate)
            .filter { e in
                guard !e.isAllDay, e.status != .canceled else { return false }
                // Skip meetings I've declined.
                if let me = e.attendees?.first(where: { $0.isCurrentUser }),
                   me.participantStatus == .declined { return false }
                return true
            }
            .sorted { $0.startDate < $1.startDate }
            .map(Meeting.init)
        tick()
    }

    private func tick() {
        let now = Date()
        let lead = Prefs.lead
        let onlyWithLink = UserDefaults.standard.bool(forKey: Prefs.onlyWithLink)

        for m in upcoming {
            guard !presenter.isActive(m.id) else { continue }
            guard !alerted.contains(m.id) else { continue }
            if onlyWithLink && m.link == nil { continue }
            if now >= m.start.addingTimeInterval(-lead) && now < m.start.addingTimeInterval(staleAfterStart) {
                alerted.insert(m.id)
                presenter.present(m)
            }
        }

        // Forget state for meetings that are long over.
        let live = Set(upcoming.map(\.id))
        alerted.formIntersection(live)
    }

    func testAlert() {
        presenter.present(Meeting(testStartingIn: Prefs.lead))
    }
}
