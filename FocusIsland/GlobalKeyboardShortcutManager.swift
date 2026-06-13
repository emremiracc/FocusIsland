import Carbon
import Foundation

final class GlobalKeyboardShortcutManager {
    enum Shortcut: UInt32 {
        case startFocus = 1
        case pauseResume = 2
        case stopSession = 3
    }

    private var hotKeyRefs: [EventHotKeyRef?] = []
    private var eventHandlerRef: EventHandlerRef?
    private var actionHandler: ((Shortcut) -> Void)?

    deinit {
        unregister()
    }

    func register(actionHandler: @escaping (Shortcut) -> Void) {
        self.actionHandler = actionHandler
        unregister()

        var eventType = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        let status = InstallEventHandler(
            GetApplicationEventTarget(),
            { _, event, userData in
                guard let event, let userData else { return noErr }

                var hotKeyID = EventHotKeyID()
                let parameterStatus = GetEventParameter(
                    event,
                    EventParamName(kEventParamDirectObject),
                    EventParamType(typeEventHotKeyID),
                    nil,
                    MemoryLayout<EventHotKeyID>.size,
                    nil,
                    &hotKeyID
                )

                guard parameterStatus == noErr,
                      let shortcut = Shortcut(rawValue: hotKeyID.id) else {
                    return noErr
                }

                let manager = Unmanaged<GlobalKeyboardShortcutManager>.fromOpaque(userData).takeUnretainedValue()
                DispatchQueue.main.async {
                    manager.actionHandler?(shortcut)
                }

                return noErr
            },
            1,
            &eventType,
            Unmanaged.passUnretained(self).toOpaque(),
            &eventHandlerRef
        )

        guard status == noErr else { return }

        registerHotKey(keyCode: UInt32(kVK_ANSI_F), id: .startFocus)
        registerHotKey(keyCode: UInt32(kVK_ANSI_P), id: .pauseResume)
        registerHotKey(keyCode: UInt32(kVK_ANSI_S), id: .stopSession)
    }

    private func registerHotKey(keyCode: UInt32, id: Shortcut) {
        var hotKeyRef: EventHotKeyRef?
        let hotKeyID = EventHotKeyID(signature: OSType(0x4649534C), id: id.rawValue)
        let modifiers = UInt32(cmdKey | optionKey)
        let status = RegisterEventHotKey(
            keyCode,
            modifiers,
            hotKeyID,
            GetApplicationEventTarget(),
            0,
            &hotKeyRef
        )

        guard status == noErr else { return }
        hotKeyRefs.append(hotKeyRef)
    }

    private func unregister() {
        for hotKeyRef in hotKeyRefs {
            if let hotKeyRef {
                UnregisterEventHotKey(hotKeyRef)
            }
        }
        hotKeyRefs.removeAll()

        if let eventHandlerRef {
            RemoveEventHandler(eventHandlerRef)
            self.eventHandlerRef = nil
        }
    }
}
