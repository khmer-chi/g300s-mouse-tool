// One row per physical button: name, location, action picker, keyboard editor.

import SwiftUI
import G300sCore

struct ButtonRow: View {
    let index: Int
    @EnvironmentObject var model: AppModel

    private var profile: Int { model.selectedProfile }
    private var current: ButtonBinding { model.binding(profile: profile, button: index) }
    private var original: ButtonBinding { model.originalBinding(profile: profile, button: index) }
    private var changed: Bool { model.isChanged(profile: profile, button: index) }
    private var selected: Bool { model.selectedButton == index }

    private var kindBinding: Binding<ActionKind> {
        Binding(
            get: { ActionKind(current) },
            set: { kind in
                model.stopRecording()
                model.set(profile: profile, button: index, to: kind.binding(current: current, original: original))
                model.selectedButton = index
            })
    }

    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(ButtonInfo.titles[index]).font(.headline)
                Text(ButtonInfo.locations[index]).font(.caption).foregroundStyle(.secondary)
                if changed {
                    Text(L10n.tr("row.changed", KeyNames.describe(original)))
                        .font(.caption)
                        .foregroundStyle(.orange)
                }
            }
            .frame(width: 170, alignment: .leading)

            Picker(L10n.tr("row.action"), selection: kindBinding) {
                ForEach(Array(ActionKind.groups.enumerated()), id: \.offset) { gi, group in
                    if gi > 0 { Divider() }
                    ForEach(group, id: \.0) { kind, title in
                        Text(title).tag(kind)
                    }
                }
                if ActionKind(current) == .custom || ActionKind(original) == .custom {
                    Divider()
                    Text(L10n.tr("row.custom", original.humanDescription)).tag(ActionKind.custom)
                }
            }
            .labelsHidden()
            .frame(width: 170)

            if ActionKind(current) == .keyboard {
                KeyboardEditor(index: index)
            }

            Spacer(minLength: 0)
        }
        .padding(.vertical, 6)
        .padding(.horizontal, 10)
        .background(
            RoundedRectangle(cornerRadius: 6)
                .fill(changed ? Color.orange.opacity(0.12) : Color.clear)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 6)
                .stroke(selected ? Color.accentColor : Color.clear, lineWidth: 1.5)
        )
        .contentShape(Rectangle())
        .onTapGesture { model.selectedButton = index }
    }
}

struct KeyboardEditor: View {
    let index: Int
    @EnvironmentObject var model: AppModel

    private var profile: Int { model.selectedProfile }
    private var current: ButtonBinding { model.binding(profile: profile, button: index) }
    private var recording: Bool { model.recordingButton == index }

    private func update(modifier: UInt8? = nil, key: UInt8? = nil) {
        let b = ButtonBinding(code: 0, modifier: modifier ?? current.modifier, key: key ?? current.key)
        // An empty combo would be "disabled"; keep at least one modifier or key.
        guard b.modifier != 0 || b.key != 0 else { NSSound.beep(); return }
        model.set(profile: profile, button: index, to: b)
    }

    var body: some View {
        HStack(spacing: 6) {
            ForEach(Modifiers.all, id: \.symbol) { m in
                let on = current.modifier & (m.left | m.right) != 0
                Toggle(isOn: Binding(
                    get: { on },
                    set: { v in
                        let mod = v ? (current.modifier | m.left) : (current.modifier & ~(m.left | m.right))
                        update(modifier: mod)
                    })
                ) {
                    Text(m.symbol).frame(minWidth: 14)
                }
                .toggleStyle(.button)
                .help(m.name)
            }

            Picker(L10n.tr("keyEditor.key"), selection: Binding(
                get: { current.key },
                set: { update(key: $0) })
            ) {
                Text(L10n.tr("keyEditor.modifiersOnly")).tag(UInt8(0))
                Divider()
                ForEach(HIDKeys.keyTable, id: \.usage) { k in
                    Text(KeyNames.display(k.usage)).tag(k.usage)
                }
                if current.key != 0 && !HIDKeys.keyTable.contains(where: { $0.usage == current.key }) {
                    Text(KeyNames.display(current.key)).tag(current.key)
                }
            }
            .labelsHidden()
            .frame(width: 120)

            Button {
                model.selectedButton = index
                model.toggleRecording(button: index)
            } label: {
                Label(recording ? L10n.tr("keyEditor.recording") : L10n.tr("keyEditor.record"), systemImage: recording ? "record.circle.fill" : "record.circle")
                    .foregroundStyle(recording ? Color.red : Color.primary)
            }
            .fixedSize()
            .help(recording ? L10n.tr("keyEditor.recordingHelp") : L10n.tr("keyEditor.recordHelp"))
        }
    }
}
