import SwiftUI
import G300sCore
import G300sHID

struct ContentView: View {
    @EnvironmentObject var model: AppModel
    @State private var confirmApply = false

    var body: some View {
        VStack(spacing: 0) {
            StatusBar()
            Divider()
            Group {
                switch model.connection {
                case .connected:
                    if model.edited.count == G300s.profileCount {
                        EditorView(confirmApply: $confirmApply)
                    } else {
                        ProgressView().frame(maxWidth: .infinity, maxHeight: .infinity)
                    }
                case .loading:
                    ProgressView(L10n.tr("status.loading")).frame(maxWidth: .infinity, maxHeight: .infinity)
                case .noPermission:
                    PermissionView()
                case .notFound(let msg):
                    MessageView(symbol: "computermouse", title: L10n.tr("notFound.title"), text: msg + "\n" + L10n.tr("notFound.hint"))
                case .exclusive:
                    MessageView(symbol: "lock", title: L10n.tr("status.exclusive"), text: L10n.tr("exclusive.text"))
                case .error(let msg):
                    MessageView(symbol: "exclamationmark.triangle", title: L10n.tr("status.readFailed"), text: msg)
                }
            }
        }
        .alert(L10n.tr("confirm.title"), isPresented: $confirmApply) {
            Button(L10n.tr("confirm.write")) { Task { await model.apply() } }
            Button(L10n.tr("common.cancel"), role: .cancel) {}
        } message: {
            Text(model.changeSummary())
        }
        .task { await model.refresh() }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            // Coming back from System Settings after granting permission.
            if model.connection == .noPermission { Task { await model.refresh() } }
        }
    }
}

// MARK: - Status bar

struct StatusBar: View {
    @EnvironmentObject var model: AppModel

    private var info: (String, Color, String) {
        switch model.connection {
        case .loading: return ("hourglass", .secondary, L10n.tr("status.loading"))
        case .connected(let name): return ("checkmark.circle.fill", .green, L10n.tr("status.connected", name))
        case .notFound: return ("xmark.circle.fill", .secondary, L10n.tr("status.notFound"))
        case .noPermission: return ("hand.raised.fill", .orange, L10n.tr("status.noPermission"))
        case .exclusive: return ("lock.fill", .orange, L10n.tr("status.exclusive"))
        case .error: return ("exclamationmark.triangle.fill", .red, L10n.tr("status.readFailed"))
        }
    }

    var body: some View {
        HStack {
            Image(systemName: info.0).foregroundStyle(info.1)
            Text(info.2)
            if model.busy { ProgressView().controlSize(.small).padding(.leading, 4) }
            Spacer()
            Button {
                Task { await model.refresh() }
            } label: {
                Label(L10n.tr("refresh"), systemImage: "arrow.clockwise")
            }
            .disabled(model.busy)
            .help(model.hasChanges ? L10n.tr("refresh.helpKeepEdits") : L10n.tr("refresh.help"))
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
    }
}

// MARK: - Not-connected states

struct MessageView: View {
    let symbol: String
    let title: String
    let text: String

    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: symbol).font(.system(size: 40)).foregroundStyle(.secondary)
            Text(title).font(.title2)
            Text(text).multilineTextAlignment(.center).foregroundStyle(.secondary).frame(maxWidth: 460)
        }
        .padding(40)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

struct PermissionView: View {
    @EnvironmentObject var model: AppModel

    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "hand.raised").font(.system(size: 40)).foregroundStyle(.orange)
            Text(L10n.tr("status.noPermission")).font(.title2)
            Text(L10n.tr("permission.body"))
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
                .frame(maxWidth: 480)
            VStack(alignment: .leading, spacing: 6) {
                Text(L10n.tr("permission.step1"))
                Text(L10n.tr("permission.step2"))
                Text(L10n.tr("permission.step3"))
            }
            .frame(maxWidth: 480, alignment: .leading)
            HStack {
                Button(L10n.tr("permission.openSettings")) { model.openInputMonitoringSettings() }
                    .buttonStyle(.borderedProminent)
                Button(L10n.tr("refresh")) { Task { await model.refresh() } }
                Button(L10n.tr("permission.quit")) { NSApp.terminate(nil) }
            }
        }
        .padding(40)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

// MARK: - Editor

