import AppKit
import SwiftUI

@main
struct FocusIslandApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @StateObject private var appModel = AppModel.shared

    var body: some Scene {
        MenuBarExtra {
            MenuBarView()
                .environmentObject(appModel.pomodoro)
                .environmentObject(appModel.islandPanelController)
        } label: {
            Label("Focus Island", systemImage: appModel.pomodoro.menuBarIconName)
        }
        .menuBarExtraStyle(.menu)

        Settings {
            SettingsView()
                .environmentObject(appModel.pomodoro)
                .frame(width: 420)
        }
    }
}

@MainActor
final class AppModel: ObservableObject {
    static let shared = AppModel()

    let pomodoro = PomodoroManager()
    let islandPanelController = IslandPanelController()
    let keyboardShortcutManager = GlobalKeyboardShortcutManager()

    private init() {}

    func registerKeyboardShortcuts() {
        keyboardShortcutManager.register { [weak self] shortcut in
            guard let self else { return }

            Task { @MainActor in
                switch shortcut {
                case .startFocus:
                    guard self.pomodoro.phase != .running && self.pomodoro.phase != .paused else { return }
                    self.pomodoro.startFocusSession(task: "Focus session")
                    self.islandPanelController.show(with: self.pomodoro)
                case .pauseResume:
                    if self.pomodoro.phase == .paused {
                        self.pomodoro.resume()
                    } else {
                        self.pomodoro.pause()
                    }
                case .stopSession:
                    guard self.pomodoro.isActive else { return }
                    self.pomodoro.stop()
                    self.islandPanelController.updateFrame(expanded: false)
                    self.islandPanelController.hide()
                }
            }
        }
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        print("App launched")
        NSApp.setActivationPolicy(.accessory)
        closeNonSettingsWindows()

        Task { @MainActor in
            let appModel = AppModel.shared
            appModel.registerKeyboardShortcuts()
            appModel.islandPanelController.show(with: appModel.pomodoro)
        }
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        closeNonSettingsWindows()
        return false
    }

    private func closeNonSettingsWindows() {
        for window in NSApp.windows where !window.className.contains("Settings") {
            window.close()
        }
    }
}
