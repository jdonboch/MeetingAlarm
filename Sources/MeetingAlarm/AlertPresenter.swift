import AppKit
import SwiftUI

/// Borderless windows can't become key by default; we need key status for keyboard shortcuts.
private final class AlertWindow: NSWindow {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { true }
}

/// Shows the full-screen alert (one window per display), rings, and handles
/// join / snooze / dismiss. Alerts that arrive while one is showing are queued.
@MainActor
final class AlertPresenter: ObservableObject {
    @Published private(set) var current: Meeting?

    private var queue: [Meeting] = []
    private var snoozed: [String: Timer] = [:]
    private var windows: [NSWindow] = []
    private let ringer = Ringer()

    /// True if this meeting is on screen, waiting in the queue, or snoozed.
    func isActive(_ id: String) -> Bool {
        current?.id == id || queue.contains { $0.id == id } || snoozed[id] != nil
    }

    func present(_ meeting: Meeting) {
        if current == nil { show(meeting) } else { queue.append(meeting) }
    }

    func join() {
        if let url = current?.link?.url { NSWorkspace.shared.open(url) }
        dismiss()
    }

    func snooze(for interval: TimeInterval) {
        snooze(until: Date().addingTimeInterval(interval))
    }

    func snooze(until date: Date) {
        guard let m = current else { return }
        let id = m.id
        snoozed[id]?.invalidate()
        let t = Timer(fire: date, interval: 0, repeats: false) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self else { return }
                self.snoozed.removeValue(forKey: id)
                if Date() < m.end { self.present(m) }
            }
        }
        RunLoop.main.add(t, forMode: .common)
        snoozed[id] = t
        dismiss()
    }

    func dismiss() {
        guard current != nil else { return }
        ringer.stop()
        windows.forEach { $0.orderOut(nil) }
        windows.removeAll()
        current = nil
        if !queue.isEmpty { show(queue.removeFirst()) }
    }

    private func show(_ meeting: Meeting) {
        current = meeting

        switch Prefs.style {
        case .fullScreen: showFullScreen()
        case .window: showWindow()
        }
        NSApp.activate(ignoringOtherApps: true)

        let d = UserDefaults.standard
        if d.bool(forKey: Prefs.playSound) {
            ringer.start(volume: d.float(forKey: Prefs.volume), rings: d.integer(forKey: Prefs.maxRings))
        }
    }

    /// A normal window: opens in front, but can be moved behind other apps.
    /// Closing it is the same as Dismiss.
    private func showWindow() {
        let w = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 720, height: 560),
                         styleMask: [.titled, .closable, .miniaturizable, .fullSizeContentView],
                         backing: .buffered, defer: false)
        w.title = "Meeting starting"
        w.titlebarAppearsTransparent = true
        w.isMovableByWindowBackground = true
        w.isReleasedWhenClosed = false
        w.appearance = NSAppearance(named: .darkAqua)
        w.backgroundColor = .black
        w.collectionBehavior = [.moveToActiveSpace]
        w.contentView = NSHostingView(rootView: AlertView(presenter: self, compact: true))
        w.setContentSize(w.contentView!.fittingSize)
        w.delegate = closeHandler
        w.center()
        w.makeKeyAndOrderFront(nil)
        windows.append(w)
    }

    private lazy var closeHandler = WindowCloseHandler(
        onClose: { [weak self] in self?.dismiss() },
        // Moving the window behind another app counts as "seen it": stop ringing,
        // but leave the window open.
        onResignKey: { [weak self] in self?.ringer.stop() })

    private func showFullScreen() {
        for (i, screen) in NSScreen.screens.enumerated() {
            let w = AlertWindow(contentRect: screen.frame, styleMask: [.borderless],
                                backing: .buffered, defer: false, screen: screen)
            w.level = .screenSaver
            w.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
            w.isOpaque = false
            w.backgroundColor = .clear
            w.isReleasedWhenClosed = false
            w.contentView = NSHostingView(rootView: AlertView(presenter: self))
            w.setFrame(screen.frame, display: true)
            w.alphaValue = 0
            if i == 0 { w.makeKeyAndOrderFront(nil) } else { w.orderFrontRegardless() }
            NSAnimationContext.runAnimationGroup { ctx in
                ctx.duration = 0.25
                w.animator().alphaValue = 1
            }
            windows.append(w)
        }
    }
}

/// Treats the window's close button as Dismiss, and reports when it goes to the background.
private final class WindowCloseHandler: NSObject, NSWindowDelegate {
    let onClose: () -> Void
    let onResignKey: () -> Void
    init(onClose: @escaping () -> Void, onResignKey: @escaping () -> Void) {
        self.onClose = onClose
        self.onResignKey = onResignKey
    }
    func windowWillClose(_ notification: Notification) { onClose() }
    func windowDidResignKey(_ notification: Notification) { onResignKey() }
}
