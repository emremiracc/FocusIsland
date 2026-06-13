import AppKit
import SwiftUI

struct MenuBarView: View {
    @EnvironmentObject private var pomodoro: PomodoroManager
    @EnvironmentObject private var panelController: IslandPanelController

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Button {
                print("Menu item clicked")
                pomodoro.startFocusSession(task: "Focus session")
                panelController.show(with: pomodoro)
            } label: {
                Label("Start Focus Session", systemImage: "play.fill")
            }
            .disabled(pomodoro.phase == .running || pomodoro.phase == .paused)

            Button {
                print("Menu item clicked")
                if pomodoro.phase == .paused {
                    pomodoro.resume()
                } else {
                    pomodoro.pause()
                }
            } label: {
                Label(pomodoro.phase == .paused ? "Resume" : "Pause", systemImage: pomodoro.phase == .paused ? "play.fill" : "pause.fill")
            }
            .disabled(pomodoro.phase != .running && pomodoro.phase != .paused)

            Button {
                print("Menu item clicked")
                pomodoro.stop()
                panelController.updateFrame(expanded: false)
                panelController.hide()
            } label: {
                Label("Stop", systemImage: "stop.fill")
            }
            .disabled(!pomodoro.isActive)

            Divider()

            Button {
                print("Menu item clicked")
                NSApplication.shared.terminate(nil)
            } label: {
                Label("Quit", systemImage: "power")
            }
        }
        .padding(12)
        .frame(width: 220)
    }
}
