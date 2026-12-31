import ScimitarKit
import SwiftUI

/// One library supplies the control window, the practice pad and the live HUD.
/// The pad has no command sender. Only the registered shapes are saved.
@MainActor
struct WandGestureSection: View {
    @State private var showing = false
    @State private var library = WandGestureLibrary.load(from: .standard)

    var body: some View {
        Section {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Current app gestures").fontWeight(.medium)
                    Text(summary).font(.callout).foregroundStyle(.secondary)
                }
                Spacer()
                Button("Edit gestures…") { showing = true }
                    .help("Choose an app, record a gesture and try it without sending a command.")
            }
        } header: {
            MouseSectionHeading(title: "Magic Wand", icon: "wand.and.stars")
        }
        .sheet(isPresented: $showing) { WandGestureEditor(library: $library) }
    }

    private var summary: String {
        guard let library else { return "Saved gestures couldn’t be read. Gestures are off." }
        let active = library.items.filter(\.enabled)
        if active.count == 1, let item = active.first, let action = item.action {
            return item.app.displayName + " · " + item.axis.title + " · " + action.title
        }
        return active.isEmpty ? "No gestures on" : "\(active.count) gestures on"
    }
}

@MainActor
struct WandGestureEditor: View {
    @Binding var library: WandGestureLibrary?
    @Environment(\.dismiss) private var dismiss
    @State private var draft: WandGestureBinding
    @State private var deleted: WandGestureLibrary?
    @State private var error = false
    @State private var restoring = false
    @State private var editing = false
    @State private var recording = false
    @State private var result = ""
    @State private var drawing = [CGPoint]()
    @State private var detector = WandAppGestureRecognizer()
    @State private var count = 0