struct EditorView: View {
    @EnvironmentObject var model: AppModel
    @Binding var confirmApply: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Picker(L10n.tr("profile.picker"), selection: $model.selectedProfile) {
                ForEach(1...G300s.profileCount, id: \.self) { n in
                    Text(label(n)).tag(n)
                }
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .onChange(of: model.selectedProfile) { _ in model.stopRecording() }

            if let current = model.edited.indices.contains(model.selectedProfile - 1) ? model.edited[model.selectedProfile - 1] : nil {
            ProfileSummary(profile: current)

            if !current.hasPlainLeftClick {
                Label(L10n.tr("profile.noLeftClick"),
                      systemImage: "exclamationmark.octagon.fill")
                    .foregroundStyle(.red)
            }
            }

            HStack(alignment: .top, spacing: 16) {
                if let art = MouseArt.shared {
                    MouseDiagramView(art: art)
                        .frame(width: 200)
                        .frame(maxHeight: .infinity, alignment: .top)
                }
                ScrollViewReader { proxy in
                    ScrollView {
                        VStack(spacing: 2) {
                            ForEach(0..<G300s.buttonCount, id: \.self) { i in
                                ButtonRow(index: i).id(i)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                    .onChange(of: model.selectedButton) { i in
                        if let i { withAnimation { proxy.scrollTo(i, anchor: .center) } }
                    }
                }
            }

            if let b = model.banner { BannerView(banner: b) }

            BottomBar(confirmApply: $confirmApply)
        }
        .padding(16)
    }

    private func label(_ n: Int) -> String {
        var s = L10n.tr("profile.name", n)
        if model.activeProfile == n { s += L10n.tr("profile.activeSuffix") }
        if model.profileHasChanges(n) { s += " •" }
        return s
    }
}

struct ProfileSummary: View {
    let profile: Profile
    @EnvironmentObject var model: AppModel

    static let ledColors: [Color] = [.clear, .red, .green, .yellow, .blue, Color(red: 1, green: 0, blue: 1), .cyan, .white]
    static var ledNames: [String] {
        [L10n.tr("led.0"), L10n.tr("led.1"), L10n.tr("led.2"), L10n.tr("led.3"),
         L10n.tr("led.4"), L10n.tr("led.5"), L10n.tr("led.6"), L10n.tr("led.7")]
    }

    var body: some View {
        HStack(spacing: 20) {
            HStack(spacing: 6) {
                Circle()
                    .fill(Self.ledColors[Int(profile.ledBits)])
                    .overlay(Circle().stroke(Color.secondary, lineWidth: 0.5))
                    .frame(width: 14, height: 14)
                Text(L10n.tr("summary.led", Self.ledNames[Int(profile.ledBits)]))
            }
            Text(L10n.tr("summary.reportRate", profile.reportRateHz.map { "\($0) Hz" } ?? L10n.tr("common.unknown")))
            HStack(spacing: 4) {
                Text(L10n.tr("summary.dpi"))
                ForEach(Array(profile.dpiLevels.enumerated()), id: \.offset) { i, d in
                    if i > 0 { Text("/").foregroundStyle(.secondary) }
                    Text("\(d.dpi)")
                        .fontWeight(d.isDefault ? .bold : .regular)
                        .underline(d.isDefault)
                        .help(d.isDefault ? L10n.tr("summary.dpiDefault") : "")
                }
            }
            Text(L10n.tr("summary.dpiShift", profile.shiftDisabled ? L10n.tr("action.disabled") : "\(profile.shiftDPI)"))
            if model.settingsChanged(profile: profile.number) {
                Text(L10n.tr("summary.fromBackup")).foregroundStyle(.orange)
            }
            Spacer()
            Button(L10n.tr("summary.switch")) { Task { await model.switchToSelectedProfile() } }
                .disabled(model.busy || model.activeProfile == profile.number)
                .help(L10n.tr("summary.switchHelp"))
        }
        .font(.callout)
        .padding(10)
        .background(RoundedRectangle(cornerRadius: 8).fill(Color(nsColor: .controlBackgroundColor)))
    }
}

struct BannerView: View {
    let banner: Banner
    @EnvironmentObject var model: AppModel

    var body: some View {
        let (symbol, color): (String, Color) = {
            switch banner.kind {
            case .success: return ("checkmark.circle.fill", .green)
            case .warning: return ("exclamationmark.triangle.fill", .orange)
            case .error: return ("xmark.octagon.fill", .red)
            case .info: return ("info.circle.fill", .accentColor)
            }
        }()
        HStack(alignment: .top) {
            Image(systemName: symbol).foregroundStyle(color)
            Text(banner.text).textSelection(.enabled).fixedSize(horizontal: false, vertical: true)
            Spacer()
            Button { model.banner = nil } label: { Image(systemName: "xmark") }
                .buttonStyle(.borderless)
        }
        .padding(8)
        .background(RoundedRectangle(cornerRadius: 6).fill(color.opacity(0.1)))
    }
}

struct BottomBar: View {
    @EnvironmentObject var model: AppModel
    @Binding var confirmApply: Bool

    var body: some View {
        VStack(alignment: .trailing, spacing: 6) {
            if !model.guardViolations.isEmpty {
                Text(L10n.tr("bottom.cannotApply", L10n.list(model.guardViolations.map { L10n.tr("profile.name", $0) })))
                    .font(.caption)
                    .foregroundStyle(.red)
            }
            HStack {
                Button(L10n.tr("bottom.export")) { Task { await model.exportBackup() } }
                    .help(L10n.tr("bottom.exportHelp"))
                Button(L10n.tr("bottom.restore")) { model.loadBackup() }
                    .help(L10n.tr("bottom.restoreHelp"))
                Spacer()
                Button(L10n.tr("bottom.revert")) { model.discardChanges() }
                    .disabled(!model.hasChanges)
                    .help(L10n.tr("bottom.revertHelp"))
                Button(L10n.tr("bottom.apply")) { confirmApply = true }
                    .buttonStyle(.borderedProminent)
                    .keyboardShortcut(.defaultAction)
                    .disabled(!model.hasChanges || !model.guardViolations.isEmpty)
            }
            .disabled(model.busy)
        }
    }
}
