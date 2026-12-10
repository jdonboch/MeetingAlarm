import SwiftUI

struct AlertView: View {
    @ObservedObject var presenter: AlertPresenter
    /// Smaller layout for the windowed alert style.
    var compact = false
    @AppStorage(Prefs.snoozeKeys[0]) private var snooze1 = Prefs.snoozeDefaults[0]
    @AppStorage(Prefs.snoozeKeys[1]) private var snooze2 = Prefs.snoozeDefaults[1]
    @AppStorage(Prefs.snoozeKeys[2]) private var snooze3 = Prefs.snoozeDefaults[2]

    var body: some View {
        ZStack {
            Rectangle().fill(.black.opacity(0.88)).ignoresSafeArea()
            if let m = presenter.current {
                content(m)
            }
        }
    }

    @ViewBuilder
    private func content(_ m: Meeting) -> some View {
        VStack(spacing: compact ? 16 : 28) {
            Image(systemName: "bell.and.waves.left.and.right.fill")
                .font(.system(size: compact ? 40 : 64))
                .foregroundStyle(.orange)
                .symbolEffect(.pulse)

            HStack(spacing: 10) {
                Circle().fill(Color(nsColor: m.calendarColor)).frame(width: 12, height: 12)
                Text(m.calendarTitle).font(.title3).foregroundStyle(.secondary)
            }

            Text(m.title)
                .font(.system(size: compact ? 30 : 56, weight: .bold))
                .multilineTextAlignment(.center)
                .lineLimit(3)
                .padding(.horizontal, compact ? 0 : 80)

            Text("\(m.start.formatted(date: .omitted, time: .shortened)) – \(m.end.formatted(date: .omitted, time: .shortened))")
                .font(.title2).foregroundStyle(.secondary)

            TimelineView(.periodic(from: .now, by: 1)) { ctx in
                countdown(to: m.start, now: ctx.date)
            }

            if m.link == nil, let loc = m.location, !loc.isEmpty {
                Label(loc, systemImage: "mappin.and.ellipse")
                    .font(.title3).foregroundStyle(.secondary)
            }

            buttons(m).padding(.top, 12)
        }
        .foregroundStyle(.white)
        .padding(compact ? 28 : 60)
    }

    private func countdown(to start: Date, now: Date) -> some View {
        let secs = Int(start.timeIntervalSince(now).rounded())
        let text: String
        let color: Color
        if secs > 0 {
            text = "Starts in \(format(secs))"
            color = .orange
        } else if secs == 0 {
            text = "Starting now"
            color = .red
        } else {
            text = "Started \(format(-secs)) ago"
            color = .red
        }
        return Text(text)
            .font(.system(size: compact ? 30 : 44, weight: .semibold, design: .rounded).monospacedDigit())
            .foregroundStyle(color)
    }

    private func format(_ s: Int) -> String {
        String(format: "%d:%02d", s / 60, s % 60)
    }

    @ViewBuilder
    private func buttons(_ m: Meeting) -> some View {
        VStack(spacing: 16) {
            if let link = m.link {
                Button { presenter.join() } label: {
                    Label("Join \(link.service)", systemImage: "video.fill")
                        .font(.title.weight(.semibold))
                        .frame(minWidth: compact ? 300 : 360, minHeight: compact ? 52 : 64)
                }
                .buttonStyle(BigButtonStyle(color: .green))
                .keyboardShortcut(.defaultAction)
            }

            HStack(spacing: 16) {
                ForEach(Array([snooze1, snooze2, snooze3].enumerated()), id: \.offset) { i, minutes in
                    let mins = max(1, minutes)
                    Button { presenter.snooze(for: TimeInterval(mins * 60)) } label: {
                        Label("Snooze \(mins) min", systemImage: "zzz")
                            .frame(minWidth: compact ? 130 : 170, minHeight: compact ? 38 : 44)
                    }
                    .buttonStyle(BigButtonStyle(color: .blue))
                    .keyboardShortcut(KeyEquivalent(Character(String(i + 1))), modifiers: [])
                }
            }
            .font(.title3.weight(.medium))

            HStack(spacing: 16) {
                if m.start.timeIntervalSinceNow > 15 {
                    Button { presenter.snooze(until: m.start) } label: {
                        Label("Remind at start", systemImage: "clock")
                            .frame(minWidth: compact ? 130 : 170, minHeight: compact ? 38 : 44)
                    }
                    .buttonStyle(BigButtonStyle(color: .indigo))
                    .keyboardShortcut("r", modifiers: [])
                }

                Button { presenter.dismiss() } label: {
                    Label("Dismiss", systemImage: "xmark")
                        .frame(minWidth: compact ? 130 : 170, minHeight: compact ? 38 : 44)
                }
                .buttonStyle(BigButtonStyle(color: .gray))
                .keyboardShortcut(.cancelAction)
            }
            .font(.title3.weight(.medium))

            Text(m.link != nil ? "Return to join · 1 / 2 / 3 to snooze · Esc to dismiss"
                               : "No video link found in the invite · 1 / 2 / 3 to snooze · Esc to dismiss")
                .font(.callout).foregroundStyle(.secondary)
        }
    }
}

private struct BigButtonStyle: ButtonStyle {
    let color: Color
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .padding(.horizontal, 24)
            .background(color.opacity(configuration.isPressed ? 0.7 : 1),
                        in: RoundedRectangle(cornerRadius: 14))
            .foregroundStyle(.white)
            .contentShape(RoundedRectangle(cornerRadius: 14))
    }
}
