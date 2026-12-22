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
                    ProgressView("讀取中…").frame(maxWidth: .infinity, maxHeight: .infinity)
                case .noPermission:
                    PermissionView()
                case .notFound(let msg):
                    MessageView(symbol: "computermouse", title: "找不到滑鼠", text: msg + "\n接上後按「重新整理」。")
                case .exclusive:
                    MessageView(symbol: "lock", title: "滑鼠被其他程式獨佔",
                                text: "常見原因是 Karabiner-Elements 對這隻滑鼠開了 Modify events。請到 Karabiner 的 Devices 分頁暫時取消勾選 G300s，再按「重新整理」。")
                case .error(let msg):
                    MessageView(symbol: "exclamationmark.triangle", title: "讀取失敗", text: msg)
                }
            }
        }
        .alert("寫入滑鼠？", isPresented: $confirmApply) {
            Button("寫入") { Task { await model.apply() } }
            Button("取消", role: .cancel) {}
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
        case .loading: return ("hourglass", .secondary, "讀取中…")
        case .connected(let name): return ("checkmark.circle.fill", .green, "已連線：\(name)")
        case .notFound: return ("xmark.circle.fill", .secondary, "找不到 G300s")
        case .noPermission: return ("hand.raised.fill", .orange, "需要「輸入監控」權限")
        case .exclusive: return ("lock.fill", .orange, "滑鼠被其他程式獨佔")
        case .error: return ("exclamationmark.triangle.fill", .red, "讀取失敗")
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
                Label("重新整理", systemImage: "arrow.clockwise")
            }
            .disabled(model.busy)
            .help(model.hasChanges ? "重新讀取滑鼠；如果滑鼠內容沒變，尚未套用的修改會保留" : "重新讀取滑鼠")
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
            Text("需要「輸入監控」權限").font(.title2)
            Text("G300s 的設定通道和滑鼠的鍵盤介面在同一個 USB 介面上，macOS 規定要有「輸入監控」權限才能讀寫。本 App 不會記錄你的鍵盤或滑鼠輸入。")
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
                .frame(maxWidth: 480)
            VStack(alignment: .leading, spacing: 6) {
                Text("1. 按下面的按鈕打開「系統設定 → 隱私權與安全性 → 輸入監控」")
                Text("2. 把「G300s 設定」的開關打開（沒看到就按「＋」加入這個 App）")
                Text("3. 回到這裡按「重新整理」；若仍無法讀取，請結束 App（⌘Q）再重新打開")
            }
            .frame(maxWidth: 480, alignment: .leading)
            HStack {
                Button("打開系統設定") { model.openInputMonitoringSettings() }
                    .buttonStyle(.borderedProminent)
                Button("重新整理") { Task { await model.refresh() } }
                Button("結束 App") { NSApp.terminate(nil) }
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
            Picker("設定檔", selection: $model.selectedProfile) {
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
                Label("這個設定檔現在沒有任何按鍵是「左鍵」。為了避免寫入後滑鼠無法點擊，必須至少留一顆按鍵設成左鍵才能套用。",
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
        var s = "設定檔 \(n)"
        if model.activeProfile == n { s += "（使用中）" }
        if model.profileHasChanges(n) { s += " •" }
        return s
    }
}

struct ProfileSummary: View {
    let profile: Profile
    @EnvironmentObject var model: AppModel

    static let ledColors: [Color] = [.clear, .red, .green, .yellow, .blue, Color(red: 1, green: 0, blue: 1), .cyan, .white]
    static let ledNames = ["關閉", "紅", "綠", "黃", "藍", "洋紅", "青", "白"]

    var body: some View {
        HStack(spacing: 20) {
            HStack(spacing: 6) {
                Circle()
                    .fill(Self.ledColors[Int(profile.ledBits)])
                    .overlay(Circle().stroke(Color.secondary, lineWidth: 0.5))
                    .frame(width: 14, height: 14)
                Text("LED：\(Self.ledNames[Int(profile.ledBits)])")
            }
            Text("回報率：" + (profile.reportRateHz.map { "\($0) Hz" } ?? "未知"))
            HStack(spacing: 4) {
                Text("DPI：")
                ForEach(Array(profile.dpiLevels.enumerated()), id: \.offset) { i, d in
                    if i > 0 { Text("/").foregroundStyle(.secondary) }
                    Text("\(d.dpi)")
                        .fontWeight(d.isDefault ? .bold : .regular)
                        .underline(d.isDefault)
                        .help(d.isDefault ? "預設檔位" : "")
                }
            }
            Text("DPI Shift：" + (profile.shiftDisabled ? "停用" : "\(profile.shiftDPI)"))
            if model.settingsChanged(profile: profile.number) {
                Text("（備份值，尚未寫入）").foregroundStyle(.orange)
            }
            Spacer()
            Button("切換到此設定檔") { Task { await model.switchToSelectedProfile() } }
                .disabled(model.busy || model.activeProfile == profile.number)
                .help("讓滑鼠立即改用這個設定檔（不會改動內建記憶體）")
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
                Text("無法套用：設定檔 \(model.guardViolations.map(String.init).joined(separator: "、")) 沒有任何按鍵是「左鍵」。請先把某顆按鍵設成左鍵。")
                    .font(.caption)
                    .foregroundStyle(.red)
            }
            HStack {
                Button("匯出備份…") { Task { await model.exportBackup() } }
                    .help("把滑鼠目前的 3 個設定檔存成 JSON")
                Button("從備份還原…") { model.loadBackup() }
                    .help("載入備份檔到編輯畫面，確認後按「套用到滑鼠」才會寫入")
                Spacer()
                Button("還原變更") { model.discardChanges() }
                    .disabled(!model.hasChanges)
                    .help("放棄尚未套用的修改")
                Button("套用到滑鼠") { confirmApply = true }
                    .buttonStyle(.borderedProminent)
                    .keyboardShortcut(.defaultAction)
                    .disabled(!model.hasChanges || !model.guardViolations.isEmpty)
            }
            .disabled(model.busy)
        }
    }
}
