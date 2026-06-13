import AppKit
import SwiftUI

struct IslandView: View {
    @EnvironmentObject private var pomodoro: PomodoroManager
    @EnvironmentObject private var panelController: IslandPanelController

    @State private var isHovering = false
    @State private var dragOffset: CGFloat = 0
    @State private var baseOffset: CGFloat = 0

    private let minuteValues = Array(0...120)
    private let stepWidth: CGFloat = 14
    private let collapsedWidth: CGFloat = 380
    private let collapsedHeight: CGFloat = 44

    private var shouldShowPicker: Bool {
        isHovering && pomodoro.phase == .idle
    }

    private var shouldShowRunningControls: Bool {
        isHovering && pomodoro.phase == .paused
    }

    private var shouldExpand: Bool {
        shouldShowPicker
    }

    private var islandSize: CGSize {
        if shouldShowPicker {
            return CGSize(width: 400, height: 200)
        }

        if shouldShowRunningControls {
            return CGSize(width: collapsedWidth, height: 116)
        }

        return CGSize(width: collapsedWidth, height: collapsedHeight)
    }

    var body: some View {
        ZStack(alignment: .top) {
            if shouldShowPicker {
                VisualEffectView(material: .hudWindow, blendingMode: .behindWindow)
                    .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))

                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(backgroundTint)
                    .overlay(
                        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                            .strokeBorder(.white.opacity(0.14), lineWidth: 1)
                    )

                if shouldShowPicker {
                    VStack(spacing: 14) {
                        compactHeader
                            .frame(height: 32)

                        pickerContent
                            .padding(.horizontal, 16)
                            .transition(.move(edge: .top))
                    }
                }
            } else if pomodoro.phase == .running || pomodoro.phase == .paused {
                runningCompactView
            } else {
                collapsedHeader
            }
        }
        .frame(width: islandSize.width, height: islandSize.height)
        .background(.clear)
        .onHover { hovering in
            withAnimation(controlsBarAnimation) {
                isHovering = hovering
            }
            panelController.setClickThrough(!hovering)
            resizePanel(animated: true)
        }
        .onTapGesture {
            guard pomodoro.phase != .running && pomodoro.phase != .paused else { return }
            withAnimation(.spring(response: 0.35, dampingFraction: 0.78)) {
                isHovering = true
            }
            panelController.setClickThrough(false)
            resizePanel(animated: true)
        }
        .onAppear {
            if pomodoro.phase == .idle {
                syncRulerToSelectedMinute()
            } else {
                baseOffset = offsetForSelectedIndex(selectedIndex)
                dragOffset = 0
            }
            panelController.setClickThrough(false)
            resizePanel(animated: false)
        }
        .onChange(of: shouldExpand) { _ in
            if shouldShowPicker {
                syncRulerToSelectedMinute()
            }
        }
        .onReceive(pomodoro.$phase) { _ in
            resizePanel(animated: true)
        }
        .animation(.spring(response: 0.4, dampingFraction: 0.7), value: shouldExpand)
        .animation(.spring(response: 0.4, dampingFraction: 0.7), value: islandSize)
    }

    private var compactHeader: some View {
        HStack(spacing: 0) {
            Image(systemName: "timer")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(headerTextColor)

            Spacer()

            ZStack(alignment: .trailing) {
                Text("120:00")
                    .font(.system(size: 14, weight: .bold, design: .rounded).monospacedDigit())
                    .hidden()

                Text(displayTime)
                    .font(.system(size: 14, weight: .bold, design: .rounded).monospacedDigit())
                    .foregroundStyle(headerTextColor)
            }
        }
        .frame(height: shouldExpand ? 32 : collapsedHeight)
        .padding(.horizontal, shouldExpand ? 30 : 14)
    }

    private var collapsedHeader: some View {
        HStack(spacing: 0) {
            Image(systemName: "timer")
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 58, height: 44, alignment: .center)

            Spacer(minLength: 0)

            ZStack(alignment: .trailing) {
                Text("120:00")
                    .font(.system(size: 20, weight: .semibold, design: .rounded))
                    .monospacedDigit()
                    .hidden()

                Text(displayTime)
                    .font(.system(size: 20, weight: .semibold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(timerTextColor)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
            }
            .frame(height: 44, alignment: .trailing)
            .padding(.trailing, 24)
        }
        .frame(width: collapsedWidth, height: collapsedHeight)
        .background(Color.black)
        .clipShape(Capsule())
    }

    private var pickerContent: some View {
        VStack(spacing: 16) {
            drumPicker

            Button {
                pomodoro.startSelectedSession()

                withAnimation(.spring(response: 0.35, dampingFraction: 0.78)) {
                    isHovering = false
                }
                panelController.setClickThrough(true)
                resizePanel(animated: true)
            } label: {
                Text("Start")
                    .font(.system(size: 13, weight: .bold, design: .rounded))
                    .foregroundStyle(.black)
                    .frame(width: 104, height: 34)
                    .background(.white, in: Capsule())
            }
            .buttonStyle(.plain)
        }
    }

    private var runningCompactView: some View {
        VStack(spacing: 8) {
            collapsedHeader

            if shouldShowRunningControls {
                runningControlsBar
                    .transition(controlsBarTransition)
                    .zIndex(-1)
            }
        }
        .frame(width: collapsedWidth, height: islandSize.height, alignment: .top)
        .animation(controlsBarAnimation, value: shouldShowRunningControls)
    }

    private var runningControlsBar: some View {
        HStack(spacing: 14) {
            Button {
                if pomodoro.phase == .running {
                    pomodoro.pause()
                } else {
                    pomodoro.resume()
                }
            } label: {
                Text(pomodoro.phase == .running ? "Pause" : "Resume")
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                    .foregroundStyle(.black)
                    .frame(width: 88, height: 32)
                    .background(.white, in: Capsule())
            }
            .buttonStyle(.plain)

            Button {
                pomodoro.stop()
                withAnimation(.spring(response: 0.32, dampingFraction: 0.82)) {
                    isHovering = false
                }
                panelController.setClickThrough(true)
                resizePanel(animated: true)
            } label: {
                Text("Stop")
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                    .foregroundStyle(.white)
                    .frame(width: 88, height: 32)
                    .background(.white.opacity(0.14), in: Capsule())
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 12)
        .background(Color.black.opacity(0.92))
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    private var drumPicker: some View {
        GeometryReader { proxy in
            let centerX = proxy.size.width / 2

            ZStack {
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .fill(.white.opacity(0.055))

                HStack(spacing: 0) {
                    ForEach(minuteValues, id: \.self) { minute in
                        let isMajor = minute % 5 == 0

                        VStack(spacing: 8) {
                            Text(isMajor ? "\(minute)" : "")
                                .font(.system(size: isMajor ? 16 : 1, weight: .semibold))
                                .foregroundStyle(isMajor ? .white.opacity(0.75) : .clear)
                                .frame(height: 20)

                            Rectangle()
                                .fill(isMajor ? .white.opacity(0.55) : .white.opacity(0.25))
                                .frame(width: 2, height: isMajor ? 18 : 9)
                        }
                        .frame(width: stepWidth)
                    }
                }
                .offset(x: centerX + baseOffset + dragOffset - stepWidth / 2)

                VStack(spacing: 4) {
                    Rectangle()
                        .fill(.white)
                        .frame(width: 3, height: 38)
                        .cornerRadius(2)

                    Text("\(pomodoro.selectedMinutes)m")
                        .font(.system(size: 12, weight: .semibold, design: .rounded))
                        .foregroundStyle(.white)
                }
                .position(x: centerX, y: proxy.size.height / 2)
                .allowsHitTesting(false)
            }
            .gesture(
                DragGesture()
                    .onChanged { value in
                        dragOffset = value.translation.width
                        updateSelectedMinuteForCurrentOffset()
                    }
                    .onEnded { _ in
                        let index = clampedIndex(for: baseOffset + dragOffset)
                        pomodoro.setFocusMinutes(minuteValues[index])
                        withAnimation(.spring(response: 0.28, dampingFraction: 0.8)) {
                            baseOffset = offsetForSelectedIndex(index)
                            dragOffset = 0
                        }
                    }
            )
        }
        .frame(height: 82)
    }

    private var displayTime: String {
        shouldExpand ? String(format: "%d:00", pomodoro.selectedMinutes) : pomodoro.displayTime
    }

    private var selectedIndex: Int {
        minuteValues.firstIndex(of: pomodoro.selectedMinutes) ?? nearestMinuteIndex(to: pomodoro.selectedMinutes)
    }

    private func syncRulerToSelectedMinute() {
        let index = minuteValues.firstIndex(of: pomodoro.selectedMinutes) ?? nearestMinuteIndex(to: pomodoro.selectedMinutes)
        pomodoro.setFocusMinutes(minuteValues[index])
        baseOffset = offsetForSelectedIndex(index)
        dragOffset = 0
    }

    private func nearestMinuteIndex(to minutes: Int) -> Int {
        minuteValues.enumerated().min { lhs, rhs in
            abs(lhs.element - minutes) < abs(rhs.element - minutes)
        }?.offset ?? 0
    }

    private func offsetForSelectedIndex(_ index: Int) -> CGFloat {
        -CGFloat(index) * stepWidth
    }

    private func clampedIndex(for offset: CGFloat) -> Int {
        let rawIndex = -(offset / stepWidth)
        return min(max(Int(round(rawIndex)), 0), minuteValues.count - 1)
    }

    private func updateSelectedMinuteForCurrentOffset() {
        let index = clampedIndex(for: baseOffset + dragOffset)
        pomodoro.setFocusMinutes(minuteValues[index])
    }

    private var headerTextColor: Color {
        if pomodoro.mode == .breakTime {
            return .green.opacity(0.9)
        }

        return .white
    }

    private var timerTextColor: Color {
        if pomodoro.mode == .breakTime {
            return .green
        }

        return pomodoro.phase == .running ? Color.orange : .white
    }

    private var backgroundTint: Color {
        if pomodoro.mode == .breakTime {
            return .green.opacity(0.16)
        }

        return .black.opacity(0.78)
    }

    private var cornerRadius: CGFloat {
        shouldExpand ? 28 : collapsedHeight / 2
    }

    private var controlsBarAnimation: Animation {
        .spring(response: 0.25, dampingFraction: 0.86, blendDuration: 0.04)
    }

    private var controlsBarTransition: AnyTransition {
        .move(edge: .top)
    }

    private func resizePanel(animated: Bool) {
        panelController.updateFrame(width: islandSize.width, height: islandSize.height, animated: animated)
    }
}

struct VisualEffectView: NSViewRepresentable {
    let material: NSVisualEffectView.Material
    let blendingMode: NSVisualEffectView.BlendingMode

    func makeNSView(context: Context) -> NSVisualEffectView {
        let view = NSVisualEffectView()
        view.material = material
        view.blendingMode = blendingMode
        view.state = .active
        view.appearance = NSAppearance(named: .darkAqua)
        return view
    }

    func updateNSView(_ nsView: NSVisualEffectView, context: Context) {
        nsView.material = material
        nsView.blendingMode = blendingMode
        nsView.state = .active
    }
}
