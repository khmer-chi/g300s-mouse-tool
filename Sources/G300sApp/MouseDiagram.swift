// Optional top-down mouse picture with clickable button hotspots.
// Looks for mouse-top.webp + mouse-top-hotspots.json in the app bundle's
// Resources (copied by scripts/build-app.sh), or in Assets/art when run from
// the repo. If either is missing the app simply shows the button list only.

import AppKit
import SwiftUI
import G300sCore

struct MouseArt {
    let image: NSImage
    /// Button index -> normalized point (0...1, origin top-left).
    let hotspots: [Int: CGPoint]

    static let shared: MouseArt? = load()

    private static func candidateURL(_ name: String, _ ext: String) -> URL? {
        if let u = Bundle.main.url(forResource: name, withExtension: ext) { return u }
        let local = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
            .appendingPathComponent("Assets/art/\(name).\(ext)")
        return FileManager.default.fileExists(atPath: local.path) ? local : nil
    }

    private static func load() -> MouseArt? {
        guard let imgURL = candidateURL("mouse-top", "webp"),
              let image = NSImage(contentsOf: imgURL),
              let jsonURL = candidateURL("mouse-top-hotspots", "json"),
              let data = try? Data(contentsOf: jsonURL),
              let json = try? JSONSerialization.jsonObject(with: data)
        else { return nil }
        let spots = parseHotspots(json)
        return spots.isEmpty ? nil : MouseArt(image: image, hotspots: spots)
    }

    /// Accepts several shapes:
    ///   {"left": {"x":0.3,"y":0.2}, ...}   {"left": [0.3, 0.2], ...}
    ///   {"buttons"|"hotspots": <either of the above>}
    ///   [{"button"|"name"|"id": "left", "x":0.3, "y":0.2}, ...]
    static func parseHotspots(_ json: Any) -> [Int: CGPoint] {
        var out: [Int: CGPoint] = [:]
        func point(_ v: Any) -> CGPoint? {
            if let d = v as? [String: Any], let x = num(d["x"]), let y = num(d["y"]) { return CGPoint(x: x, y: y) }
            if let a = v as? [Any], a.count >= 2, let x = num(a[0]), let y = num(a[1]) { return CGPoint(x: x, y: y) }
            return nil
        }
        func num(_ v: Any?) -> Double? {
            if let n = v as? NSNumber { return n.doubleValue }
            if let s = v as? String { return Double(s) }
            return nil
        }
        func add(_ name: String, _ p: CGPoint?) {
            guard let p, let i = G300s.buttonIndex(named: name),
                  (0...1).contains(p.x), (0...1).contains(p.y) else { return }
            out[i] = p
        }
        if let d = json as? [String: Any] {
            for key in ["buttons", "hotspots"] {
                if let inner = d[key] { return parseHotspots(inner) }
            }
            for (k, v) in d { add(k, point(v)) }
        } else if let arr = json as? [[String: Any]] {
            for item in arr {
                let name = (item["button"] ?? item["name"] ?? item["id"]) as? String
                if let name { add(name, point(item)) }
            }
        }
        return out
    }
}

struct MouseDiagramView: View {
    let art: MouseArt
    @EnvironmentObject var model: AppModel

    var body: some View {
        Image(nsImage: art.image)
            .resizable()
            .aspectRatio(contentMode: .fit)
            .overlay {
                GeometryReader { geo in
                    ForEach(art.hotspots.keys.sorted(), id: \.self) { i in
                        let p = art.hotspots[i]!
                        hotspot(i)
                            .position(x: p.x * geo.size.width, y: p.y * geo.size.height)
                    }
                }
            }
            .accessibilityLabel(L10n.tr("diagram.accessibility"))
    }

    private func hotspot(_ i: Int) -> some View {
        let selected = model.selectedButton == i
        let changed = model.isChanged(profile: model.selectedProfile, button: i)
        return Button {
            model.selectedButton = i
        } label: {
            Text(ButtonInfo.shortTitles[i])
                .font(.caption.weight(.semibold))
                .padding(.horizontal, 6)
                .padding(.vertical, 2)
                .background(
                    Capsule().fill(selected ? Color.accentColor : (changed ? Color.orange : Color(nsColor: .windowBackgroundColor)))
                )
                .overlay(Capsule().stroke(Color.secondary.opacity(0.6), lineWidth: 0.5))
                .foregroundStyle(selected || changed ? Color.white : Color.primary)
                .shadow(radius: 1)
        }
        .buttonStyle(.plain)
        .help(L10n.tr("diagram.help", ButtonInfo.titles[i], ButtonInfo.locations[i]))
    }
}
