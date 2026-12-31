import AppKit
import ScimitarKit
import SwiftUI

/// Opus's paired thumb plates make this a mouse control surface rather than a
/// generic settings dashboard. The plates use the same physical-cell crosswalk
/// as the HUD; they never create a second editable mapping source.
@MainActor
public struct AgenticMouseControlView: View {
    @ObservedObject private var state: AgenticMouseControlState
    @ObservedObject private var scale: HUDScaleStore
    @ObservedObject private var placement: HUDPlacementStore
    @Environment(\.colorScheme) private var scheme
    @Environment(\.colorSchemeContrast) private var contrast
    @State private var warningsExpanded = false

    public init(state: AgenticMouseControlState, scale: HUDScaleStore = .shared,
                placement: HUDPlacementStore = .shared) {
        self.state = state
        self.scale = scale
        self.placement = placement
    }

    private var snapshot: AgenticMouseControlSnapshot { state.snapshot }
    private var healthColor: Color {
        switch snapshot.health {
        case .working: return .green
        case .attention: return .orange
        case .unavailable: return .red
        case .paused: return .secondary
        }
    }
    private var healthSymbol: String {
        switch snapshot.health {
        case .working: return "checkmark.circle.fill"
        case .attention: return "exclamationmark.triangle.fill"
        case .unavailable: return "xmark.octagon.fill"
        case .paused: return "pause.circle.fill"
        }
    }

