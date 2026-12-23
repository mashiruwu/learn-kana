// App Store artwork and the app icon: vector shapes and text around a photo of the real app.
// Built by compose.sh, which adds the app's own NoriMascot drawing.
import AppKit
import SwiftUI

struct Content: Decodable {
    struct Chips: Decodable { let streak: String; let sound: String; let correct: String; let learned: String }
    let locale: String
    let headlines: [String: [String]]
    let chips: Chips
}

extension Color {
    init(hex: UInt32) {
        self.init(.sRGB, red: Double(hex >> 16 & 255) / 255, green: Double(hex >> 8 & 255) / 255, blue: Double(hex & 255) / 255)
    }
    static let ink = Color(hex: 0x14141A)
    static let brand = Color(hex: 0x3E55D6)
    static let brandLight = Color(hex: 0x6F82EC)
    static let mint = Color(hex: 0xCFF5DF)
    static let mintDeep = Color(hex: 0xA9E8C0)
    static let lavender = Color(hex: 0xE6E9FF)
    static let sakura = Color(hex: 0xFFDCE5)
    static let sakuraDeep = Color(hex: 0xFFC4D3)
    static let butter = Color(hex: 0xFFE67A)
    static let butterDeep = Color(hex: 0xF5D34D)
    static let night = Color(hex: 0x1F2550)
    static let nightCard = Color(hex: 0x323A78)
    static let success = Color(hex: 0x2FA75B)
    static let warning = Color(hex: 0xE67E17)
}

/// Only what the mascot needs from the app's design tokens.
enum LingraphDesign {
    enum Colors { static let primary = Color.brand }
    enum Illustration {
        static let rice = Color.white
        static let nori = Color(hex: 0x1E2B2A)
    }
}

extension Font {
    static func lg(_ size: CGFloat, _ weight: Font.Weight = .heavy) -> Font { .system(size: size, weight: weight, design: .rounded) }
}

struct Phone: View {
    let screen: NSImage
    let width: CGFloat
    var body: some View {
        let bezel = width * 0.026
        let radius = width * 0.155
        Image(nsImage: screen).resizable().interpolation(.high).aspectRatio(contentMode: .fit)
            .frame(width: width - bezel * 2)
            .clipShape(RoundedRectangle(cornerRadius: radius - bezel, style: .continuous))
            .overlay(alignment: .top) { Capsule().fill(.black).frame(width: width * 0.29, height: width * 0.085).padding(.top, width * 0.032) }
            .padding(bezel)
            .background(Color.ink, in: RoundedRectangle(cornerRadius: radius, style: .continuous))
            .shadow(color: .ink.opacity(0.22), radius: 26, y: 14)
    }
}

struct BackCard: View {
    let color: Color
    let size: CGSize
    let angle: Double
    var body: some View {
        RoundedRectangle(cornerRadius: 44, style: .continuous).fill(color)
            .frame(width: size.width, height: size.height).rotationEffect(.degrees(angle))
    }
}

