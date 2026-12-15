import AppKit
import ScimitarKit
import SwiftUI

/// The setup guide keeps vendor approval, profile installation and a real button test
/// visible as separate steps. It never treats a software-generated press as proof. — GPT-6.1 Sol
@MainActor
public struct AgenticMouseSetupView: View {
    @ObservedObject var state: AgenticMouseControlState
    @State private var step = 1
    @State private var targetProfile = ""
    @State private var mouse: MouseSource = .corsair
    private var setup: AgenticMouseSetupSnapshot { state.snapshot.setup }
    private let reference: AgenticMouseSetupReference
    @State private var agentRequest: AgenticMouseSetupHandoff.PreparedRequest?
    @State private var requestUnavailable = false

    init(state: AgenticMouseControlState, initialStep: Int = 1, initialMouse: MouseSource = .corsair,
         reference: AgenticMouseSetupReference = .init()) {
        self.state = state
        self.reference = reference
        _step = State(initialValue: initialStep)
        _mouse = State(initialValue: initialMouse)
    }

    public var body: some View {
        VStack(spacing: 0) {
            HStack {
                Image(systemName: "computermouse.fill").font(.title2).foregroundStyle(.tint).accessibilityHidden(true)
                Text("Set Up Your Mouse").font(.system(.title2, design: .rounded).bold())
                Spacer()
                Button("Ask Agent") {
                    if let request = AgenticMouseSetupHandoff.request(snapshot: state.snapshot) {
                        agentRequest = .init(text: request)
                    } else { requestUnavailable = true }
                }
            }.padding(.horizontal, 22).padding(.top, 10)
            Picker("Setup step", selection: $step) {
                Text("1. Access").tag(1)
                Text("2. Mouse").tag(2)
                Text("3. Profile").tag(3)
                Text("4. Test").tag(4)
                Text("5. Apps").tag(5)
            }.pickerStyle(.segmented).labelsHidden()
                .padding(.horizontal, 22).padding(.top, 14)
            Form {
                Section {
                    Text("Connect your side buttons, keep your existing mappings, then check the HUD.")
                        .foregroundStyle(.secondary)
                }
                switch step {
                case 1: accessSection
                case 2: mouseSection
                case 3: profileSection
                case 4: testSection
                default: appsSection
                }
                if let message = state.setupMessage {
                    Section { Text(message).textSelection(.enabled).fixedSize(horizontal: false, vertical: true) }
                }
            }.formStyle(.grouped).scrollContentBackground(.hidden)
                .frame(maxWidth: .infinity, minHeight: 0, maxHeight: .infinity)
                .id(step) // Each page owns its Form's scroll and disclosure state. — GPT-6.1 Sol
            HStack {
                Button("Back") { step -= 1 }.disabled(step == 1)
                Spacer()
                Button(step == 5 ? "Done" : "Next") {
                    if step < 5 { step += 1 }
                    else { state.setupVisible = false; state.setupTestSource = nil }
                }.keyboardShortcut(.defaultAction)
            }.padding(.horizontal, 22).padding(.bottom, 16)
        }.frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        // Present the prepared value itself: a separate Boolean can show the
        // first sheet before SwiftUI observes the newly assigned request.
        .sheet(item: $agentRequest) { prepared in
            AgenticMouseSetupHandoffView(request: prepared.text, agent: AgenticMouseSetupHandoff.availableAgent())
        }
        .alert("Setup references are missing", isPresented: $requestUnavailable) {
            Button("OK", role: .cancel) {}
        } message: { Text("Reinstall the complete signed app, then try Ask Agent again.") }
        .onAppear { targetProfile = setup.selectedProfile ?? setup.profiles.first ?? ""; state.onCheckSetup() }
        .onChange(of: setup.selectedProfile) { value in targetProfile = value ?? setup.profiles.first ?? "" }
        .onChange(of: setup.profiles) { values in
            if !values.contains(targetProfile) { targetProfile = setup.selectedProfile ?? values.first ?? "" }
        }
    }