    public var body: some View {
        VStack(spacing: 0) {
            ZStack(alignment: .trailing) {
                Group {
                    if let issue = snapshot.setup.blockingIssue ?? (snapshot.health == .unavailable || snapshot.health == .attention ? snapshot.issue : nil) {
                        Label(issue, systemImage: "exclamationmark.triangle.fill")
                            .font(.callout.weight(.medium)).foregroundStyle(.orange)
                    } else {
                        Text("Agentic Mouse").font(.system(size: 15, weight: .semibold, design: .rounded))
                    }
                }
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)
                .padding(.horizontal, 84)
                Button(state.setupVisible ? "Done" : "Setup…") {
                    state.setupVisible.toggle()
                    if state.setupVisible { state.onCheckSetup() }
                }
            }.padding(.horizontal, 22).padding(.vertical, 12)
            if state.setupVisible { AgenticMouseSetupView(state: state) }
            else { controls }
        }.frame(minWidth: 560, minHeight: 540)
            .tint(scheme == .dark ? Color(red: 0.65, green: 0.63, blue: 1) : .indigo)
            .background { MouseControlSurface().ignoresSafeArea() }
            .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
                state.onCheckSetup()
            }
    }

    private var controls: some View {
        VStack(spacing: 0) {
            ZStack(alignment: .top) {
                MouseSignalArtwork(leftConnected: snapshot.razerConnected, rightConnected: snapshot.corsairConnected)
                    .frame(height: 102 + 2 * MouseSignalView.spill)
                    .padding(.vertical, -MouseSignalView.spill)
                    .allowsHitTesting(false).accessibilityHidden(true)
                HStack(alignment: .top, spacing: 12) {
                    plate(source: .razer, connected: snapshot.razerConnected,
                          mode: snapshot.razerMode, accent: snapshot.razerAccent)
                    VStack(spacing: 6) {
                        PointerReadout(symbol: healthSymbol, status: healthColor)
                        Text(snapshot.headline).font(.system(size: 22, weight: .semibold, design: .rounded))
                        Text(snapshot.summary).font(.system(size: 12)).foregroundStyle(.secondary)
                            .multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
                    }
                    .frame(maxWidth: 196)
                    .padding(.top, 8)
                    .frame(maxWidth: .infinity)
                    plate(source: .corsair, connected: snapshot.corsairConnected,
                          mode: snapshot.corsairMode, accent: snapshot.corsairAccent)
                }.padding(.horizontal, 28)
            }.padding(.top, 16).padding(.bottom, 6)

            Form {
                if snapshot.health == .unavailable {
                    Section {
                        HStack(alignment: .top, spacing: 12) {
                            Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(.red)
                            VStack(alignment: .leading, spacing: 4) {
                                Text(snapshot.issue ?? "Mouse commands unavailable").fontWeight(.semibold)
                                Text(snapshot.accessibilityGranted
                                     ? "Retrying automatically. Reload configuration if the problem continues."
                                     : "Wheel actions, typing and shortcuts need Accessibility permission.")
                                    .font(.callout).foregroundStyle(.secondary)
                            }
                            Spacer(minLength: 0)
                            Button(snapshot.accessibilityGranted ? "Reload" : "Open Settings") {
                                if snapshot.accessibilityGranted { state.onReload() }
                                else { state.onAccessibility() }
                            }
                        }.padding(.vertical, 4)
                    }
                }
                hudSection
                WandGestureSection()
                keyboardScrollSection
                vsCodeSection
                staySection
                passwordSection
                systemSection
                configurationSection
                Text(snapshot.version).font(.caption).foregroundStyle(.secondary)
                    .monospacedDigit().frame(maxWidth: .infinity).textSelection(.enabled)
            }.formStyle(.grouped).scrollContentBackground(.hidden)
        }
        .frame(maxWidth: .infinity, minHeight: 0, maxHeight: .infinity, alignment: .top)
    }

    private var hudSection: some View {
        Section {
            legendRow(source: .corsair, connected: snapshot.corsairConnected,
                      shown: snapshot.corsairLegend, mode: snapshot.corsairMode)
            legendRow(source: .razer, connected: snapshot.razerConnected,
                      shown: snapshot.razerLegend, mode: snapshot.razerMode)
            HStack(spacing: 12) {
                Text("Size").frame(width: 95, alignment: .leading)
                Slider(value: Binding(get: { scale.scale }, set: { scale.setScale($0) }),
                       in: HUDScaleStore.minimumScale...HUDScaleStore.maximumScale, step: 0.05)
                    .accessibilityLabel("HUD size")
                Text("\(Int((scale.scale * 100).rounded()))%")
                    .monospacedDigit().frame(width: 38, alignment: .trailing)
                Button("Reset") { scale.resetScale() }
                    .disabled(scale.scale == HUDScaleStore.defaultScale)
            }
            Picker("Position", selection: Binding(get: { placement.edge }, set: { placement.setEdge($0) })) {
                Text("Top").tag(AppConfiguration.HUDConfiguration.VerticalEdge.top)
                Text("Bottom").tag(AppConfiguration.HUDConfiguration.VerticalEdge.bottom)
            }
            if placement.edge == .top {
                HStack(spacing: 12) {
                    Text("Top spacing").fixedSize()
                    Spacer(minLength: 0)
                    Text("\(Int(placement.topSpacing)) pt").monospacedDigit()
                        .frame(width: 50, alignment: .trailing)
                    Stepper("", value: Binding(
                        get: { placement.topSpacing }, set: { placement.setTopSpacing($0) }),
                        in: 0...HUDPlacementStore.maximumTopSpacing, step: 8)
                        .labelsHidden().fixedSize()
                        .accessibilityLabel("HUD top spacing")
                    Button("Reset") { placement.setTopSpacing(HUDPlacementStore.defaultTopSpacing) }
                        .fixedSize()
                        .disabled(placement.topSpacing == HUDPlacementStore.defaultTopSpacing)
                }
            }
        } header: {
            MouseSectionHeading(title: "HUD", icon: "rectangle.on.rectangle")
        }
    }

    private func scrollOption(_ key: WritableKeyPath<KeyboardScrollPreferences, Bool>) -> Binding<Bool> {
        Binding(get: { snapshot.keyboardScroll[keyPath: key] }, set: { value in
            var next = snapshot.keyboardScroll
            next[keyPath: key] = value
            state.onSetKeyboardScroll(next)
        })
    }

    private func appName(_ id: String) -> String {
        guard let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: id) else { return id }
        return url.deletingPathExtension().lastPathComponent
    }

    private var keyboardScrollSection: some View {
        let options = snapshot.keyboardScroll
        return Section {
            Toggle("Scroll with both Command keys and the arrow keys", isOn: scrollOption(\.enabled))
            if options.enabled {
                Toggle("Scroll under the pointer", isOn: scrollOption(\.followsPointer))
                Text("Point and scroll in any direction without clicking. Turn off to scroll the focused area with ↑ or ↓.")
                    .font(.callout).foregroundStyle(.secondary)
                Toggle("Also accept left Command and ↑ or ↓", isOn: scrollOption(\.acceptsLeftCommand))
                Text("This replaces the usual left Command and ↑ or ↓ shortcuts. Left Command and ← or → still move the cursor.")
                    .font(.callout).foregroundStyle(.secondary)
                if snapshot.keyboardScrollUnavailable {
                    Text("Keyboard scrolling is unavailable. Check Accessibility access for Agentic Mouse.")
                        .font(.callout).foregroundStyle(.secondary)
                }
                Toggle("Speed up on the first hold", isOn: scrollOption(\.accelerate))
                Toggle("Scroll faster with each quick re-press", isOn: scrollOption(\.speedSteps))
                Menu("Exclude a running app…") {
                    let apps = NSWorkspace.shared.runningApplications.filter { $0.activationPolicy == .regular }
                    let ids = Set(apps.compactMap(\.bundleIdentifier)).filter { options.allows($0) }
                    ForEach(ids.sorted { appName($0) < appName($1) }, id: \.self) { id in
                        Button(appName(id)) {
                            var next = snapshot.keyboardScroll
                            next.excludedApps.insert(id)
                            state.onSetKeyboardScroll(next)
                        }
                    }
                }.fixedSize()
                ForEach(options.excludedApps.sorted(), id: \.self) { id in
                    HStack {
                        Text(appName(id))
                        Spacer()
                        Button("Remove exclusion") {
                            var next = snapshot.keyboardScroll
                            next.excludedApps.remove(id)
                            state.onSetKeyboardScroll(next)
                        }
                    }
                }
            }
        } header: {
            MouseSectionHeading(title: "Keyboard scrolling", icon: "keyboard")
        }
    }

    private var vsCodeSection: some View {
        Section {
            Toggle("Legacy tap/hold delay", isOn: Binding(
                get: { snapshot.hasVSCodeTapNavigation },
                set: { state.onSetVSCodeTapNavigation($0) }))
            Text("Off: Eyes opens on press. Release without scrolling or another hold action to go Next/Previous once. On: tap to navigate, or hold for 200 ms to review. Applies to both mice in Default and VS Code modes. Requires current Better Git in every working VS Code window.")
                .font(.callout).foregroundStyle(.secondary)
        } header: {
            MouseSectionHeading(title: "VS Code", icon: "chevron.left.forwardslash.chevron.right")
        }
    }

    private var staySection: some View {
        Section {
            HStack {
                Text("Stay recovery")
                Spacer()
                Text(snapshot.stayRecovery).foregroundStyle(.secondary)
                if !snapshot.hasStayRecoveryPermission {
                    Button(snapshot.stayRecoverySetupTitle, action: state.onSetUpStayRecovery)
                        .disabled(state.stayRecoverySetupBusy)
                }
            }
            Text("Normal restore works without this access. Recovery after a display reconnect needs access to Stay and runs only when you choose Organize Windows.")
                .font(.callout).foregroundStyle(.secondary)
        } header: {
            MouseSectionHeading(title: "Window layout", icon: "macwindow")
        }
    }

    private var passwordSection: some View {
        Section {
            HStack {
                Label(snapshot.passwordConfigured ? "Saved in Keychain" : "Not set", systemImage: "key")
                Spacer()
                Button(snapshot.passwordConfigured ? "Replace…" : "Set…", action: state.onSetPassword)
                if snapshot.passwordConfigured { Button("Clear…", action: state.onClearPassword) }
            }.disabled(!snapshot.sessionReady)
            Text("Utility Corsair \(PhysicalCell.storedPassword.printedSide(on: .corsair)!) / Razer \(PhysicalCell.storedPassword.printedSide(on: .razer)!) types it directly, without the clipboard.")
                .font(.callout).foregroundStyle(.secondary)
        } header: {
            MouseSectionHeading(title: "Utility Password", icon: "key")
        }
    }

    private var systemSection: some View {
        Section {
            statusRow("Accessibility", value: snapshot.accessibilityGranted ? "On" : "Off",
                      ready: snapshot.accessibilityGranted) {
                if !snapshot.accessibilityGranted { Button("Open Settings", action: state.onAccessibility) }
            }
            statusRow("Mouse commands", value: snapshot.commandsReady ? "Ready" : "Unavailable", ready: snapshot.commandsReady)
            statusRow("Wheel actions", value: snapshot.wheelReady ? "Ready" : "Unavailable", ready: snapshot.wheelReady)
            statusRow("iCUE lighting", value: snapshot.icue, ready: snapshot.icue == "Connected")
            if snapshot.corsairConnected {
                statusRow("Corsair buttons", value: snapshot.corsairButtonTransportReady ? "Transport present" : "iCUE Virtual Device missing",
                          ready: snapshot.corsairButtonTransportReady) {
                    if !snapshot.corsairButtonTransportReady { Button("iCUE", action: state.onOpenICUE) }
                }
            }
            Toggle("Launch at login", isOn: Binding(
                get: { snapshot.hasLaunchAtLogin },
                set: { state.onSetLaunchAtLogin($0) }))
                .disabled(snapshot.isChangingLogin)
            if snapshot.needsRecoveryAttention {
                statusRow("Keep running", value: snapshot.recovery, ready: false) {
                    if snapshot.recovery == "requires approval" {
                        Button("Open Login Items", action: state.onLoginItems)
                    } else {
                        Button("Retry") { state.onSetLaunchAtLogin(true) }
                    }
                }.disabled(snapshot.isChangingLogin)
            }
            Text("Also reopens Agentic Mouse after an unexpected exit. Quit keeps it closed until next login.")
                .font(.callout).foregroundStyle(.secondary)
        } header: {
            MouseSectionHeading(title: "System", icon: "gearshape")
        }
    }

    private var configurationSection: some View {
        Section {
            HStack {
                Label("config.json", systemImage: "doc.text")
                Spacer()
                Button("Show in Finder", action: state.onRevealConfiguration)
                Button("Reload", action: state.onReload)
            }
            if !snapshot.warnings.isEmpty {
                DisclosureGroup("\(snapshot.warnings.count) \(snapshot.warnings.count == 1 ? "warning" : "warnings")",
                                isExpanded: $warningsExpanded) {
                    ForEach(Array(snapshot.warnings.enumerated()), id: \.offset) { _, warning in
                        Text(warning).font(.callout).foregroundStyle(.secondary).textSelection(.enabled)
                    }
                }
            }
        } header: {
            MouseSectionHeading(title: "Configuration", icon: "slider.horizontal.3")
        }
    }

    private func legendRow(source: MouseSource, connected: Bool, shown: Bool, mode: String?) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 3) {
                Text("\(source.displayName) legend")
                Text(mode.map { "\($0) open" } ?? "Tap \(source.displayName) \(PhysicalCell.defaultMapToggle(for: source).printedSide(on: source)!)")
                    .font(.caption).foregroundStyle(.secondary)
            }
            Spacer()
            if mode != nil {
                Button("Exit mode") { state.onExitMode(source) }
            } else {
                Toggle("\(source.displayName) legend", isOn: Binding(
                    get: { shown }, set: { _ in state.onLegend(source) }))
                    .labelsHidden().toggleStyle(.switch)
            }
        }.disabled(!snapshot.sessionReady || !connected)
    }

    private func statusRow(_ title: String, value: String, ready: Bool) -> some View {
        statusRow(title, value: value, ready: ready) { EmptyView() }
    }

    private func statusRow<Actions: View>(_ title: String, value: String, ready: Bool,
                                         @ViewBuilder actions: () -> Actions) -> some View {
        HStack {
            Text(title).frame(width: 112, alignment: .leading)
            Circle().fill(ready ? Color.green : Color.orange).frame(width: 7, height: 7).accessibilityHidden(true)
            Text(value).foregroundStyle(.secondary).lineLimit(2)
            Spacer(minLength: 8)
            actions()
        }
    }

    private func plate(source: MouseSource, connected: Bool, mode: String?, accent: ScimitarKit.RGBColor?) -> some View {
        let shell = RoundedRectangle(cornerRadius: 20, style: .continuous)
        let edge = source == .razer ? Color.cyan : Color(red: 0.64, green: 0.52, blue: 1)
        return VStack(spacing: 4) {
            VStack(spacing: 6) {
                ForEach(Array(PhysicalCell.displayRowsTopToBottom(for: source).enumerated()), id: \.offset) { _, row in
                    HStack(spacing: 6) {
                        ForEach(row, id: \.rawValue) { cell in
                            Text("\(cell.printedSide(on: source)!)")
                                .font(.system(size: 9.5, weight: .semibold, design: .rounded)).monospacedDigit()
                                .frame(width: 22, height: 22)
                                .foregroundStyle(keyInk(connected: connected, accent: accent))
                                .background {
                                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                                        .fill(plateFill(connected: connected, accent: accent))
                                        .overlay(alignment: .bottom) {
                                            if connected && accent == nil {
                                                Capsule().fill(edge.opacity(0.64)).frame(width: 10, height: 1).padding(.bottom, 1)
                                            }
                                        }
                                        .shadow(color: .black.opacity(0.5), radius: 1, y: 1)
                                }
                        }
                    }
                }
            }
            .padding(12)
            .background {
                shell.fill(LinearGradient(colors: [Color(red: 0.20, green: 0.21, blue: 0.27),
                                                   Color(red: 0.065, green: 0.064, blue: 0.105)],
                                          startPoint: .top, endPoint: .bottom))
                    .overlay(shell.strokeBorder(connected ? edge : .secondary, lineWidth: 1.25))
                    .shadow(color: .black.opacity(0.22), radius: 4, y: 3)
                    .shadow(color: connected ? edge.opacity(0.26) : .clear, radius: 11)
            }
            Text(source.displayName).font(.system(size: 14, weight: .semibold, design: .rounded)).padding(.top, 5)
            Text(mode ?? (connected ? "Connected" : "Not connected"))
                .font(.caption).foregroundStyle(.secondary).lineLimit(1)
        }.frame(width: 130).accessibilityElement(children: .ignore)
            .accessibilityLabel(source.displayName)
            .accessibilityValue(mode ?? (connected ? "Connected" : "Not connected"))
    }

    private func keyInk(connected: Bool, accent: ScimitarKit.RGBColor?) -> Color {
        guard connected else { return .white.opacity(contrast == .increased ? 1 : 0.76) }
        guard let accent else { return .black.opacity(0.88) }
        func linear(_ channel: UInt8) -> Double {
            let value = Double(channel) / 255
            return value <= 0.04045 ? value / 12.92 : pow((value + 0.055) / 1.055, 2.4)
        }
        let luminance = 0.2126 * linear(accent.red) + 0.7152 * linear(accent.green) + 0.0722 * linear(accent.blue)
        return luminance > 0.179 ? .black : .white
    }

    private func plateFill(connected: Bool, accent: ScimitarKit.RGBColor?) -> Color {
        guard connected else { return Color.white.opacity(0.15) }
        guard let accent else { return Color(red: 0.969, green: 0.965, blue: 0.984) }
        return Color(red: Double(accent.red) / 255, green: Double(accent.green) / 255, blue: Double(accent.blue) / 255)
    }
}