struct Sticker<Inner: View>: View {
    @ViewBuilder let inner: () -> Inner
    var body: some View {
        inner()
            .padding(12)
            .background(.white, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            .shadow(color: .ink.opacity(0.14), radius: 10, y: 6)
    }
}

struct KanaTile: View {
    let kana: String
    let caption: String
    let tint: Color
    var body: some View {
        Sticker {
            VStack(spacing: 2) {
                Text(verbatim: kana).font(.lg(34, .semibold)).foregroundStyle(Color.ink).frame(width: 58, height: 52)
                    .background(tint, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                Text(verbatim: caption).font(.lg(15, .heavy)).foregroundStyle(Color.ink)
            }
        }
    }
}

struct Chip: View {
    let text: String
    var filled = true
    var body: some View {
        Text(verbatim: text).font(.lg(17, .heavy))
            .foregroundStyle(filled ? .white : Color.brand)
            .padding(.horizontal, 16).padding(.vertical, 9)
            .background(filled ? Color.brand : .white, in: Capsule())
            .shadow(color: .ink.opacity(0.14), radius: 8, y: 4)
    }
}

struct Flame: View {
    var body: some View {
        Canvas { context, size in
            let w = size.width, h = size.height
            var outer = Path()
            outer.move(to: CGPoint(x: w * 0.5, y: 0))
            outer.addCurve(to: CGPoint(x: w * 0.5, y: h), control1: CGPoint(x: w * 1.15, y: h * 0.45), control2: CGPoint(x: w * 1.05, y: h))
            outer.addCurve(to: CGPoint(x: w * 0.5, y: 0), control1: CGPoint(x: -w * 0.05, y: h), control2: CGPoint(x: -w * 0.15, y: h * 0.45))
            context.fill(outer, with: .color(.warning))
            var inner = Path()
            inner.move(to: CGPoint(x: w * 0.5, y: h * 0.42))
            inner.addCurve(to: CGPoint(x: w * 0.5, y: h), control1: CGPoint(x: w * 0.85, y: h * 0.7), control2: CGPoint(x: w * 0.8, y: h))
            inner.addCurve(to: CGPoint(x: w * 0.5, y: h * 0.42), control1: CGPoint(x: w * 0.2, y: h), control2: CGPoint(x: w * 0.15, y: h * 0.7))
            context.fill(inner, with: .color(.butter))
        }
    }
}

struct CheckBadge: View {
    var body: some View {
        ZStack {
            Circle().fill(Color.success)
            Path { p in p.move(to: CGPoint(x: 15, y: 27)); p.addLine(to: CGPoint(x: 23, y: 35)); p.addLine(to: CGPoint(x: 37, y: 18)) }
                .stroke(.white, style: StrokeStyle(lineWidth: 5.5, lineCap: .round, lineJoin: .round)).frame(width: 52, height: 52)
        }
        .frame(width: 52, height: 52).shadow(color: .ink.opacity(0.18), radius: 8, y: 4)
    }
}

struct SpeakerBadge: View {
    var body: some View {
        Image(systemName: "speaker.wave.2.fill").font(.system(size: 24, weight: .bold)).foregroundStyle(.white)
            .frame(width: 56, height: 56).background(Color.brand, in: Circle())
            .shadow(color: .ink.opacity(0.18), radius: 8, y: 4)
    }
}

struct Theme {
    let background: Color, left: Color, right: Color
    var title = Color.ink
    static let shots: [(name: String, theme: Theme)] = [
        ("trace", Theme(background: .brand, left: .brandLight, right: .sakura, title: .white)),
        ("today", Theme(background: .lavender, left: .sakuraDeep, right: .mint)),
        ("intro", Theme(background: .sakura, left: .sakuraDeep, right: .lavender)),
        ("quiz", Theme(background: .mint, left: .mintDeep, right: .butter)),
        ("chart", Theme(background: .butter, left: .butterDeep, right: .mint)),
        ("today-dark", Theme(background: .night, left: .nightCard, right: .brand, title: .white)),
    ]
}

struct Artwork: View {
    let shot: String
    let theme: Theme
    let content: Content
    let screen: NSImage

    private var headline: [String] { content.headlines[shot] ?? [] }

    /// One size for every line: the largest at which the longest line fits.
    private var headlineSize: CGFloat {
        let system = NSFont.systemFont(ofSize: 100, weight: .black)
        let font = system.fontDescriptor.withDesign(.rounded).flatMap { NSFont(descriptor: $0, size: 100) } ?? system
        let longest = headline.map { ($0 as NSString).size(withAttributes: [.font: font]).width }.max() ?? 1
        return min(44, 388 / longest * 100)
    }

    var header: some View {
        ZStack(alignment: .top) {
            VStack(spacing: -2) {
                ForEach(headline, id: \.self) { Text($0).font(.lg(headlineSize, .black)).lineLimit(1).fixedSize() }
            }
            .foregroundStyle(theme.title).frame(width: 440).padding(.top, 60)
            drawings
        }
        .frame(width: 440, height: 336, alignment: .top)
    }

