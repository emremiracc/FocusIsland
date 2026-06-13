import AppKit
import SwiftUI

@MainActor
final class IslandPanelController: ObservableObject {
    private var panel: FocusIslandPanel?
    private var hostingController: NSHostingController<AnyView>?
    private var globalMouseMonitor: Any?
    private var localMouseMonitor: Any?
    private let collapsedSize = NSSize(width: 380, height: 44)
    private let xOffset: CGFloat = -6
    private let yOffset: CGFloat = 2

    deinit {
        if let globalMouseMonitor {
            NSEvent.removeMonitor(globalMouseMonitor)
        }

        if let localMouseMonitor {
            NSEvent.removeMonitor(localMouseMonitor)
        }
    }

    func show(with pomodoro: PomodoroManager) {
        print("Showing island panel")
        if panel == nil {
            makePanel(with: pomodoro)
        }

        positionPanel(size: collapsedSize, animated: false)
        panel?.orderFrontRegardless()
    }

    func hide() {
        panel?.orderOut(nil)
    }

    func updateFrame(expanded: Bool) {
        let size = expanded ? NSSize(width: 400, height: 200) : collapsedSize
        positionPanel(size: size, animated: true)
    }

    func updateFrame(width: CGFloat, height: CGFloat, animated: Bool) {
        positionPanel(size: NSSize(width: width, height: height), animated: animated)
    }

    func setClickThrough(_ enabled: Bool) {
        panel?.ignoresMouseEvents = enabled
    }

    private func makePanel(with pomodoro: PomodoroManager) {
        let rootView = AnyView(IslandView()
            .environmentObject(pomodoro)
            .environmentObject(self))

        let hostingController = NSHostingController(rootView: rootView)
        hostingController.view.wantsLayer = true

        // AppKit bridge: NSPanel gives SwiftUI a floating utility surface similar to a menu-bar accessory.
        let panel = FocusIslandPanel(
            contentRect: NSRect(origin: .zero, size: collapsedSize),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        panel.contentViewController = hostingController
        panel.backgroundColor = .clear
        panel.isOpaque = false
        panel.hasShadow = false
        panel.ignoresMouseEvents = false
        panel.level = .statusBar
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary]
        panel.hidesOnDeactivate = false
        panel.isReleasedWhenClosed = false
        panel.isMovableByWindowBackground = false

        self.panel = panel
        self.hostingController = hostingController
        installMouseMonitorsIfNeeded()
    }

    private func installMouseMonitorsIfNeeded() {
        guard globalMouseMonitor == nil, localMouseMonitor == nil else { return }

        globalMouseMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.mouseMoved]) { [weak self] event in
            Task { @MainActor [weak self] in
                self?.updateClickThrough(for: NSEvent.mouseLocation)
            }
        }

        localMouseMonitor = NSEvent.addLocalMonitorForEvents(matching: [.mouseMoved]) { [weak self] event in
            Task { @MainActor [weak self] in
                self?.updateClickThrough(for: NSEvent.mouseLocation)
            }
            return event
        }
    }

    private func updateClickThrough(for screenPoint: NSPoint) {
        guard let panel, panel.isVisible else { return }
        let hitFrame = panel.frame.insetBy(dx: -6, dy: -6)
        panel.ignoresMouseEvents = !hitFrame.contains(screenPoint)
    }

    private func positionPanel(size: NSSize, animated: Bool) {
        positionPanel(width: size.width, height: size.height, animated: animated)
    }

    private func positionPanel(width: CGFloat, height: CGFloat, animated: Bool) {
        guard let panel else { return }

        let screen = NSScreen.main
        let screenFrame = screen?.frame ?? NSRect(x: 0, y: 0, width: 1440, height: 900)
        let y = screenFrame.maxY - height + yOffset
        let size = NSSize(width: width, height: height)
        let origin = NSPoint(
            x: screenFrame.midX - width / 2 + xOffset,
            y: y
        )
        let frame = NSRect(origin: origin, size: size)

        if animated {
            NSAnimationContext.runAnimationGroup { context in
                context.duration = 0.32
                context.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
                panel.animator().setFrame(frame, display: true)
            }
        } else {
            panel.setFrame(frame, display: true)
        }
    }
}

final class FocusIslandPanel: NSPanel {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }
}