    private var accessSection: some View {
        Section("1. Karabiner & Access") {
            guideTopic("Start here: Downloads and setup order")
            Text(setup.blockingIssue ?? "Karabiner ready").fontWeight(.semibold)
            Text(setup.guidance).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            HStack {
                Button("Karabiner-Elements", action: state.onOpenKarabiner)
                Button("Login Items & Extensions", action: state.onOpenDriverSettings)
                Button("Check again", action: state.onCheckSetup).disabled(state.setupBusy)
            }
            readinessRow("Karabiner installed", ready: setup.karabinerInstalled)
            readinessRow("Background services running", ready: setup.backgroundReady)
            readinessRow("Karabiner access allowed", ready: setup.accessGranted)
            readinessRow("Karabiner driver approved", ready: setup.driverApproved)
            readinessRow("Karabiner driver connected", ready: setup.driverReady)
            readinessRow("Karabiner keyboard ready", ready: setup.keyboardReady)
            Text("In System Settings → General → Login Items & Extensions, allow Karabiner's background activity. Under Driver Extensions, enable .Karabiner-VirtualHIDDevice-Manager.")
                .foregroundStyle(.secondary)
            Text("In Privacy & Security → Input Monitoring, allow the Karabiner entry requested by its setup window. In Accessibility, allow Karabiner if requested and Agentic Mouse. Grant these approvals yourself, then return here and check again.")
                .foregroundStyle(.secondary)
            if setup.connection == .missing {
                Link("Download Karabiner-Elements", destination: URL(string: "https://karabiner-elements.pqrs.org/")!)
            }
            HStack {
                Label(state.snapshot.accessibilityGranted ? "Agentic Mouse Accessibility is on" : "Allow Agentic Mouse Accessibility",
                      systemImage: state.snapshot.accessibilityGranted ? "checkmark.circle" : "exclamationmark.triangle")
                Spacer()
                if !state.snapshot.accessibilityGranted { Button("Open Settings", action: state.onAccessibility) }
            }
        }
    }

    private var mouseSection: some View {
        Section("2. Mouse Prerequisites") {
            Picker("Mouse", selection: $mouse) {
                Text("Corsair Scimitar").tag(MouseSource.corsair)
                Text("Razer Naga Left-Handed").tag(MouseSource.razer)
            }
            if mouse == .corsair {
                readinessRow("iCUE installed", ready: state.snapshot.icueInstalled)
                readinessRow("iCUE driver registered", ready: setup.corsairDriverInstalled)
                readinessRow("iCUE driver approved", ready: setup.corsairDriverApproved)
                readinessRow("iCUE button keyboard present", ready: state.snapshot.corsairButtonTransportReady)
                if setup.corsairDriverAwaitingApproval {
                    Text("Approve iCUE Virtual Device in System Settings → General → Login Items & Extensions → Driver Extensions.")
                        .foregroundStyle(.orange)
                }
                Text("Install and open iCUE. Allow its background activity under Login Items & Extensions, then enable the separate iCUE Virtual Device entry under Driver Extensions. Follow iCUE's access notices in Input Monitoring or Accessibility if shown. Approval and lighting alone do not prove its button keyboard is connected.")
                    .foregroundStyle(.secondary)
                if !state.snapshot.icueInstalled {
                    Link("Download iCUE", destination: URL(string: "https://www.corsair.com/uk/en/s/downloads")!)
                }
                if state.snapshot.corsairConnected && !state.snapshot.corsairButtonTransportReady {
                    Label("iCUE Virtual Device is missing", systemImage: "exclamationmark.triangle.fill")
                        .foregroundStyle(.orange)
                    Text("The Corsair receiver is connected, but iCUE cannot send its button keys. Open iCUE and follow its Virtual Device repair notice. Lighting can still work during this failure.")
                    Button("iCUE", action: state.onOpenICUE)
                }
                Text("Turn Device Memory Mode off and use one iCUE software profile. Set side buttons 1–9 to Keypad 1–9, 10 to Keypad 0, 11 to Keypad −, and 12 to Keypad +. Set the top DPI button to F19. Keep wheel click as middle click.")
                Text("Turn off Retain Original Key Output and Imitate Holding Key. Verify each button's down and up events in Karabiner-EventViewer before enabling these rules.")
                    .foregroundStyle(.secondary)
                Text("In Karabiner → Devices, enable Modify events for the iCUE Virtual Keyboard and the exact Corsair pointing interface used by the adapter. Keep unrelated devices unchanged.")
                    .foregroundStyle(.secondary)
                guideTopic("Corsair: Software profile")
                guideTopic("Corsair lighting: Optional SDK")
            } else {
                Text("No Razer driver is required for the supported onboard transports. Complete Karabiner's driver, background and access steps above, then connect the mouse.")
                    .foregroundStyle(.secondary)
                Text("Use the supported Naga Left-Handed onboard profile: side buttons emit 1–9, 0, hyphen and equal sign. Top controls emit F21/F22. Verify down and up events in Karabiner-EventViewer.")
                Text("If these keys match, continue to Profile and Test. If they differ, use Windows setup below to change the saved keys once.")
                    .foregroundStyle(.secondary)
                guideTopic("Razer: Windows setup")
                Text("Other Naga models can use different events. Do not enable a broader device match to make them work.")
                    .foregroundStyle(.secondary)
                Text("In Karabiner → Devices, enable Modify events for the supported Naga's keyboard and pointing interfaces. Keep unrelated devices unchanged.")
                    .foregroundStyle(.secondary)
            }
            Text("The rules match only the supported exact-device adapters. Other mice and keyboards keep their mappings.")
                .font(.callout).foregroundStyle(.secondary)
        }
    }