    @ViewBuilder private var drawings: some View {
        let c = content.chips
        switch shot {
        case "intro":
            KanaTile(kana: "ね", caption: "ne", tint: .lavender).rotationEffect(.degrees(-9)).offset(x: -154, y: 200)
            SpeakerBadge().rotationEffect(.degrees(8)).offset(x: 160, y: 214)
            NoriMascot(mood: .greeting, animated: false).frame(width: 170, height: 170).offset(y: 166)
        case "trace":
            KanaTile(kana: "ね", caption: "1 · 2", tint: .mint).rotationEffect(.degrees(-9)).offset(x: -154, y: 200)
            CheckBadge().offset(x: 157, y: 220)
            NoriMascot(mood: .greeting, animated: false).frame(width: 170, height: 170).offset(y: 166)
        case "quiz":
            KanaTile(kana: "ぬ", caption: c.correct, tint: .sakura).rotationEffect(.degrees(-9)).offset(x: -154, y: 196)
            KanaTile(kana: "め", caption: "me", tint: .lavender).rotationEffect(.degrees(8)).offset(x: 156, y: 200)
            CheckBadge().offset(x: -110, y: 268)
            NoriMascot(mood: .thinking, animated: false).frame(width: 170, height: 170).offset(y: 166)
        case "chart":
            Chip(text: c.learned).rotationEffect(.degrees(-7)).offset(x: -130, y: 214)
            KanaTile(kana: "ア", caption: "a", tint: .mint).rotationEffect(.degrees(8)).offset(x: 156, y: 196)
            NoriMascot(mood: .celebrating, animated: false).frame(width: 170, height: 170).offset(y: 166)
        case "today-dark":
            ForEach([CGPoint(x: -100, y: 170), CGPoint(x: 120, y: 180), CGPoint(x: 175, y: 250), CGPoint(x: -185, y: 270), CGPoint(x: 90, y: 270)], id: \.x) {
                Circle().fill(.white.opacity(0.8)).frame(width: 7).offset(x: $0.x, y: $0.y)
            }
            KanaTile(kana: "つ", caption: "tsu", tint: Color(hex: 0x2A2F5C)).rotationEffect(.degrees(-8)).offset(x: -150, y: 204)
            NoriMascot(mood: .greeting, animated: false).frame(width: 170, height: 170).offset(y: 166)
        default:
            Sticker {
                HStack(spacing: 6) { Flame().frame(width: 18, height: 22); Text(verbatim: c.streak).font(.lg(18, .heavy)).foregroundStyle(Color.ink) }
            }
            .rotationEffect(.degrees(-8)).offset(x: -148, y: 214)
            KanaTile(kana: "あ", caption: "a", tint: .sakura).rotationEffect(.degrees(8)).offset(x: 156, y: 196)
            NoriMascot(mood: .greeting, animated: false).frame(width: 180, height: 180).offset(y: 160)
        }
    }

    var body: some View {
        let size = CGSize(width: 440, height: 956)
        ZStack(alignment: .top) {
            theme.background
            BackCard(color: theme.left, size: CGSize(width: 330, height: 430), angle: -16).offset(x: -size.width * 0.43, y: 323)
            BackCard(color: theme.right, size: CGSize(width: 320, height: 420), angle: 17).offset(x: size.width * 0.44, y: 450)
            Phone(screen: screen, width: 348).offset(y: 336)
            header
        }
        .frame(width: size.width, height: size.height).clipped()
        .environment(\.locale, Locale(identifier: content.locale))
        .environment(\.colorScheme, .light)
    }
}

struct Tablet: View {
    let screen: NSImage
    let width: CGFloat
    var body: some View {
        Image(nsImage: screen).resizable().interpolation(.high).aspectRatio(contentMode: .fit)
            .frame(width: width - 40)
            .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
            .padding(20)
            .background(Color.ink, in: RoundedRectangle(cornerRadius: 44, style: .continuous))
            .shadow(color: .ink.opacity(0.22), radius: 34, y: 18)
    }
}

/// The same artwork on an iPad 13" canvas.
struct TabletArtwork: View {
    let artwork: Artwork

