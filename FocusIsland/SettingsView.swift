import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var pomodoro: PomodoroManager
    @State private var launchAtLoginEnabled = false
    @State private var launchAtLoginError: String?

    var body: some View {
        Form {
            Section("General") {
                Toggle("Launch at Login", isOn: launchAtLoginBinding)

                if let launchAtLoginError {
                    Text(launchAtLoginError)
                        .font(.footnote)
                        .foregroundStyle(.red)
                }
            }

            Section("Timer") {
                Stepper(value: focusMinutesBinding, in: 0...120) {
                    LabeledContent("Focus duration", value: "\(pomodoro.focusMinutes) min")
                }

                Stepper(value: breakMinutesBinding, in: 1...60) {
                    LabeledContent("Break duration", value: "\(pomodoro.breakMinutes) min")
                }
            }
        }
        .formStyle(.grouped)
        .padding(20)
        .onAppear {
            launchAtLoginEnabled = LaunchAtLoginManager.refreshStoredPreference()
        }
    }

    private var launchAtLoginBinding: Binding<Bool> {
        Binding {
            launchAtLoginEnabled
        } set: { newValue in
            do {
                launchAtLoginError = nil
                launchAtLoginEnabled = try LaunchAtLoginManager.setEnabled(newValue)
            } catch {
                launchAtLoginEnabled = LaunchAtLoginManager.refreshStoredPreference()
                launchAtLoginError = "Could not update launch at login."
            }
        }
    }

    private var focusMinutesBinding: Binding<Int> {
        Binding {
            pomodoro.focusMinutes
        } set: { newValue in
            pomodoro.setFocusMinutes(newValue)
        }
    }

    private var breakMinutesBinding: Binding<Int> {
        Binding {
            pomodoro.breakMinutes
        } set: { newValue in
            pomodoro.setBreakMinutes(newValue)
        }
    }
}