    init(library: Binding<WandGestureLibrary?>) {
        _library = library
        _draft = State(initialValue: library.wrappedValue?.items.first ?? .init())
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Current app gestures", systemImage: "wand.and.stars").font(.title3.bold())
            Text("Hold the mouse and left buttons together. Move out and back, then keep moving to repeat. Let go of either button to stop.")
                .fixedSize(horizontal: false, vertical: true)
            Divider()
            if let library {
                HStack(alignment: .top, spacing: 14) {
                    sidebar(library).frame(width: 174)
                    Divider()
                    details(library)
                }
            } else {
                Text("Your gestures couldn’t be read. Restore the default to replace the saved list.")
                Button("Restore default…") { restoring = true }
                    .confirmationDialog("Replace saved gestures with the default?", isPresented: $restoring) {
                        Button("Replace saved gestures", role: .destructive) { restore(.init()) }
                    }
                Spacer()
            }
            Divider()
            HStack {
                if error { Label("Couldn’t save changes", systemImage: "exclamationmark.triangle").foregroundStyle(.orange) }
                else { Text("Turn all gestures on or off in Wand Receiver → Debug.").foregroundStyle(.secondary).font(.callout) }
                Spacer()
                Button(editing ? "Cancel" : "Done") { dismiss() }.keyboardShortcut(.cancelAction)
            }
        }.padding(18).frame(width: 588, height: 524)
    }

    private func sidebar(_ library: WandGestureLibrary) -> some View {
        VStack(spacing: 7) {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 3) {
                    ForEach(library.items) { item in
                        Button { select(item) } label: {
                            HStack(spacing: 8) {
                                Image(systemName: symbol(item.axis)).frame(width: 17)
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(item.app.displayName + (item.enabled ? "" : " · Off")).font(.caption)
                                    Text(item.action?.title ?? "").lineLimit(2)
                                }
                                Spacer(minLength: 0)
                            }.padding(8).contentShape(Rectangle())
                        }.buttonStyle(.plain)
                            .background(draft.id == item.id ? Color.accentColor.opacity(0.17) : .clear,
                                        in: RoundedRectangle(cornerRadius: 7))
                            .foregroundStyle(item.enabled ? .primary : .secondary)
                            .help(item.axis.title + " · " + item.app.displayName)
                            .accessibilityValue(item.axis.title)
                    }
                }
            }
            HStack {
                Button { add(in: library) } label: { Image(systemName: "plus") }
                    .help("Add a gesture").accessibilityLabel("Add a gesture")
                Button {
                    let next = WandGestureLibrary(items: library.items.filter { $0.id != draft.id })
                    if save(next) { deleted = library; select(next.items.first ?? .init()) }
                } label: { Image(systemName: "minus") }
                    .disabled(!library.items.contains { $0.id == draft.id })
                    .help("Remove the selected gesture").accessibilityLabel("Remove gesture")
                if let deleted { Button("Undo") { restore(deleted) } }
                Spacer()
            }
        }
    }

    private func details(_ library: WandGestureLibrary) -> some View {
        VStack(alignment: .leading, spacing: 9) {
            HStack {
                Button(recording ? "Cancel recording" : "Record gesture") {
                    clear(); recording.toggle()
                }.help("Draw out and back in the pad to choose one of four directions.")
                Spacer()
                Toggle("Enabled", isOn: $draft.enabled).toggleStyle(.switch)
                    .help("Use this gesture in the selected app when you save.")
            }
            pad
            Text(result.isEmpty ? (recording ? "Draw out and back to record the direction." :
                "Drag out and back here to try it. No commands are sent.") : result)
                .foregroundStyle(.secondary).font(.callout).lineLimit(2).frame(height: 32, alignment: .topLeading)
            Picker("Stroke length", selection: $draft.length) {
                ForEach(WandStrokeLength.allCases, id: \.self) { Text($0.rawValue.capitalized).tag($0) }
            }.pickerStyle(.segmented).help("How far to move on each stroke. Short needs less wrist movement.")
            Picker("App", selection: $draft.app) {
                ForEach(AppSpecificTarget.allCases.filter { !WandGestureAction.actions(for: $0).isEmpty }, id: \.self) {
                    Text($0.displayName).tag($0)
                }
            }.onChange(of: draft.app) { app in
                let choices = WandGestureAction.actions(for: app)
                if draft.action == nil { draft.actionID = choices.first?.id ?? "" }
            }
            Picker("Gesture", selection: $draft.axis) {
                ForEach(WandGestureAxis.allCases, id: \.self) { axis in
                    Label(axis.title, systemImage: symbol(axis)).tag(axis)
                }
            }
            Picker("Command", selection: $draft.actionID) {
                ForEach(WandGestureAction.actions(for: draft.app)) { Text($0.title).tag($0.id) }
            }
            HStack {
                if let existing = draft.conflict(in: library.items) {
                    Text("Already used for \(existing.action?.title ?? "another command"). Pick a different direction.")
                        .foregroundStyle(.orange).font(.callout)
                } else if draft.action?.cyclesSpeed == true {
                    Text("Both directions cycle forward.").font(.callout).foregroundStyle(.secondary)
                }
                Spacer()
                Button("Save") {
                    var items = library.items
                    if let i = items.firstIndex(where: { $0.id == draft.id }) { items[i] = draft }
                    else { items.append(draft) }
                    if save(.init(items: items)) { result = "Saved"; recording = false; editing = false }
                }.keyboardShortcut(.defaultAction)
                    .disabled(draft.conflict(in: library.items) != nil || draft.action == nil || recording || library.items.contains(draft))
            }
        }.onChange(of: draft) { next in
            editing = !library.items.contains(next)
            if result == "Saved" { result = "" }
        }.onChange(of: draft.length) { _ in clear() }
            .onChange(of: draft.actionID) { _ in clear() }
    }

    private var pad: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 11).fill(.quaternary)
            if drawing.isEmpty {
                if recording {
                    Image(systemName: "pencil.tip").font(.largeTitle).foregroundStyle(.secondary)
                } else {
                    HStack(spacing: 12) {
                        Image(systemName: symbol(draft.axis)).font(.system(size: 18 + draft.length.degrees * 2))
                        Text("Try here").fontWeight(.medium)
                    }.foregroundStyle(.secondary)
                }
            }
            Path { path in path.addLines(drawing) }.stroke(Color.accentColor, style: .init(lineWidth: 3, lineCap: .round, lineJoin: .round))
        }
        .frame(height: 104).clipShape(RoundedRectangle(cornerRadius: 11)).contentShape(Rectangle())
        .gesture(DragGesture(minimumDistance: 0).onChanged { value in
            if drawing.isEmpty { count = 0; result = ""; detector.reset() }
            if drawing.count >= 256 { drawing.removeFirst(64) }
            drawing.append(value.location)
            let point = WandAngularOffset(x: value.location.x / 3.5, y: value.location.y / 3.5)
            var sample = draft
            sample.enabled = true
            let choices = recording ? WandGestureAxis.allCases.map { axis in
                var candidate = sample; candidate.axis = axis; return candidate
            } : [sample]
            if let match = detector.move(to: point, at: value.time.timeIntervalSinceReferenceDate, bindings: choices) {
                if recording {
                    draft.axis = match.axis
                    result = "Recorded · " + draft.axis.title
                    recording = false
                } else {
                    count += 1
                    result = "Practice · \(draft.action?.title ?? "") ×\(count)"
                }
            }
        }.onEnded { _ in
            if result.isEmpty { result = "Try a longer stroke, then come back along the same line." }
            drawing.removeAll()
        })
        .accessibilityLabel("Practice pad. You can also choose a direction from Gesture.")
        .help("Move back and forth across the pad with a mouse or the Wand. Nothing will run.")
    }

    private func save(_ next: WandGestureLibrary) -> Bool {
        error = !next.save(to: .standard)
        if !error { library = next; deleted = nil }
        return !error
    }

    private func restore(_ next: WandGestureLibrary) {
        if save(next) { select(next.items.first ?? .init()) }
    }

    private func add(in library: WandGestureLibrary) {
        var item = WandGestureBinding(app: draft.app, actionID: draft.actionID)
        item.axis = WandGestureAxis.allCases.first { axis in
            !library.items.contains { $0.app == item.app && $0.axis == axis }
        } ?? .horizontal
        select(item)
    }

    private func select(_ item: WandGestureBinding) {
        draft = item
        recording = false
        clear()
    }
    private func clear() { drawing.removeAll(); result = ""; detector.reset(); count = 0 }

    private func symbol(_ axis: WandGestureAxis) -> String {
        switch axis {
        case .horizontal: return "arrow.left.and.right"
        case .vertical: return "arrow.up.and.down"
        case .rising: return "arrow.up.right.and.arrow.down.left"
        case .falling: return "arrow.up.left.and.arrow.down.right"
        }
    }
}