    var body: some View {
        let size = CGSize(width: 1032, height: 1376)
        ZStack(alignment: .top) {
            artwork.theme.background
            BackCard(color: artwork.theme.left, size: CGSize(width: 620, height: 760), angle: -16).offset(x: -size.width * 0.42, y: 500)
            BackCard(color: artwork.theme.right, size: CGSize(width: 600, height: 740), angle: 17).offset(x: size.width * 0.43, y: 700)
            Tablet(screen: artwork.screen, width: 800).offset(y: 520)
            artwork.header.scaleEffect(1.55, anchor: .top)
        }
        .frame(width: size.width, height: size.height).clipped()
        .environment(\.locale, Locale(identifier: artwork.content.locale))
        .environment(\.colorScheme, .light)
    }
}

/// The app icon: an indigo field, two back cards, a paper card with あ, Nori peeking in.
struct AppIcon: View {
    enum Variant { case light, dark, tinted }
    let variant: Variant

    var body: some View {
        let background: Color = switch variant {
        case .light: .brand
        case .dark: Color(hex: 0x101114)
        case .tinted: .black
        }
        ZStack {
            background
            BackCard(color: variant == .tinted ? Color(white: 0.35) : .sakura, size: CGSize(width: 520, height: 620), angle: -12).offset(x: -110, y: 10)
            BackCard(color: variant == .tinted ? Color(white: 0.5) : .mint, size: CGSize(width: 520, height: 620), angle: 10).offset(x: 110, y: 0)
            RoundedRectangle(cornerRadius: 88, style: .continuous)
                .fill(variant == .tinted ? Color(white: 0.92) : variant == .dark ? Color(hex: 0x24252B) : .white)
                .frame(width: 540, height: 640)
                .shadow(color: .black.opacity(0.18), radius: 30, y: 16)
                .overlay(
                    Text(verbatim: "あ").font(.system(size: 420, weight: .medium, design: .rounded))
                        .foregroundStyle(variant == .light ? Color.ink : .white)
                        .offset(y: -20)
                )
                .offset(y: -30)
            NoriMascot(mood: .greeting, animated: false).frame(width: 380, height: 380).offset(x: 250, y: 270)
        }
        .frame(width: 1024, height: 1024)
        .clipped()
    }
}

@main
struct Compose {
    @MainActor static func write(_ view: some View, scale: CGFloat, to path: String) throws {
        let renderer = ImageRenderer(content: view)
        renderer.scale = scale
        renderer.isOpaque = true // App Store rejects transparency.
        guard let image = renderer.cgImage,
              let png = NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:]) else { throw CocoaError(.fileWriteUnknown) }
        let url = URL(fileURLWithPath: path)
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try png.write(to: url)
        print("\(path) \(image.width)x\(image.height)")
    }

    @MainActor static func main() throws {
        let arguments = CommandLine.arguments // content.json, screens dir | "icon", out dir
        if arguments[2] == "icon" {
            try write(AppIcon(variant: .light), scale: 1, to: "\(arguments[3])/AppIcon.png")
            try write(AppIcon(variant: .dark), scale: 1, to: "\(arguments[3])/AppIcon-dark.png")
            try write(AppIcon(variant: .tinted), scale: 1, to: "\(arguments[3])/AppIcon-tinted.png")
            return
        }
        let all = try JSONDecoder().decode([String: Content].self, from: Data(contentsOf: URL(fileURLWithPath: arguments[1])))
        for (language, content) in all.sorted(by: { $0.key < $1.key }) {
            for (index, item) in Theme.shots.enumerated() {
                let photo = "\(arguments[2])/\(language)-\(item.name).png"
                guard let screen = NSImage(contentsOfFile: photo) else { print("missing \(photo)"); continue }
                let artwork = Artwork(shot: item.name, theme: item.theme, content: content, screen: screen)
                let path = "\(arguments[3])/\(language)/\(index + 1)-\(item.name).png"
                if screen.size.width / screen.size.height > 0.7 { // iPad photo: 2064 x 2752
                    try write(TabletArtwork(artwork: artwork), scale: 2, to: path)
                } else {
                    try write(artwork, scale: 3, to: path)
                }
            }
        }
    }
}
