import Foundation
import ServiceManagement

enum LaunchAtLoginManager {
    static let preferenceKey = "launchAtLoginEnabled"

    static var isEnabled: Bool {
        SMAppService.mainApp.status == .enabled
    }

    static func refreshStoredPreference(defaults: UserDefaults = .standard) -> Bool {
        let enabled = isEnabled
        defaults.set(enabled, forKey: preferenceKey)
        return enabled
    }

    static func setEnabled(_ enabled: Bool, defaults: UserDefaults = .standard) throws -> Bool {
        if enabled {
            if SMAppService.mainApp.status != .enabled {
                try SMAppService.mainApp.register()
            }
        } else if SMAppService.mainApp.status == .enabled {
            try SMAppService.mainApp.unregister()
        }

        let actualState = isEnabled
        defaults.set(actualState, forKey: preferenceKey)
        return actualState
    }
}