    private var profileSection: some View {
        Section("3. Profile & Rules") {
            if setup.profiles.isEmpty {
                Text("Open Karabiner and create a profile first.").foregroundStyle(.secondary)
            } else {
                Picker("Profile", selection: $targetProfile) {
                    ForEach(setup.profiles, id: \.self) { name in
                        Text(name == setup.selectedProfile ? "\(name) (selected)" : name).tag(name)
                    }
                }
                if targetProfile != setup.selectedProfile {
                    Button("Select profile") { state.onSelectProfile(targetProfile) }
                        .disabled(state.setupBusy || targetProfile.isEmpty)
                } else {
                    Text(setup.rulesCurrent ? "Complete rules installed" : "Complete rules need adding or updating")
                        .foregroundStyle(.secondary)
                    Button(setup.rulesCurrent ? "Review rules…" : "Add rules…", action: state.onInstallRules)
                        .disabled(state.setupBusy || !setup.configurationReadable)
                }
                Text("The next notice reviews the change before saving. A backup is kept; other mappings, devices and profiles stay unchanged.")
                    .font(.callout).foregroundStyle(.secondary)
            }
        }
    }

    private var testSection: some View {
        Section("4. Test a Side Button") {
            if state.setupTestPassed == mouse {
                Label("Button received and HUD shown", systemImage: "checkmark.circle.fill").foregroundStyle(.green)
                Text("Confirm the visible HUD has the correct labels. Other button actions still need checking in their apps.")
                    .foregroundStyle(.secondary)
            } else if state.setupTestSource == mouse {
                Text("Tap \(mouse.displayName) \(PhysicalCell.defaultMapToggle(for: mouse).printedSide(on: mouse)!) now.")
                    .fontWeight(.semibold)
                Text("Waiting for the real button to open its HUD. If nothing appears, check the selected profile, exact device and button events in Karabiner.")
                    .foregroundStyle(.secondary)
                Button("Cancel test") { state.setupTestSource = nil }
            } else {
                Text("Start the check, then tap \(mouse.displayName) \(PhysicalCell.defaultMapToggle(for: mouse).printedSide(on: mouse)!). The app must receive the button and show its HUD.")
                Button("Start button test") { state.onBeginButtonTest(mouse) }
                    .disabled(setup.blockingIssue != nil || !state.snapshot.sessionReady || !state.snapshot.accessibilityGranted
                        || (mouse == .corsair ? !state.snapshot.corsairConnected || !state.snapshot.corsairButtonTransportReady : !state.snapshot.razerConnected))
            }
        }
    }

