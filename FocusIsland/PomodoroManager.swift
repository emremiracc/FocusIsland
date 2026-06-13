import Foundation
import AppKit
import SwiftUI

enum PomodoroMode: String {
    case focus
    case breakTime
}

enum PomodoroPhase: Equatable {
    case idle
    case running
    case paused
    case completed
}

@MainActor
final class PomodoroManager: ObservableObject {
    @Published private(set) var phase: PomodoroPhase = .idle
    @Published private(set) var mode: PomodoroMode = .focus
    @Published private(set) var remainingSeconds = 15 * 60
    @Published var currentTask = ""
    @Published var selectedMinutes: Int = 15
    @Published var focusMinutes: Int = 15
    @Published var breakMinutes: Int = 5

    private var timer: Timer?
    private var endDate: Date?
    private var pausedRemainingSeconds: Int?
    private let defaults: UserDefaults
    private var completedDateString: String
    private var storedCompletedToday: Int

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        self.focusMinutes = defaults.object(forKey: Self.focusMinutesKey) as? Int ?? 15
        self.breakMinutes = defaults.object(forKey: Self.breakMinutesKey) as? Int ?? 5
        self.completedDateString = defaults.string(forKey: Self.completedDateKey) ?? ""
        self.storedCompletedToday = defaults.object(forKey: Self.completedTodayKey) as? Int ?? 0
        self.selectedMinutes = focusMinutes
        rollStreakIfNeeded()
        remainingSeconds = max(1, focusMinutes) * 60
    }

    deinit {
        timer?.invalidate()
    }

    var completedToday: Int {
        rollStreakIfNeeded()
        return storedCompletedToday
    }

    var isActive: Bool {
        phase == .running || phase == .paused || phase == .completed
    }

    var isExpanded: Bool {
        phase != .idle
    }

    var displayTime: String {
        let minutes = remainingSeconds / 60
        let seconds = remainingSeconds % 60
        return String(format: "%d:%02d", minutes, seconds)
    }

    var menuBarIconName: String {
        switch phase {
        case .running:
            return mode == .focus ? "timer" : "cup.and.saucer.fill"
        case .paused:
            return "pause.circle"
        case .completed:
            return "checkmark.circle.fill"
        case .idle:
            return "circle.dashed"
        }
    }

    var headline: String {
        switch phase {
        case .idle:
            return "Ready to focus?"
        case .completed:
            return mode == .focus ? "Focus complete." : "Break complete."
        case .running, .paused:
            if mode == .breakTime {
                return "Take a breath."
            }
            if remainingSeconds <= 60 {
                return "Almost there."
            }
            return phase == .paused ? "Paused" : "Focusing"
        }
    }

    var modeLabel: String {
        mode == .focus ? "Focus" : "Break"
    }

    func startFocusSession(task: String) {
        currentTask = task.trimmingCharacters(in: .whitespacesAndNewlines)
        mode = .focus
        start(seconds: max(1, focusMinutes) * 60)
    }

    func setFocusMinutes(_ minutes: Int) {
        let clamped = min(max(minutes, 0), 120)
        selectedMinutes = clamped
        focusMinutes = clamped
        remainingSeconds = clamped * 60
        defaults.set(clamped, forKey: Self.focusMinutesKey)
    }

    func setBreakMinutes(_ minutes: Int) {
        let clamped = min(max(minutes, 1), 60)
        breakMinutes = clamped
        defaults.set(clamped, forKey: Self.breakMinutesKey)
    }

    func startSelectedSession() {
        setFocusMinutes(selectedMinutes)
        startFocusSession(task: currentTask)
    }

    func startBreak() {
        currentTask = ""
        mode = .breakTime
        start(seconds: max(1, breakMinutes) * 60)
    }

    func pause() {
        guard phase == .running else { return }
        refreshRemainingSeconds()
        pausedRemainingSeconds = remainingSeconds
        phase = .paused
        invalidateTimer()
    }

    func resume() {
        guard phase == .paused else { return }
        start(seconds: pausedRemainingSeconds ?? remainingSeconds, preservingMode: true)
    }

    func stop() {
        invalidateTimer()
        phase = .idle
        mode = .focus
        endDate = nil
        pausedRemainingSeconds = nil
        remainingSeconds = max(1, focusMinutes) * 60
    }

    func resetForSettingsChange() {
        guard phase == .idle else { return }
        remainingSeconds = max(1, focusMinutes) * 60
    }

    private func start(seconds: Int, preservingMode: Bool = false) {
        invalidateTimer()
        pausedRemainingSeconds = nil
        remainingSeconds = max(0, seconds)
        endDate = Date().addingTimeInterval(TimeInterval(remainingSeconds))
        phase = .running

        let timer = Timer(timeInterval: 0.25, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.tick()
            }
        }
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer

        if !preservingMode {
            tick()
        }
    }

    private func tick() {
        guard phase == .running else { return }
        refreshRemainingSeconds()

        if remainingSeconds <= 0 {
            completeCurrentSession()
        }
    }

    private func refreshRemainingSeconds() {
        guard let endDate else { return }
        remainingSeconds = max(0, Int(ceil(endDate.timeIntervalSinceNow)))
    }

    private func completeCurrentSession() {
        invalidateTimer()
        remainingSeconds = 0
        NSSound.beep()

        if mode == .focus {
            incrementTodayStreak()
        }

        returnToIdleAfterCompletion()
    }

    private func returnToIdleAfterCompletion() {
        phase = .idle
        mode = .focus
        endDate = nil
        pausedRemainingSeconds = nil
        remainingSeconds = max(1, focusMinutes) * 60
    }

    private func invalidateTimer() {
        timer?.invalidate()
        timer = nil
    }

    private func rollStreakIfNeeded() {
        let today = Self.dayFormatter.string(from: Date())
        if completedDateString != today {
            completedDateString = today
            storedCompletedToday = 0
            defaults.set(today, forKey: Self.completedDateKey)
            defaults.set(storedCompletedToday, forKey: Self.completedTodayKey)
        }
    }

    private func incrementTodayStreak() {
        rollStreakIfNeeded()
        storedCompletedToday += 1
        defaults.set(storedCompletedToday, forKey: Self.completedTodayKey)
    }

    private static let completedDateKey = "focusIslandCompletedDate"
    private static let completedTodayKey = "focusIslandCompletedToday"
    private static let focusMinutesKey = "focusIslandFocusMinutes"
    private static let breakMinutesKey = "focusIslandBreakMinutes"

    private static let dayFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.calendar = Calendar.current
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter
    }()
}