    @ViewBuilder
    private var appsSection: some View {
        Section("5. Apps & controls") {
            Text("Check the current mappings, then set up the optional apps you use. A working button test does not prove an external app is ready.")
                .foregroundStyle(.secondary)
            Picker("Mouse", selection: $mouse) {
                Text("Corsair Scimitar").tag(MouseSource.corsair)
                Text("Razer Naga Left-Handed").tag(MouseSource.razer)
            }
            if let source = reference.map?.sources[mouse.rawValue] {
                DisclosureGroup("Current mode maps") {
                    ForEach(source.modes.keys.sorted(), id: \.self) { key in
                        if let mode = source.modes[key] {
                            modeReference(mode, source: source)
                        }
                    }
                }
                DisclosureGroup("Default mappings by frontmost app") {
                    ForEach(source.defaults.keys.sorted(), id: \.self) { key in
                        if let mode = source.defaults[key] {
                            DisclosureGroup(AppSpecificTarget(rawValue: key)?.displayName ?? key) { controlReference(mode, source: source) }
                        }
                    }
                }
            } else {
                Text("Current mappings are missing from this app. Reinstall the complete signed app before relying on this reference.")
                    .foregroundStyle(.orange)
            }
            if let url = Bundle.main.url(forResource: "AgenticMouseVSCodeBridge", withExtension: "vsix") {
                Button("Show included VS Code extension…") {
                    NSWorkspace.shared.activateFileViewerSelecting([url])
                }
            }
        }
        ForEach(reference.topics.filter { !$0.title.hasPrefix("Razer:") && !$0.title.hasPrefix("Corsair:") && !$0.title.hasPrefix("Corsair lighting:") && !$0.title.hasPrefix("Start here:") }) { topic in
            Section { DisclosureGroup(topic.title) { topicText(topic) } }
        }
    }

    private func modeReference(_ mode: AgenticMouseSetupReference.Map.Mode,
                               source: AgenticMouseSetupReference.Map.Source) -> some View {
        DisclosureGroup(mode.title) { controlReference(mode, source: source) }
    }

    private func controlReference(_ mode: AgenticMouseSetupReference.Map.Mode,
                                  source: AgenticMouseSetupReference.Map.Source) -> some View {
        ForEach(mode.controls) { control in
            VStack(alignment: .leading, spacing: 3) {
                Text("\(mouse.displayName) \(control.printed) · \(control.title)")
                if let next = control.next, let destination = source.modes[next] {
                    Text("Opens \(destination.title)").foregroundStyle(.secondary)
                }
                if let wheel = control.wheel {
                    Text("Wheel up: \(wheel.up ?? "No action")\nWheel down: \(wheel.down ?? "No action")")
                        .font(.callout).foregroundStyle(.secondary)
                }
                if let keypad = control.keypad {
                    if !keypad.cycle.isEmpty { Text("Tap cycle: \(keypad.cycle.joined(separator: " · "))").font(.callout) }
                    if let caption = keypad.holdCaption { Text(caption).font(.callout) }
                    else if let digit = keypad.digit { Text("Hold: \(digit)").font(.callout) }
                }
            }.padding(.vertical, 3).textSelection(.enabled)
        }
    }

    @ViewBuilder
    private func guideTopic(_ title: String) -> some View {
        if let topic = reference.topics.first(where: { $0.title == title }) {
            DisclosureGroup(title) { topicText(topic) }
        }
    }

    private func topicText(_ topic: AgenticMouseSetupReference.Topic) -> some View {
        ForEach(topic.paragraphs, id: \.self) { paragraph in
            Text(.init(paragraph)).fixedSize(horizontal: false, vertical: true)
                .textSelection(.enabled).padding(.vertical, 3)
        }
    }

    private func readinessRow(_ title: String, ready: Bool?) -> some View {
        HStack {
            Text(title)
            Spacer()
            Text(ready.map { $0 ? "Yes" : "No" } ?? "Not checked")
                .foregroundStyle(ready == true ? Color.secondary : Color.orange)
        }.font(.callout)
    }
}
