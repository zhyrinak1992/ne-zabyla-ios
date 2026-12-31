import SwiftUI
import UIKit
import AudioToolbox

private struct Palette {
    let paper: Color, shape: Color, ink: Color, accent: Color, button: Color, buttonText: Color
    init(paper: UInt32, shape: UInt32, ink: UInt32, accent: UInt32, button: UInt32, buttonText: UInt32) {
        func color(_ n: UInt32) -> Color {
            Color(red: Double((n >> 16) & 255) / 255, green: Double((n >> 8) & 255) / 255, blue: Double(n & 255) / 255)
        }
        self.paper = color(paper); self.shape = color(shape); self.ink = color(ink)
        self.accent = color(accent); self.button = color(button); self.buttonText = color(buttonText)
    }
}
private extension ReminderIcon {
    var tint: Color {
        switch self {
        case .medicine: return Color(red: 0.30, green: 0.44, blue: 0.34)
        case .work: return Color(red: 0.30, green: 0.43, blue: 0.57)
        case .shopping: return Color(red: 0.55, green: 0.36, blue: 0.18)
        case .phone: return Color(red: 0.49, green: 0.35, blue: 0.57)
        case .money: return Color(red: 0.42, green: 0.46, blue: 0.22)
        case .health: return Color(red: 0.62, green: 0.32, blue: 0.40)
        case .home: return Color(red: 0.52, green: 0.40, blue: 0.30)
        case .gift: return Color(red: 0.61, green: 0.32, blue: 0.49)
        case .car: return Color(red: 0.27, green: 0.45, blue: 0.47)
        case .travel: return Color(red: 0.27, green: 0.40, blue: 0.60)
        case .food: return Color(red: 0.60, green: 0.36, blue: 0.25)
        case .pet: return Color(red: 0.51, green: 0.37, blue: 0.24)
        case .calendar: return Color(red: 0.46, green: 0.36, blue: 0.58)
        case .other: return Color(red: 0.35, green: 0.45, blue: 0.39)
        }
    }
    var tile: Color { tint.opacity(0.13) }
    var warmTint: Color {
        switch self {
        case .medicine, .health, .gift: return Color(red: 156/255, green: 96/255, blue: 78/255)
        case .money, .shopping, .food: return Color(red: 145/255, green: 112/255, blue: 65/255)
        case .home, .pet, .other: return Color(red: 104/255, green: 128/255, blue: 101/255)
        default: return tint
        }
    }
}
private struct ReminderIconTile: View {
    let icon: ReminderIcon
    var size: CGFloat = 38
    @AppStorage("appearance.theme") private var classicTheme: AppearanceTheme = .green
    @AppStorage("appearance.rhythm") private var rhythmEnabled = true
    private var theme: AppearanceTheme { rhythmEnabled ? .rhythm : classicTheme.nonFloral }
    var body: some View {
        Image(systemName: icon.symbol)
            .font(.system(size: size * 0.46, weight: .regular))
            .foregroundStyle(theme.isLinen ? theme.palette.accent : (theme.isWarm ? icon.warmTint : icon.tint))
            .frame(width: size, height: size)
            .background(theme.isLinen ? Color.clear : (theme.isWarm ? icon.warmTint.opacity(0.17) : icon.tile), in: RoundedRectangle(cornerRadius: 11))
            .accessibilityHidden(true)
    }
}
private enum AppearanceTheme: String, CaseIterable, Identifiable {
    case green, blue, pink, lilac, yellow, beige, linen, warmMorning, rhythm
    static var allCases: [AppearanceTheme] { [.linen, .warmMorning] }
    var nonFloral: AppearanceTheme { isWarm ? .warmMorning : .linen }
    var id: String { rawValue }
    var name: String {
        switch self {
        case .green: return "Зелёная"
        case .blue: return "Голубая"
        case .pink: return "Розовая"
        case .lilac: return "Сиреневая"
        case .yellow: return "Жёлтая"
        case .beige: return "Светло-бежевая"
        case .linen: return "Лён"
        case .warmMorning: return "Тёплое утро"
        case .rhythm: return "Уютный ритм"
        }
    }
    var palette: Palette {
        switch self {
        case .green: return Palette(paper: 0xF5F1E7, shape: 0xDCE4D4, ink: 0x273D32, accent: 0x436B57, button: 0x436B57, buttonText: 0xFFFFFF)
        case .blue: return Palette(paper: 0xF1F6FA, shape: 0xD7E7F1, ink: 0x304F68, accent: 0x416888, button: 0x527C9B, buttonText: 0xFFFFFF)
        case .pink: return Palette(paper: 0xFCF2F4, shape: 0xF1D9E1, ink: 0x794658, accent: 0x93506B, button: 0xB4778D, buttonText: 0x351525)
        case .lilac: return Palette(paper: 0xF5F1FA, shape: 0xE5DCF2, ink: 0x594674, accent: 0x715D93, button: 0x8B77AD, buttonText: 0x241735)
        case .yellow: return Palette(paper: 0xFFF8E3, shape: 0xF9E5A0, ink: 0x65491B, accent: 0x8A641D, button: 0xF4D373, buttonText: 0x513A10)
        case .beige: return Palette(paper: 0xF8F0E6, shape: 0xEAD9C6, ink: 0x59473D, accent: 0x8C6F58, button: 0x876952, buttonText: 0xFFFFFF)
        case .linen: return Palette(paper: 0xF5F0E8, shape: 0xDED4C8, ink: 0x423A33, accent: 0x776351, button: 0x786653, buttonText: 0xFFFFFF)
        case .warmMorning: return Palette(paper: 0xF8F1E7, shape: 0xE8DBCB, ink: 0x493A30, accent: 0x91694F, button: 0x9E6347, buttonText: 0xFFFFFF)
        case .rhythm: return Palette(paper: 0xFFF9F2, shape: 0xEAD9CF, ink: 0x41332F, accent: 0x944F3C, button: 0xAD5C47, buttonText: 0xFFFFFF)
        }
    }
    var isLinen: Bool { self == .linen }
    var isWarm: Bool { self == .warmMorning }
    var isRhythm: Bool { self == .rhythm }
    var isModern: Bool { isLinen || isWarm || isRhythm }
    var panel: Color {
        if isRhythm { return Color.white.opacity(0.57) }
        if isWarm { return Color(red: 255/255, green: 253/255, blue: 248/255) }
        return isLinen ? Color(red: 252/255, green: 249/255, blue: 244/255) : .white.opacity(0.91)
    }
    var sage: Color { Color(red: 91/255, green: 115/255, blue: 87/255) }
    var warmCard: Color { Color(red: 241/255, green: 226/255, blue: 208/255) }
    var finishedCard: Color { Color(red: 233/255, green: 237/255, blue: 225/255) }
    var suffix: String { rawValue.prefix(1).uppercased() + String(rawValue.dropFirst()) }
    var iconName: String? { "AppIcon" + suffix }
    var previewName: String { "IconPreview" + suffix }
    var markName: String { self == .green ? "LaunchMark" : "LaunchMark" + suffix }
}

private enum InterfaceFont: String, CaseIterable, Identifiable {
    case standard, elegant, curls, playful, handwritten
    var id: String { rawValue }
    var name: String {
        switch self {
        case .standard: return "Стандартный"
        case .elegant: return "Элегантный курсив"
        case .curls: return "С завитками"
        case .playful: return "Пышный рукописный"
        case .handwritten: return "Как от руки"
        }
    }
    func font(_ style: Font.TextStyle, weight: Font.Weight? = nil) -> Font {
        let size: CGFloat
        switch style {
        case .largeTitle: size = 34
        case .title: size = 28
        case .title2: size = 22
        case .title3: size = 20
        case .headline, .body: size = 17
        case .callout: size = 16
        case .subheadline: size = 15
        case .footnote: size = 13
        case .caption: size = 12
        case .caption2: size = 11
        default: size = 17
        }
        let base: Font
        switch self {
        case .standard: base = .system(style)
        case .elegant: base = .custom("Georgia-Italic", size: size, relativeTo: style)
        case .curls: base = .custom("MarckScript-Regular", size: size + 2, relativeTo: style)
        case .playful: base = .custom("Pacifico-Regular", size: size, relativeTo: style)
        case .handwritten: base = .custom("Neucha", size: size + 1, relativeTo: style)
        }
        if self == .standard, let weight { return base.weight(weight) }
        return base
    }
}
private struct AppearanceSettings: View {
    @AppStorage("appearance.font") private var typeface: InterfaceFont = .standard
    @AppStorage("appearance.theme") private var classicTheme: AppearanceTheme = .green
    @AppStorage("appearance.rhythm") private var rhythmEnabled = true
    @AppStorage("appearance.glow") private var glowEnabled = true
    private var theme: AppearanceTheme { rhythmEnabled ? .rhythm : classicTheme.nonFloral }
    @State private var activeIcon: String? = nil
    @State private var busy = false
    @State private var errorText: String? = nil
    private var palette: Palette { theme.palette }

    var body: some View {
        Form {
            Section("Интерфейс") {
                Toggle("Фон и заставка «Сияние»", isOn: $glowEnabled)
                Text(glowEnabled ? "Розово-бежевое сияние на всех страницах." : "Однотонный фон выбранного оформления.").font(typeface.font(.caption)).foregroundStyle(.secondary)
                Toggle("Уютный ритм", isOn: $rhythmEnabled)
                Text(rhythmEnabled ? "Новый компактный интерфейс. Выключи, чтобы вернуться к привычному оформлению." : "Привычный интерфейс и выбранная тема сохранены.").font(typeface.font(.caption)).foregroundStyle(.secondary)
            }
            Section("Темы привычного интерфейса") {
                ForEach(AppearanceTheme.allCases) { choice in
                    Button { classicTheme = choice; rhythmEnabled = false; glowEnabled = false } label: {
                        HStack(spacing: 14) {
                            Circle().fill(choice.palette.shape).overlay(Circle().strokeBorder(choice.palette.button, lineWidth: 2)).frame(width: 34, height: 34)
                            Text(choice.name).foregroundStyle(palette.ink)
                            Spacer()
                            if classicTheme.nonFloral == choice && !rhythmEnabled { Image(systemName: "checkmark").foregroundStyle(palette.accent) }
                        }
                    }.accessibilityAddTraits(classicTheme.nonFloral == choice && !rhythmEnabled ? .isSelected : [])
                }
            }
            Section("Шрифт") {
                ForEach(InterfaceFont.allCases) { choice in
                    Button { typeface = choice } label: {
                        HStack(spacing: 12) {
                            VStack(alignment: .leading, spacing: 5) {
                                Text(choice.name).font(choice.font(.body, weight: .medium))
                                Text("Мои напоминания · 08:00").font(choice.font(.subheadline)).foregroundStyle(.secondary)
                            }
                            .foregroundStyle(palette.ink)
                            Spacer()
                            if typeface == choice { Image(systemName: "checkmark").foregroundStyle(palette.accent) }
                        }
                    }.accessibilityAddTraits(typeface == choice ? .isSelected : [])
                }
            }
            Section {
                VStack(alignment: .leading, spacing: 9) {
                    Text("Предпросмотр").font(typeface.font(.caption)).foregroundStyle(palette.accent)
                    Text("Мои напоминания").font(typeface.font(.headline)).foregroundStyle(palette.ink)
                    HStack { Image(systemName: "checkmark.circle"); Text("Моё напоминание"); Spacer(); Text("08:00") }
                        .font(typeface.font(.subheadline)).foregroundStyle(palette.ink)
                        .padding(12).background(.white, in: RoundedRectangle(cornerRadius: 12))
                    Text("＋ Добавить").font(typeface.font(.subheadline, weight: .medium))
                        .frame(maxWidth: .infinity).padding(10)
                        .foregroundStyle(palette.buttonText).background(palette.button, in: RoundedRectangle(cornerRadius: 12))
                }.padding(14).background(palette.paper, in: RoundedRectangle(cornerRadius: 16))
            }
            Section {
                Button { changeIcon("AppIconGlow") } label: {
                    HStack(spacing: 14) {
                        Image("IconPreviewGlow").resizable().scaledToFit().frame(width: 44, height: 44).clipShape(RoundedRectangle(cornerRadius: 10))
                        Text("Сияние").foregroundStyle(palette.ink)
                        Spacer()
                        if activeIcon == nil || activeIcon == "AppIconGlow" { Image(systemName: "checkmark").foregroundStyle(palette.accent) }
                    }
                }.disabled(busy || !UIApplication.shared.supportsAlternateIcons)
                    .accessibilityAddTraits(activeIcon == nil || activeIcon == "AppIconGlow" ? .isSelected : [])
                ForEach(AppearanceTheme.allCases) { choice in
                    Button { changeIcon(choice.iconName) } label: {
                        HStack(spacing: 14) {
                            Image(choice.previewName).resizable().scaledToFit().frame(width: 44, height: 44).clipShape(RoundedRectangle(cornerRadius: 10))
                            Text(choice.name).foregroundStyle(palette.ink)
                            Spacer()
                            if activeIcon == choice.iconName { Image(systemName: "checkmark").foregroundStyle(palette.accent) }
                        }
                    }.disabled(busy || !UIApplication.shared.supportsAlternateIcons)
                        .accessibilityAddTraits(activeIcon == choice.iconName ? .isSelected : [])
                }
            } header: {
                Text("Иконка приложения")
            } footer: {
                Text(UIApplication.shared.supportsAlternateIcons ? "Выбирается независимо от темы интерфейса. Нажми «Сияние», чтобы обновить старый значок."  : "На этом устройстве смена иконок недоступна.")
            }
        }
        .scrollContentBackground(.hidden)
        .background { BrandBackground() }
        .tint(palette.accent)
        .font(typeface.font(.body))
        .navigationTitle("Оформление")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(.hidden, for: .navigationBar)
        .onAppear { activeIcon = UIApplication.shared.alternateIconName }
        .alert("Не удалось сменить иконку", isPresented: Binding(get: { errorText != nil }, set: { if !$0 { errorText = nil } })) {
            Button("OK") { errorText = nil }
        } message: { Text(errorText ?? "") }
    }

    private func changeIcon(_ iconName: String?) {
        guard UIApplication.shared.supportsAlternateIcons, !busy, activeIcon != iconName else { return }
        busy = true
        UIApplication.shared.setAlternateIconName(iconName) { error in
            Task { @MainActor in
                busy = false
                activeIcon = UIApplication.shared.alternateIconName
                if let error { errorText = error.localizedDescription }
            }
        }
    }
}

// A single warm gradient shared by every page and form. No floral art.
private struct GlowBackdrop: View {
    var body: some View {
        ZStack {
            LinearGradient(colors: [
                Color(red: 0.88, green: 0.76, blue: 0.77),
                Color(red: 0.99, green: 0.93, blue: 0.89),
                Color(red: 0.99, green: 0.85, blue: 0.76)
            ], startPoint: .topLeading, endPoint: .bottomTrailing)
            RadialGradient(colors: [.white.opacity(0.56), .white.opacity(0)],
                           center: .center, startRadius: 30, endRadius: 420)
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

// One background for the entire app; forms opt out of system list backgrounds.
private struct BrandBackground: View {
    @AppStorage("appearance.theme") private var classicTheme: AppearanceTheme = .linen
    @AppStorage("appearance.rhythm") private var rhythmEnabled = true
    @AppStorage("appearance.glow") private var glowEnabled = true
    private var theme: AppearanceTheme { rhythmEnabled ? .rhythm : classicTheme.nonFloral }
    var body: some View {
        Group {
            if glowEnabled { GlowBackdrop() }
            else if theme.isRhythm {
                LinearGradient(colors: [Color(red: 1, green: 0.90, blue: 0.84), theme.palette.paper, theme.palette.paper], startPoint: .top, endPoint: .bottom)
            } else { theme.palette.paper }
        }.ignoresSafeArea(.container).allowsHitTesting(false)
    }
}
// Continue the system launch artwork without blocking notification handling.
struct BrandedSplashView: View {
    @AppStorage("appearance.theme") private var classicTheme: AppearanceTheme = .linen
    @AppStorage("appearance.glow") private var glowEnabled = true
    private var theme: AppearanceTheme { classicTheme.nonFloral }
    private var palette: Palette { theme.palette }

    var body: some View {
        GeometryReader { geo in
            ZStack {
                if glowEnabled {
                    GlowBackdrop()
                    VStack(spacing: 21) {
                        Image("IconPreviewGlow")
                            .resizable().scaledToFit()
                            .frame(width: min(174, geo.size.width * 0.45), height: min(174, geo.size.width * 0.45))
                            .clipShape(RoundedRectangle(cornerRadius: 40))
                            .shadow(color: Color(red: 0.46, green: 0.30, blue: 0.29).opacity(0.18), radius: 24, x: 0, y: 12)
                            .accessibilityHidden(true)
                        Text("Не забыла?")
                            .font(.system(size: 43, weight: .regular, design: .serif))
                            .foregroundStyle(Color(red: 0.29, green: 0.18, blue: 0.20))
                        Text("Ты живи. Я напомню.")
                            .font(.system(.subheadline, design: .default).weight(.medium))
                            .foregroundStyle(Color(red: 0.40, green: 0.24, blue: 0.24))
                    }.multilineTextAlignment(.center).padding(24).minimumScaleFactor(0.75)
                        .accessibilityElement(children: .combine)
                } else {
                    palette.paper
                    VStack(spacing: 20) {
                        Image(theme.markName).resizable().scaledToFit().frame(width: 132, height: 132).accessibilityHidden(true)
                        Text("Не забыла?").font(.system(size: 39, weight: .regular, design: .serif)).foregroundStyle(palette.ink)
                        Text("Ты живи. Я напомню.").font(.system(.subheadline)).foregroundStyle(palette.accent)
                    }.multilineTextAlignment(.center).padding(24).minimumScaleFactor(0.75)
                        .accessibilityElement(children: .combine)
                }
            }.frame(width: geo.size.width, height: geo.size.height)
        }.ignoresSafeArea()
    }
}
// One consistent, fine outline weight for the six navigation destinations.
// The feather is original app artwork, rather than a font-dependent symbol.
private enum NavigationGlyph: Shape {
    case today, calendar, sections, shopping, thoughts, work, notes, settings

    func path(in rect: CGRect) -> Path {
        var p = Path()
        func move(_ x: CGFloat, _ y: CGFloat) { p.move(to: CGPoint(x: x, y: y)) }
        func line(_ x: CGFloat, _ y: CGFloat) { p.addLine(to: CGPoint(x: x, y: y)) }
        func curve(_ x: CGFloat, _ y: CGFloat, _ x1: CGFloat, _ y1: CGFloat, _ x2: CGFloat, _ y2: CGFloat) {
            p.addCurve(to: CGPoint(x: x, y: y), control1: CGPoint(x: x1, y: y1), control2: CGPoint(x: x2, y: y2))
        }
        switch self {
        case .today:
            move(2.5, 10.1); line(12, 2.8); line(21.5, 10.1)
            move(5, 9.0); line(5, 20.0); curve(6.7, 21.3, 5, 20.9, 5.8, 21.3)
            line(10, 21.3); line(10, 15.0); line(14, 15.0); line(14, 21.3); line(17.3, 21.3)
            curve(19, 20, 18.2, 21.3, 19, 20.9); line(19, 9)
        case .calendar:
            p.addRoundedRect(in: CGRect(x: 3.2, y: 5.4, width: 17.6, height: 15.6),
                             cornerSize: CGSize(width: 2, height: 2))
            move(7.5, 2.8); line(7.5, 7.3)
            move(16.5, 2.8); line(16.5, 7.3)
            move(3.2, 10.0); line(20.8, 10.0)
            for y in [13.7, 17.2] as [CGFloat] {
                for x in [7.3, 12, 16.7] as [CGFloat] {
                    move(x - 0.6, y); line(x + 0.6, y)
                }
            }
        case .sections:
            move(5.1, 7.7); line(5.1, 5.7); curve(6.8, 4.1, 5.1, 4.7, 5.8, 4.1)
            line(11, 4.1); line(13.3, 6.4); line(20.0, 6.4)
            curve(21.7, 8.1, 21, 6.4, 21.7, 7.1); line(21.7, 17.2)
            move(3.0, 8.0); line(8.0, 8.0); line(10.2, 10.2); line(17.8, 10.2)
            curve(19.3, 11.7, 18.8, 10.2, 19.3, 10.7)
            line(19.3, 19.0); curve(17.7, 20.6, 19.3, 20, 18.8, 20.6)
            line(3.8, 20.6); curve(2.2, 19.0, 2.9, 20.6, 2.2, 20)
            line(2.2, 9.0); curve(3.0, 8.0, 2.2, 8.4, 2.5, 8.0); p.closeSubpath()
        case .shopping:
            move(5.2, 7.7); line(18.8, 7.7)
            curve(20.0, 9.0, 19.5, 7.7, 20.0, 8.3); line(20.8, 19.0)
            curve(19.1, 21.1, 21.0, 20.2, 20.1, 21.1)
            line(4.9, 21.1); curve(3.2, 19.0, 3.9, 21.1, 3.0, 20.2)
            line(4.0, 9.0); curve(5.2, 7.7, 4.0, 8.3, 4.5, 7.7); p.closeSubpath()
            move(8.1, 9.6); line(8.1, 6.2)
            curve(12.0, 2.8, 8.1, 4.1, 9.8, 2.8)
            curve(15.9, 6.2, 14.2, 2.8, 15.9, 4.1); line(15.9, 9.6)
        case .thoughts:
            // Rounded quill, a tapered tip and a simple central shaft.
            move(7.0, 18.2)
            curve(6.5, 12.1, 5.5, 16.2, 5.4, 14.0)
            curve(12.7, 4.8, 8.2, 8.8, 10.0, 6.0)
            curve(20.8, 3.0, 15.5, 3.4, 18.8, 2.9)
            curve(19.0, 10.9, 20.9, 5.5, 20.2, 8.4)
            curve(12.8, 17.6, 17.0, 14.3, 15.3, 16.4)
            curve(7.0, 18.2, 10.7, 18.9, 8.8, 19.1); p.closeSubpath()
            move(3.6, 21.2); line(16.9, 7.3)
            move(9.8, 14.8); line(9.3, 10.6)
            move(12.8, 11.5); line(17.0, 11.6)
        case .work:
            p.addRoundedRect(in: CGRect(x: 2.5, y: 7.5, width: 19, height: 13), cornerSize: CGSize(width: 2, height: 2))
            move(8.5, 7.5); line(8.5, 4.5); line(15.5, 4.5); line(15.5, 7.5)
            move(3, 12.5); line(10, 12.5); move(14, 12.5); line(21, 12.5)
            p.addRoundedRect(in: CGRect(x: 10, y: 11.5, width: 4, height: 3), cornerSize: CGSize(width: 0.5, height: 0.5))
        case .notes:
            p.addRoundedRect(in: CGRect(x: 4, y: 2.5, width: 16, height: 19), cornerSize: CGSize(width: 2, height: 2))
            for y in [7.0, 12.0, 17.0] as [CGFloat] { move(8, y); line(16, y) }
        case .settings:
            for (y, x) in [(6.0, 8.0), (12.0, 16.0), (18.0, 10.5)] as [(CGFloat, CGFloat)] {
                move(3.0, y); line(x - 2.0, y)
                move(x + 2.0, y); line(21.0, y)
                p.addEllipse(in: CGRect(x: x - 2.0, y: y - 2.0, width: 4.0, height: 4.0))
            }
        }
        return p.applying(CGAffineTransform(a: rect.width / 24, b: 0, c: 0, d: rect.height / 24, tx: rect.minX, ty: rect.minY))
    }
}

// Dedicated screen: never compete with reminder editor sheets for presentation.
private struct AppSettingsPage: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var store: ReminderStore
    @AppStorage(DailyDelight.preferenceKey) private var dailyDelight = true
    @AppStorage("appearance.font") private var typeface: InterfaceFont = .standard
    @AppStorage("appearance.theme") private var classicTheme: AppearanceTheme = .linen
    @AppStorage("appearance.rhythm") private var rhythmEnabled = true
    private var theme: AppearanceTheme { rhythmEnabled ? .rhythm : classicTheme.nonFloral }
    private var palette: Palette { theme.palette }
    private var ink: Color { palette.ink }
    private var accent: Color { palette.accent }
    private var notificationSettings: some View {
        Section("Уведомления") {
            Group {
                Toggle("Короткие уведомления", isOn: Binding(get: { store.compactNotices }, set: { store.setCompactNotices($0) }))
                Toggle("Отдельно по задачам", isOn: Binding(get: { store.separateTasks }, set: { store.setSeparateTasks($0) }))
                Toggle("Тихая сводка личных дел", isOn: Binding(get: { store.hourlyStackRefresh }, set: { store.setHourlyStackRefresh($0) }))
                if store.hourlyStackRefresh {
                    Picker("Частота личной сводки", selection: Binding(get: { store.personalSummaryInterval }, set: { store.setPersonalSummaryInterval($0) })) {
                        ForEach(SummaryInterval.allCases) { Text($0.label).tag($0) }
                    }
                }
                Toggle("Тихая сводка по работе", isOn: Binding(get: { store.workHourlySummary }, set: { store.setWorkHourlySummary($0) }))
                if store.workHourlySummary {
                    Picker("Частота рабочей сводки", selection: Binding(get: { store.workSummaryInterval }, set: { store.setWorkSummaryInterval($0) })) {
                        ForEach(SummaryInterval.allCases) { Text($0.label).tag($0) }
                    }
                }
            }
            Group {
                if let notice = store.legacyCleanupNotice { Text(notice).font(typeface.font(.footnote)).foregroundStyle(.secondary) }
                NavigationLink { CharacterSettings() } label: { Label("Характер напоминаний", systemImage: "face.smiling") }
                NavigationLink { SoundSettings() } label: { Label("Звук уведомлений", systemImage: "bell") }
                NavigationLink { RetryDefaultsSettings() } label: { Label("Интервал повторов", systemImage: "timer") }
                Button("Разрешить уведомления") { Task { await store.authorizeAndPlan() } }
                Button("Настройки iPhone") {
                    if let url = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(url) }
                }
            }
        }
    }
    var body: some View {
        NavigationStack {
            Form { Section { NavigationLink { AppearanceSettings() } label: { Label("Оформление", systemImage: "paintpalette").foregroundStyle(ink) }; if !store.notebook.notes.isEmpty { NavigationLink { NotebookView().toolbar(.visible, for: .navigationBar).navigationTitle("Сохранённые мысли") } label: { Label("Сохранённые мысли", systemImage: "book.closed") } } }; notificationSettings; Section { Toggle("Маленькие приятности", isOn: $dailyDelight) } footer: { Text("Добрая фраза на главном экране, когда выполнены все запланированные дела на сегодня. Без дополнительных уведомлений.") }; Section("О приложении") { Text("Не забыла?"); Text("Версия " + (Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "—")).foregroundStyle(.secondary) } }.scrollContentBackground(.hidden).background { BrandBackground() }.font(typeface.font(.body)).tint(accent).navigationTitle("Настройки").navigationBarTitleDisplayMode(.inline).toolbar(.visible, for: .navigationBar).toolbarBackground(.hidden, for: .navigationBar).toolbar { ToolbarItem(placement: .confirmationAction) { Button("Готово") { dismiss() } } }
        }
    }
}

struct HomeView: View {
    @AppStorage(DailyDelight.preferenceKey) private var dailyDelight = true
    @AppStorage("appearance.font") private var typeface: InterfaceFont = .standard
    @AppStorage("appearance.theme") private var classicTheme: AppearanceTheme = .green
    @AppStorage("appearance.rhythm") private var rhythmEnabled = true
    private var theme: AppearanceTheme { rhythmEnabled ? .rhythm : classicTheme.nonFloral }
    private var palette: Palette { theme.palette }
    private var paper: Color { palette.paper }
    private var ink: Color { palette.ink }
    private var accent: Color { palette.accent }

    @EnvironmentObject var store: ReminderStore
    @State private var draft: Reminder?
    @State private var dateDraft: CalendarReminderEntry?
    @State private var showAdd = false
    @State private var showSettings = false
    @State private var showShopping = false
    @State private var showCalendar = false
    @State private var showWork = false
    @State private var showNotes = false
    @StateObject private var notesStore = NotesStore()
    @State private var calendarDay = Calendar.current.startOfDay(for: Date())
    // nil follows the real current day, including after midnight.
    @State private var selectedHomeDay: Date? = nil
    @State private var addDate: Date? = nil
    @State private var historyToDelete: HistoryEntry?
    @State private var confirmClearHistory = false
    @State private var historyToRestore: HistoryEntry?
    @State private var archiveToDelete: HistoryEntry?
    @State private var section: ReminderSection = .all
    @State private var showSections = false
    @State private var expandedToday: UUID?
    @State private var notificationFocus: NotificationDestination?
    @State private var workNavigationID = UUID()
    @State private var notificationScrollID = UUID()
    private var currentSection: ReminderSection { showSections ? section : .today }
    var body: some View {
        NavigationStack {
            Group {
                if showNotes {
                    PersonalNotesView(notes: notesStore)
                } else if showWork {
                    WorkPlannerView().id(workNavigationID)
                } else if showShopping {
                    ShoppingListView()
                } else if showCalendar {
                    ReminderCalendarView(selectedDay: $calendarDay, onEdit: { dateDraft = $0 }, onRestore: { historyToRestore = $0 })
                } else {
                    ScrollViewReader { proxy in
                        ScrollView {
                            VStack(alignment: .leading, spacing: theme.isRhythm ? 11 : 14) {
                                Color.clear.frame(height: 0).id("home-day-top")
                                if showSections {
                                    Text("Разделы").font(typeface.font(.title3, weight: .regular)).foregroundStyle(ink)
                                }
                                if let warning = store.warning { Text(warning).font(typeface.font(.footnote)).foregroundStyle(.orange) }
                                TimelineView(.periodic(from: .now, by: 30)) { context in
                                    if let notificationFocus, !showSections {
                                        notificationPage(notificationFocus, now: context.date)
                                    } else if showSections {
                                        dashboard(now: context.date)
                                    } else {
                                        let day = homeDay(now: context.date)
                                        dayHeader(day, now: context.date)
                                        if Calendar.current.isDate(day, inSameDayAs: context.date) {
                                            dashboard(now: context.date)
                                        } else {
                                            browsedDay(day, now: context.date)
                                        }
                                    }
                                }
                            }.padding(.horizontal, theme.isRhythm ? 18 : 22).padding(.vertical, theme.isRhythm ? 5 : 16)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }
                        .simultaneousGesture(DragGesture(minimumDistance: 24).onEnded { value in
                            guard notificationFocus == nil, !showSections, abs(value.translation.width) > 65,
                                  abs(value.translation.width) > abs(value.translation.height) * 1.5 else { return }
                            shiftHomeDay(value.translation.width < 0 ? 1 : -1)
                        })
                        .onChange(of: selectedHomeDay) { _ in
                            proxy.scrollTo("home-day-top", anchor: .top)
                        }
                        .onChange(of: notificationScrollID) { _ in
                            proxy.scrollTo("home-day-top", anchor: .top)
                        }
                    }
                }
            }.safeAreaInset(edge: .top, spacing: 0) {
                if theme.isRhythm { rhythmToolbar }
            }.safeAreaInset(edge: .bottom, spacing: 0) {
                VStack(spacing: 6) {
                    if !theme.isRhythm && !showNotes && !showWork && !showSections && !showShopping && (showCalendar || !isBrowsingPast) {
                        Button {
                            addDate = showCalendar ? calendarDay : selectedHomeDay
                            showAdd = true
                        } label: {
                            Label("Добавить", systemImage: "plus").font(typeface.font(.body, weight: .medium))
                                .frame(maxWidth: .infinity, minHeight: 46).foregroundStyle(palette.buttonText)
                                .background(palette.button, in: RoundedRectangle(cornerRadius: 11))
                        }
                    }
                    Divider().overlay(accent.opacity(0.10))
                    if theme.isRhythm {
                        rhythmNavigation
                    } else {
                    HStack(spacing: 2) {
                        navigationItem("Сегодня", symbol: .today, selected: !showNotes && !showWork && !showSections && !showCalendar && !showShopping) {
                            showNotes = false
                            notesStore.lock()
                            showWork = false
                            showShopping = false
                            showSections = false
                            showCalendar = false
                            resetHomeDay()
                        }
                        navigationItem("Календарь", symbol: .calendar, selected: showCalendar) {
                            notificationFocus = nil
                            showNotes = false
                            notesStore.lock()
                            showWork = false
                            showShopping = false
                            showSections = false
                            showCalendar = true
                        }
                        navigationItem("Разделы", symbol: .sections, selected: showSections && !showShopping) {
                            notificationFocus = nil
                            showNotes = false
                            notesStore.lock()
                            showWork = false
                            showShopping = false
                            showCalendar = false
                            showSections = true
                        }
                        navigationItem("Покупки", symbol: .shopping, selected: showShopping) {
                            notificationFocus = nil
                            showNotes = false
                            notesStore.lock()
                            showWork = false
                            showSections = false
                            showCalendar = false
                            showShopping = true
                        }
                        navigationItem("Работа", symbol: .work, selected: showWork) {
                            notificationFocus = nil
                            showNotes = false
                            notesStore.lock()
                            showSections = false
                            showShopping = false
                            showCalendar = false
                            showWork = true
                        }
                        navigationItem("Заметки", symbol: .notes, selected: showNotes) {
                            notificationFocus = nil
                            showSections = false
                            showShopping = false
                            showCalendar = false
                            showWork = false
                            showNotes = true
                        }
                        navigationItem("Настройки", symbol: .settings, selected: false) {
                            notesStore.lock()
                            showSettings = true
                        }.accessibilityIdentifier("home.settings")
                    }.buttonStyle(.plain)
                    }

                }.padding(.horizontal, 10).padding(.top, 8).padding(.bottom, 4)
                    .background(paper.opacity(0.94))
            }.background { BrandBackground() }.toolbar(.hidden, for: .navigationBar)
        }.font(typeface.font(.body)).preferredColorScheme(.light)
        // The shared request remains pending until this view exists, including a cold launch.
        // Do not discard an unsaved personal editor; navigate once it is closed.
        .task(id: store.notificationNavigation?.id) { handleNotificationNavigation() }
        .onChange(of: showAdd) { _ in handleNotificationNavigation() }
        .onChange(of: draft?.id) { _ in handleNotificationNavigation() }
        .onChange(of: dateDraft?.id) { _ in handleNotificationNavigation() }
        .onChange(of: confirmClearHistory) { _ in handleNotificationNavigation() }
        .onChange(of: historyToDelete?.id) { _ in handleNotificationNavigation() }
        .onChange(of: historyToRestore?.id) { _ in handleNotificationNavigation() }
        .onChange(of: archiveToDelete?.id) { _ in handleNotificationNavigation() }
        .sheet(isPresented: $showAdd) { ReminderEditor(reminder: newReminder()) }
        .alert("Удалить все выполненные?", isPresented: $confirmClearHistory) {
            Button("Удалить все", role: .destructive) { Task { await store.clearCompletedPersonalHistory() } }
            Button("Отмена", role: .cancel) {}
        } message: {
            Text("История выполненных личных напоминаний будет очищена. Активные дела, будущие повторы и рабочий планер сохранятся. Уже отмеченные приёмы лекарств не возобновятся.")
        }
        .alert("Удалить запись из выполненных?", isPresented: Binding(get: { historyToDelete != nil }, set: { if !$0 { historyToDelete = nil } }), presenting: historyToDelete) { entry in
            Button("Удалить", role: .destructive) { store.hideHistory(entry.reminderID, key: entry.key); historyToDelete = nil }
            Button("Отмена", role: .cancel) { historyToDelete = nil }
        } message: { _ in
            Text("Запись исчезнет из истории и календаря. Следующие напоминания не изменятся, удалённое дело не возобновится.")
        }
        .alert("Вернуть напоминание?", isPresented: Binding(get: { historyToRestore != nil }, set: { if !$0 { historyToRestore = nil } }), presenting: historyToRestore) { entry in
            Button("Вернуть") { Task { await store.restoreHistory(entry.reminderID, key: entry.key) }; historyToRestore = nil }
            Button("Отмена", role: .cancel) { historyToRestore = nil }
        } message: { entry in
            Text(entry.medication ? "Отметка о приёме будет отменена. Это не указание принимать лекарство повторно." : "Дело снова станет активным и получит новое уведомление.")
        }
        .alert("Удалить всю историю этого напоминания?", isPresented: Binding(get: { archiveToDelete != nil }, set: { if !$0 { archiveToDelete = nil } }), presenting: archiveToDelete) { entry in
            Button("Удалить всё", role: .destructive) { store.remove(entry.reminderID); archiveToDelete = nil }
            Button("Отмена", role: .cancel) { archiveToDelete = nil }
        } message: { entry in
            Text("Все записи «\(entry.title)» будут удалены безвозвратно.")
        }
        .sheet(item: $draft) { r in ReminderEditor(reminder: r, editing: true) }
        .sheet(item: $dateDraft) { entry in ReminderEditor(reminder: entry.reminder, editing: true, focusDate: entry.due) }
        .fullScreenCover(isPresented: $showSettings) {
            AppSettingsPage().environmentObject(store)
        }
    }
    private func handleNotificationNavigation() {
        guard let request = store.notificationNavigation,
              !showAdd, draft == nil, dateDraft == nil,
              !confirmClearHistory, historyToDelete == nil, historyToRestore == nil, archiveToDelete == nil else { return }
        showSettings = false
        notesStore.lock()
        showNotes = false
        showShopping = false
        showCalendar = false
        showSections = false
        showWork = request.destination == .work
        selectedHomeDay = nil
        expandedToday = nil
        notificationFocus = nil
        switch request.destination {
        case .work:
            // Reset to today's daily planner (including overdue work), even if
            // the Work tab was already displaying a different month.
            workNavigationID = UUID()
        case .settings:
            showSettings = true
        case .personalSummary, .reminder:
            notificationFocus = request.destination
            notificationScrollID = UUID()
        }
        store.consumeNotification(request)
    }

    @ViewBuilder private func notificationPage(_ destination: NotificationDestination, now: Date) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Button { resetHomeDay() } label: {
                Label("К сегодняшним делам", systemImage: "chevron.left")
                    .font(typeface.font(.subheadline)).foregroundStyle(accent)
            }.buttonStyle(.plain)
            switch destination {
            case .personalSummary:
                Text("Невыполненные личные дела").font(typeface.font(.title3, weight: .medium)).foregroundStyle(ink)
                let entries = StackRefreshMode.openEntries(store.reminders, now: now)
                if entries.isEmpty {
                    Text("Всё выполнено или отложено.").foregroundStyle(.secondary)
                }
                ForEach(entries) { entry in
                    reminderCard(entry.reminder, now: now, focusDue: entry.due)
                }
            case .reminder(let id, let due):
                Text("Напоминание").font(typeface.font(.title3, weight: .medium)).foregroundStyle(ink)
                if let entry = NotificationDestination.exactEntry(store.reminders, id: id, due: due, now: now) {
                    if entry.completed {
                        browsedDayRow(entry, now: now)
                    } else {
                        reminderCard(entry.reminder, now: now, focusDue: entry.due)
                    }
                } else {
                    Text("Это уведомление больше неактуально.").foregroundStyle(.secondary)
                }
            default:
                EmptyView()
            }
        }
    }

    private var rhythmToolbar: some View {
        HStack(spacing: 2) {
            HStack(spacing: 5) {
                Image(systemName: "sparkle").font(.system(size: 16, weight: .medium)).foregroundStyle(accent)
                Text("Не забыла?").font(.system(.title3, design: .serif).weight(.medium)).foregroundStyle(ink)
            }.accessibilityElement(children: .combine)
            Spacer(minLength: 4)
            if !showNotes && !showWork && !showShopping && !showCalendar {
                Button {
                    notificationFocus = nil
                    showSections.toggle()
                    if showSections { section = .all }
                } label: {
                    Image(systemName: showSections ? "list.bullet.rectangle.fill" : "list.bullet.rectangle")
                        .font(.system(size: 18)).frame(width: 44, height: 44)
                }.accessibilityLabel(showSections ? "Вернуться к делам" : "Разделы и история")
            }
            Button { notesStore.lock(); showSettings = true } label: {
                Image(systemName: "gearshape").font(.system(size: 18)).frame(width: 44, height: 44).contentShape(Rectangle())
            }.accessibilityLabel("Настройки").accessibilityIdentifier("home.settings")
            if !showNotes && !showWork && !showShopping && !showSections && (showCalendar || !isBrowsingPast) {
                Button { addDate = showCalendar ? calendarDay : selectedHomeDay; showAdd = true } label: {
                    Image(systemName: "plus").font(.system(size: 17, weight: .semibold))
                        .frame(width: 34, height: 34).foregroundStyle(palette.buttonText)
                        .background(palette.button, in: Circle()).frame(width: 44, height: 44)
                }.accessibilityLabel("Добавить напоминание")
            }
        }.buttonStyle(.plain).foregroundStyle(accent)
            .padding(.horizontal, 14)
    }

    private func selectRhythmTab(_ index: Int) {
        notificationFocus = nil
        if index != 4 { notesStore.lock() }
        showNotes = index == 4
        showWork = index == 2
        showShopping = index == 3
        showCalendar = index == 1
        showSections = false
        if index == 0 { resetHomeDay() }
    }

    private var rhythmNavigation: some View {
        HStack(spacing: 3) {
            navigationItem("Дела", symbol: .today, selected: !showNotes && !showWork && !showCalendar && !showShopping) { selectRhythmTab(0) }
            navigationItem("Календарь", symbol: .calendar, selected: showCalendar) { selectRhythmTab(1) }
            navigationItem("Работа", symbol: .work, selected: showWork) { selectRhythmTab(2) }
            navigationItem("Покупки", symbol: .shopping, selected: showShopping) { selectRhythmTab(3) }
            navigationItem("Заметки", symbol: .notes, selected: showNotes) { selectRhythmTab(4) }
        }.buttonStyle(.plain)
    }

    private func navigationItem(_ title: String, symbol: NavigationGlyph, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 4) {
                if theme.isLinen || theme.isRhythm { Capsule().fill(selected ? accent : Color.clear).frame(width: 20, height: 2) }
                symbol.stroke(style: StrokeStyle(lineWidth: selected ? 1.55 : 1.35, lineCap: .round, lineJoin: .round))
                    .frame(width: 20, height: 20)
                    .padding(theme.isRhythm ? 3 : theme.isWarm ? 5 : 0)
                    .background { if (theme.isWarm || theme.isRhythm) && selected { RoundedRectangle(cornerRadius: 9).fill(theme.warmCard) } }
                    .accessibilityHidden(true)
                Text(title).font(typeface.font(.caption2)).lineLimit(1).minimumScaleFactor(0.65)
            }.frame(maxWidth: .infinity, minHeight: 44)
                .contentShape(Rectangle())
                .foregroundStyle(selected ? ink : accent)
        }.accessibilityAddTraits(selected ? .isSelected : [])
    }
    private func homeDay(now: Date = Date()) -> Date {
        Calendar.current.startOfDay(for: selectedHomeDay ?? now)
    }

    private var isBrowsingPast: Bool {
        homeDay() < Calendar.current.startOfDay(for: Date())
    }

    private func resetHomeDay() {
        notificationFocus = nil
        withAnimation(.easeInOut(duration: 0.18)) {
            selectedHomeDay = nil
            expandedToday = nil
        }
    }

    private func shiftHomeDay(_ amount: Int) {
        let c = Calendar.current
        guard let day = ReminderCalendar.shiftDay(homeDay(), by: amount, calendar: c) else { return }
        withAnimation(.easeInOut(duration: 0.18)) {
            selectedHomeDay = c.isDateInToday(day) ? nil : day
            expandedToday = nil
        }
    }

    private func dayHeader(_ day: Date, now: Date) -> some View {
        let c = Calendar.current
        let isToday = c.isDate(day, inSameDayAs: now)
        return VStack(spacing: 4) {
            if theme.isRhythm {
                VStack(alignment: .leading, spacing: 7) {
                    Text(day.formatted(.dateTime.weekday(.wide).day().month(.wide)))
                        .font(typeface.font(.caption, weight: .medium)).foregroundStyle(accent)
                    HStack {
                        Text(isToday ? "Сегодня" : day.formatted(.dateTime.day().month(.wide)))
                            .font(typeface == .standard ? .system(.title, design: .serif) : typeface.font(.title))
                            .foregroundStyle(ink).accessibilityAddTraits(.isHeader)
                        Spacer()
                        ForEach([-1, 1], id: \.self) { direction in
                            Button { shiftHomeDay(direction) } label: {
                                Image(systemName: direction < 0 ? "chevron.left" : "chevron.right")
                                    .font(.system(size: 14, weight: .medium)).frame(width: 44, height: 44)
                            }.accessibilityLabel(direction < 0 ? "Предыдущий день" : "Следующий день")
                        }
                    }.buttonStyle(.plain).foregroundStyle(accent)
                    rhythmWeek(day, now: now)
                }
            } else if theme.isModern {
                VStack(alignment: .leading, spacing: 10) {
                    Text(day.formatted(.dateTime.weekday(.wide).day().month(.wide)).uppercased())
                        .font(typeface.font(.caption, weight: .semibold)).foregroundStyle(accent)
                    HStack(spacing: 5) {
                        Text(isToday ? "Сегодня" : day.formatted(.dateTime.day().month(.wide)))
                            .font(typeface == .standard ? .system(.largeTitle, design: .serif) : typeface.font(.largeTitle))
                            .foregroundStyle(ink).accessibilityAddTraits(.isHeader)
                            .minimumScaleFactor(0.65)
                        Spacer(minLength: 0)
                        ForEach([-1, 1], id: \.self) { direction in
                            Button { shiftHomeDay(direction) } label: {
                                Image(systemName: direction < 0 ? "chevron.left" : "chevron.right")
                                    .font(.system(size: 15, weight: .medium)).frame(width: 44, height: 44)
                                    .background(theme.panel, in: RoundedRectangle(cornerRadius: 9))
                                    .overlay(RoundedRectangle(cornerRadius: 9).strokeBorder(palette.shape, lineWidth: 1))
                            }.accessibilityLabel(direction < 0 ? "Предыдущий день" : "Следующий день")
                        }
                    }.buttonStyle(.plain).foregroundStyle(accent)
                }.frame(maxWidth: .infinity, alignment: .leading)
            } else {
            HStack(spacing: 6) {
                Button { shiftHomeDay(-1) } label: {
                    Image(systemName: "chevron.left").font(.system(size: 17, weight: .medium))
                        .frame(width: 44, height: 44)
                }.accessibilityLabel("Предыдущий день")
                Spacer(minLength: 0)
                Text(day.formatted(.dateTime.weekday(.wide).day().month(.wide).year()))
                    .font(typeface.font(.title3, weight: .regular)).foregroundStyle(ink)
                    .multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)
                Spacer(minLength: 0)
                Button { shiftHomeDay(1) } label: {
                    Image(systemName: "chevron.right").font(.system(size: 17, weight: .medium))
                        .frame(width: 44, height: 44)
                }.accessibilityLabel("Следующий день")
            }.buttonStyle(.plain).foregroundStyle(accent)
            }
            if let holiday = RussianHolidays.name(on: day, calendar: c) {
                Label(holiday, systemImage: "calendar").font(typeface.font(.caption)).foregroundStyle(.red)
                    .multilineTextAlignment(.center)
            } else if RussianHolidays.isTransferredWorkday(day, calendar: c) {
                Text("Рабочая суббота").font(typeface.font(.caption)).foregroundStyle(.secondary)
            }
            if !isToday {
                Button { resetHomeDay() } label: {
                    Label("Вернуться к сегодня", systemImage: "arrow.uturn.backward")
                        .font(typeface.font(.caption)).foregroundStyle(accent)
                        .padding(.vertical, 6).padding(.horizontal, 12)
                        .background(accent.opacity(0.08), in: Capsule())
                }.buttonStyle(.plain)
            }
        }
    }

    private func rhythmWeek(_ selected: Date, now: Date) -> some View {
        var c = Calendar.current
        c.firstWeekday = 2
        let first = c.dateInterval(of: .weekOfYear, for: selected)?.start ?? selected
        let days = (0..<7).compactMap { c.date(byAdding: .day, value: $0, to: first) }
        return HStack(spacing: 4) {
            ForEach(days, id: \.self) { day in
                let current = c.isDate(day, inSameDayAs: selected)
                let entries = ReminderCalendar.dayEntries(WorkPlanner.personal(store.reminders), day: day, calendar: c)
                Button {
                    selectedHomeDay = c.isDate(day, inSameDayAs: now) ? nil : day
                    expandedToday = nil
                } label: {
                    VStack(spacing: 4) {
                        Text(day.formatted(.dateTime.weekday(.abbreviated))).font(typeface.font(.caption2))
                        Text(String(c.component(.day, from: day))).font(typeface.font(.subheadline, weight: .medium))
                        Circle().fill(entries.isEmpty ? Color.clear : current ? palette.buttonText : accent)
                            .frame(width: 4, height: 4)
                    }.frame(maxWidth: .infinity, minHeight: 55)
                        .foregroundStyle(current ? palette.buttonText : ink)
                        .background(current ? palette.button : Color.clear, in: RoundedRectangle(cornerRadius: 12))
                }.buttonStyle(.plain).accessibilityLabel(day.formatted(date: .complete, time: .omitted) + ", дел: \(entries.count)")
                    .accessibilityAddTraits(current ? .isSelected : [])
            }
        }
    }

    private func browsedDay(_ day: Date, now: Date) -> some View {
        let entries = ReminderCalendar.dayEntries(WorkPlanner.personal(store.reminders), day: day)
        let past = day < Calendar.current.startOfDay(for: now)
        return VStack(alignment: .leading, spacing: 10) {
            Text(past ? "Дела за этот день" : "Запланировано").font(typeface.font(.title3, weight: .regular)).foregroundStyle(ink)
            if entries.isEmpty {
                Text("На этот день ничего не запланировано.").font(typeface.font(.subheadline)).foregroundStyle(.secondary)
                    .padding(.vertical, 8)
            }
            ForEach(entries) { entry in
                browsedDayRow(entry, now: now)
            }
        }
    }

    private func browsedDayRow(_ entry: CalendarReminderEntry, now: Date) -> some View {
        let r = entry.reminder
        let icon = r.resolvedIcon
        let mark = r.completed[r.key(entry.due)]
        return HStack(spacing: 7) {
            VStack(spacing: 5) {
                Text(entry.date.formatted(date: .omitted, time: .shortened))
                    .font(typeface.font(.subheadline, weight: .medium)).foregroundStyle(accent)
                    .monospacedDigit().lineLimit(1).minimumScaleFactor(0.7)
                Circle().fill((theme.isLinen ? accent : icon.tint).opacity(0.65)).frame(width: 5, height: 5)
            }.frame(width: 44)
            HStack(spacing: 8) {
                ReminderIconTile(icon: icon, size: 36)
                VStack(alignment: .leading, spacing: 3) {
                    Text(r.title).font(typeface.font(.body, weight: .regular)).foregroundStyle(ink)
                        .strikethrough(entry.completed).fixedSize(horizontal: false, vertical: true)
                    Text(r.repeatCaption).font(typeface.font(.caption)).foregroundStyle(.secondary)
                    if !r.note(on: entry.due).isEmpty {
                        Text(r.note(on: entry.due)).font(typeface.font(.subheadline)).foregroundStyle(accent)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    if let mark {
                        Text("Выполнено · " + mark.formatted(date: .abbreviated, time: .shortened))
                            .font(typeface.font(.caption2)).foregroundStyle(accent)
                    } else {
                        Text(!r.enabled ? "Отключено" : entry.date < now ? "Нет отметки" : "Запланировано")
                            .font(typeface.font(.caption2)).foregroundStyle(.secondary)
                    }
                }.frame(maxWidth: .infinity, alignment: .leading)
                Image(systemName: entry.completed ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 21, weight: .regular))
                    .foregroundStyle(accent.opacity(entry.completed ? 1 : 0.45))
                    .frame(width: 36, height: 44).accessibilityHidden(true)
            }.padding(.leading, 11).padding(.vertical, 10)
                .background(theme.isModern ? theme.panel : Color.white.opacity(0.91), in: RoundedRectangle(cornerRadius: theme.isLinen ? 11 : 17))
                .overlay(alignment: .leading) {
                    Capsule().fill((theme.isLinen ? accent : icon.tint).opacity(theme.isLinen ? 0 : 0.45)).frame(width: 3).padding(.vertical, 12)
                }
        }.accessibilityElement(children: .combine)
            .contentShape(Rectangle())
            .onTapGesture { if !r.archived { dateDraft = entry } }
            .accessibilityAddTraits(.isButton)
    }

    private func sortDate(_ r: Reminder) -> Date { store.activeDue(r) ?? store.nextDue(r) ?? .distantFuture }
    private func newReminder() -> Reminder {
        var r = Reminder()
        if let day = addDate {
            let c = Calendar.current
            r.start = c.isDateInToday(day) ? Date().addingTimeInterval(3600) : (c.date(bySettingHour: 9, minute: 0, second: 0, of: day) ?? day)
            if !c.isDate(r.start, inSameDayAs: day) { r.start = c.date(bySettingHour: 23, minute: 59, second: 0, of: day) ?? day }
        }
        return r
    }
    private func history(_ reminders: [Reminder]) -> [HistoryEntry] {
        reminders.flatMap { r in
            r.visibleCompletions.map { key, mark in HistoryEntry(reminder: r, key: key, mark: mark) }
        }.sorted { $0.mark > $1.mark }
    }
    private func dashboard(now: Date) -> some View {
        let groups = Dictionary(uniqueKeysWithValues: ReminderSection.allCases.map { kind in
            (kind, WorkPlanner.personal(store.reminders).filter { kind.matches($0, now: now) })
        })
        let section = currentSection
        let visible = groups[section] ?? []
        return VStack(alignment: .leading, spacing: theme.isRhythm ? 9 : 16) {
            if showSections {
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)], spacing: 8) {
                    ForEach(ReminderSection.allCases.filter { $0 != .all }) { kind in
                        sectionTile(kind, count: kind == .completed ? (groups[kind] ?? []).reduce(0) { $0 + $1.visibleCompletions.count } : (groups[kind] ?? []).count)
                    }
                }
                sectionTile(.all, count: (groups[.all] ?? []).count)
            }
            if !(theme.isModern && section == .today && !showSections) {
                Text(section.title).font(typeface.font(.title3, weight: .regular)).foregroundStyle(ink)
            }
            if visible.isEmpty {
                Text(section == .today ? "На сегодня пока ничего не запланировано." : section == .completed ? "Пока нет выполненных дел." : "Здесь пока пусто.")
                    .font(typeface.font(.subheadline)).foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading).padding(.vertical, 8)
            } else if section == .completed {
                Button(role: .destructive) { confirmClearHistory = true } label: {
                    HStack {
                        Label("Удалить все выполненные", systemImage: "trash")
                        Spacer()
                        Text(String(history(visible).count)).font(typeface.font(.caption))
                    }.font(typeface.font(.subheadline, weight: .medium))
                        .padding(12).frame(maxWidth: .infinity, alignment: .leading)
                        .background(theme.panel, in: RoundedRectangle(cornerRadius: 12))
                        .foregroundStyle(.red)
                }.buttonStyle(.plain)
                ForEach(history(visible)) { entry in
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Label(entry.title, systemImage: "checkmark.circle.fill")
                                .font(typeface.font(.body, weight: .medium)).foregroundStyle(ink)
                            Spacer()
                            Menu {
                                if entry.canRestore {
                                    Button { historyToRestore = entry } label: { Label("Вернуть в активные", systemImage: "arrow.uturn.backward") }
                                }
                                Button(role: .destructive) { historyToDelete = entry } label: { Label("Удалить из истории", systemImage: "trash") }
                                if entry.reminder.archived {
                                    Button(role: .destructive) { archiveToDelete = entry } label: { Label("Удалить всю историю дела", systemImage: "trash") }
                                }
                            } label: {
                                Image(systemName: "ellipsis").foregroundStyle(accent).frame(width: 44, height: 36)
                            }.accessibilityLabel("Действия с выполненным напоминанием")
                        }
                        Text("Отмечено: " + entry.mark.formatted(date: .abbreviated, time: .shortened))
                            .font(typeface.font(.subheadline)).foregroundStyle(accent)
                        if let due = entry.due {
                            Text("По расписанию: " + due.formatted(date: .abbreviated, time: .shortened))
                                .font(typeface.font(.caption)).foregroundStyle(.secondary)
                        }
                    }.frame(maxWidth: .infinity, alignment: .leading).padding(16)
                        .background(.white, in: RoundedRectangle(cornerRadius: 20))
                }
            } else if section == .today {
                let ordered = visible.sorted { todayTime($0, now: now) < todayTime($1, now: now) }
                if theme.isModern && !showSections {
                    let finished = ordered.filter { todayMark($0, now: now) != nil }
                    let remaining = ordered.filter { todayMark($0, now: now) == nil }
                    if theme.isRhythm {
                        rhythmProgress(completed: finished.count, total: ordered.count)
                    } else if theme.isWarm {
                        warmProgress(completed: finished.count, total: ordered.count)
                    } else {
                    VStack(alignment: .leading, spacing: 9) {
                        HStack {
                            Text("Осталось: \(remaining.count)").font(typeface.font(.headline)).foregroundStyle(ink)
                            Spacer()
                            Text("\(finished.count) из \(ordered.count)").font(typeface.font(.subheadline)).foregroundStyle(accent)
                        }
                        ProgressView(value: Double(finished.count), total: Double(max(1, ordered.count))).tint(accent)
                    }.padding(.bottom, 8)
                    }
                    linenTodayGroup("НАПОМИНАНИЯ", reminders: remaining, now: now)
                    if !finished.isEmpty {
                        linenTodayGroup("ВЫПОЛНЕНО", reminders: finished, now: now)
                    }
                } else {
                    VStack(spacing: 10) {
                        ForEach(ordered) { r in
                            todayRow(r, now: now)
                            if expandedToday == r.id { reminderCard(r, now: now).padding(.leading, 49) }
                        }
                    }
                }
                if !showSections, dailyDelight, let message = DailyDelight.message(for: WorkPlanner.personal(store.reminders), now: now) {
                    HStack(alignment: .top, spacing: 10) {
                        Image(systemName: "sparkles")
                            .font(.system(size: 20)).foregroundStyle(accent)
                            .accessibilityHidden(true)
                        VStack(alignment: .leading, spacing: 4) {
                            Text("На сегодня всё!").font(typeface.font(.body, weight: .medium)).foregroundStyle(ink)
                            Text(message).font(typeface.font(.subheadline)).foregroundStyle(ink.opacity(0.8))
                        }
                        Spacer(minLength: 0)
                    }.padding(.vertical, 12).padding(.horizontal, 12)
                        .background(accent.opacity(0.08), in: RoundedRectangle(cornerRadius: 12))
                        .accessibilityElement(children: .combine)
                }
            } else {
                ForEach(visible.sorted { sortDate($0) < sortDate($1) }) { r in
                    reminderCard(r, now: now)
                }
            }
        }
    }

    private func todayOccurrence(_ r: Reminder, now: Date) -> Date? {
        let c = Calendar.current
        let day = c.startOfDay(for: now)
        guard let tomorrow = c.date(byAdding: .day, value: 1, to: day) else { return nil }
        return r.displayedOccurrences(from: day, through: tomorrow.addingTimeInterval(-1)).first { !(r.hiddenCompletionKeys ?? []).contains(r.key($0)) }
    }

    private func todayMark(_ r: Reminder, now: Date) -> Date? {
        let c = Calendar.current
        let scheduled = todayOccurrence(r, now: now)
        return scheduled.flatMap { r.visibleCompletions[r.key($0)] } ??
            (scheduled == nil ? r.visibleCompletions.values.filter { c.isDate($0, inSameDayAs: now) }.max() : nil)
    }

    private func rhythmProgress(completed: Int, total: Int) -> some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Твой ритм").font(typeface.font(.headline)).foregroundStyle(ink)
                Text("Осталось \(total - completed) · \(completed) из \(total) выполнено")
                    .font(typeface.font(.caption)).foregroundStyle(accent)
            }
            Spacer(minLength: 0)
            ZStack {
                Circle().stroke(palette.shape, lineWidth: 4)
                Circle().trim(from: 0, to: CGFloat(completed) / CGFloat(max(1, total)))
                    .stroke(accent, style: StrokeStyle(lineWidth: 4, lineCap: .round)).rotationEffect(.degrees(-90))
                Text("\(completed)/\(total)").font(.system(.caption2).weight(.medium)).foregroundStyle(ink)
            }.frame(width: 43, height: 43).accessibilityHidden(true)
        }.padding(.horizontal, 12).padding(.vertical, 9)
            .background(theme.warmCard.opacity(0.55), in: RoundedRectangle(cornerRadius: 15))
            .accessibilityElement(children: .combine)
    }

    private func warmProgress(completed: Int, total: Int) -> some View {
        HStack(spacing: 14) {
            VStack(alignment: .leading, spacing: 9) {
                Text("Маленькими шагами").font(typeface.font(.headline)).foregroundStyle(ink)
                Text("\(completed) из \(total) дел выполнено").font(typeface.font(.subheadline)).foregroundStyle(accent)
                ProgressView(value: Double(completed), total: Double(max(1, total))).tint(theme.sage)
            }
            Image(systemName: "sun.max.fill").font(.system(size: 36, weight: .light))
                .foregroundStyle(Color(red: 201/255, green: 146/255, blue: 68/255)).accessibilityHidden(true)
        }.padding(16).background(theme.warmCard, in: RoundedRectangle(cornerRadius: 19))
    }

    private func linenTodayGroup(_ title: String, reminders: [Reminder], now: Date) -> some View {
        VStack(alignment: .leading, spacing: 9) {
            HStack {
                Text(title).font(typeface.font(.caption, weight: .semibold)).foregroundStyle(accent)
                Spacer()
                Text(String(reminders.count)).font(typeface.font(.caption)).foregroundStyle(accent)
            }
            if reminders.isEmpty {
                Text("Нет дел").font(typeface.font(.subheadline)).foregroundStyle(.secondary)
            } else if theme.isRhythm {
                VStack(spacing: 0) {
                    ForEach(Array(reminders.enumerated()), id: \.element.id) { index, reminder in
                        if index > 0 { Divider().overlay(palette.shape.opacity(0.6)) }
                        todayRow(reminder, now: now)
                        if expandedToday == reminder.id { reminderCard(reminder, now: now).padding(.bottom, 5) }
                    }
                }
            } else if theme.isWarm {
                VStack(spacing: 9) {
                    ForEach(reminders) { reminder in
                        todayRow(reminder, now: now)
                        if expandedToday == reminder.id { reminderCard(reminder, now: now).padding(.horizontal, 4) }
                    }
                }
                if title == "ВЫПОЛНЕНО" && dailyDelight {
                    Text("Ты уже молодец!").font(typeface.font(.footnote)).foregroundStyle(accent)
                }
            } else {
                VStack(spacing: 0) {
                    ForEach(Array(reminders.enumerated()), id: \.element.id) { index, reminder in
                        if index > 0 { Divider().overlay(palette.shape).padding(.horizontal, 15) }
                        todayRow(reminder, now: now)
                        if expandedToday == reminder.id { reminderCard(reminder, now: now).padding(8) }
                    }
                }
                .background(theme.panel, in: RoundedRectangle(cornerRadius: 11))
                .overlay(RoundedRectangle(cornerRadius: 11).strokeBorder(palette.shape, lineWidth: 1))
            }
        }
    }

    private func todayTime(_ r: Reminder, now: Date) -> Date {
        todayOccurrence(r, now: now).map { r.displayDate($0) } ?? r.completed.values.filter { Calendar.current.isDate($0, inSameDayAs: now) }.max() ?? .distantFuture
    }

    private func todayRow(_ r: Reminder, now: Date) -> some View {
        let c = Calendar.current
        let day = c.startOfDay(for: now)
        let scheduled = todayOccurrence(r, now: now)
        let due = r.openOccurrences(at: now).last(where: { r.displayDate($0) >= day })
        let marked = scheduled.flatMap { r.completed[r.key($0)] } ??
            (scheduled == nil ? r.completed.values.filter { c.isDate($0, inSameDayAs: now) }.max() : nil)
        let displayTime = scheduled.map { r.displayDate($0) } ?? marked
        let icon = r.resolvedIcon
        let caption = r.repeatCaption
        let markButton = Button {
                    if let scheduled, let marked, r.canRestoreCompletion(r.key(scheduled), now: now) {
                        historyToRestore = HistoryEntry(reminder: r, key: r.key(scheduled), mark: marked)
                    } else if let due {
                        Task { await store.mark(r.id, due: due, snooze: false) }
                    } else {
                        expandedToday = expandedToday == r.id ? nil : r.id
                    }
                } label: {
                    Image(systemName: marked != nil ? "checkmark.circle.fill" : "circle")
                        .font(.system(size: 21, weight: .regular))
                        .foregroundStyle((theme.isWarm && marked != nil ? theme.sage : accent).opacity(marked == nil && due == nil ? 0.55 : 1))
                        .frame(width: 44, height: 48)
                        .contentShape(Rectangle())
                }.buttonStyle(.plain)
                    .accessibilityLabel(marked != nil ? "Вернуть напоминание" : due != nil ? (r.medication ? "Приняла" : "Готово") : "Подробности: " + r.title)
        return HStack(alignment: .center, spacing: theme.isModern ? 0 : 7) {
            if !theme.isModern {
            VStack(spacing: 5) {
                if let displayTime {
                    Text(displayTime.formatted(date: .omitted, time: .shortened))
                        .font(typeface.font(.subheadline, weight: .medium))
                        .foregroundStyle(accent).monospacedDigit()
                        .lineLimit(1).minimumScaleFactor(0.7)
                }
                Circle().fill((theme.isLinen ? accent : icon.tint).opacity(0.65)).frame(width: 5, height: 5)
            }.frame(width: 44)
            }
            HStack(spacing: 0) {
                if theme.isLinen { markButton }
                Button {
                    expandedToday = expandedToday == r.id ? nil : r.id
                } label: {
                    HStack(alignment: .center, spacing: 8) {
                        if !theme.isLinen { ReminderIconTile(icon: icon, size: theme.isRhythm ? 30 : 36) }
                        VStack(alignment: .leading, spacing: 3) {
                            Text(r.title).font(typeface.font(theme.isRhythm ? .subheadline : .body, weight: .regular))
                                .foregroundStyle(ink)
                                .strikethrough(marked != nil)
                                .fixedSize(horizontal: false, vertical: true)
                            Text(caption).font(typeface.font(.caption)).foregroundStyle(.secondary)
                                .fixedSize(horizontal: false, vertical: true)
                            if let scheduled, !r.note(on: scheduled).isEmpty {
                                Text(r.note(on: scheduled)).font(typeface.font(.subheadline)).foregroundStyle(accent)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                            if let marked {
                                Text("Отмечено в " + marked.formatted(date: .omitted, time: .shortened))
                                    .font(typeface.font(.caption2)).foregroundStyle(accent)
                            } else if let due, let snoozed = r.snoozed[r.key(due)], snoozed > now {
                                Text("Отложено до " + snoozed.formatted(date: .omitted, time: .shortened))
                                    .font(typeface.font(.caption2)).foregroundStyle(accent)
                            } else if r.automaticRetry {
                                Label("До выполнения · \(r.retryMinutes) мин.", systemImage: "bell.badge")
                                    .font(typeface.font(.caption2)).foregroundStyle(accent)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        }.frame(maxWidth: .infinity, alignment: .leading)
                        if theme.isModern, let displayTime {
                            Text(displayTime.formatted(date: .omitted, time: .shortened))
                                .font(typeface.font(.caption)).monospacedDigit().foregroundStyle(accent)
                                .lineLimit(1).minimumScaleFactor(0.7)
                        }
                    }.padding(.vertical, theme.isRhythm ? 6 : theme.isModern ? 14 : 10).padding(.leading, theme.isLinen || theme.isRhythm ? 0 : 11).padding(.trailing, theme.isLinen ? 14 : 0)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .contentShape(Rectangle())
                }.buttonStyle(.plain)
                    .accessibilityHint("Открыть подробности и действия")
                if !theme.isLinen { markButton }
            }
            .background(theme.isRhythm ? Color.clear : theme.isWarm ? (marked != nil ? theme.finishedCard : theme.panel) : (theme.isLinen ? (showSections ? theme.panel : Color.clear) : Color.white.opacity(0.91)), in: RoundedRectangle(cornerRadius: 17))
            .overlay { if theme.isWarm && marked == nil { RoundedRectangle(cornerRadius: 17).strokeBorder(palette.shape, lineWidth: 1) } }
            .overlay(alignment: .leading) {
                if !theme.isModern { Capsule().fill(icon.tint.opacity(0.45)).frame(width: 3).padding(.vertical, 12) }
            }
        }
    }

    private func sectionTile(_ kind: ReminderSection, count: Int) -> some View {
        Button { section = kind } label: {
            Group {
                if kind == .all {
                    HStack(spacing: 9) {
                        Image(systemName: kind.symbol).font(.system(size: 15, weight: .regular))
                        Text(kind.title).font(typeface.font(.subheadline))
                        Spacer()
                        Text(String(count)).font(typeface.font(.subheadline)).monospacedDigit()
                    }.frame(minHeight: 28)
                } else {
                    VStack(alignment: .leading, spacing: 5) {
                        HStack {
                            Image(systemName: kind.symbol).font(.system(size: 16, weight: .regular))
                            Spacer()
                            Text(String(count)).font(typeface.font(.body)).monospacedDigit()
                        }
                        Text(kind.title).font(typeface.font(.subheadline))
                            .fixedSize(horizontal: false, vertical: true)
                    }.frame(minHeight: 47, alignment: .topLeading)
                }
            }.padding(.horizontal, 11).padding(.vertical, 8)
                .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                .foregroundStyle(ink)
                .background(section == kind ? palette.shape.opacity(0.75) : Color.white.opacity(0.85), in: RoundedRectangle(cornerRadius: 9))
                .overlay(RoundedRectangle(cornerRadius: 9).strokeBorder(accent.opacity(section == kind ? 0.45 : 0.16), lineWidth: 0.7))
                .contentShape(Rectangle())
        }.buttonStyle(.plain).accessibilityAddTraits(section == kind ? .isSelected : [])
    }
    private func reminderCard(_ r: Reminder, now: Date, focusDue: Date? = nil) -> some View {
        let section = focusDue == nil ? currentSection : .all
        let open = r.openOccurrences(at: now)
        let day = Calendar.current.startOfDay(for: now)
        let tomorrow = Calendar.current.date(byAdding: .day, value: 1, to: day) ?? now
        let due = focusDue ?? (section == .overdue ? open.last(where: { r.displayDate($0) < day }) : section == .today ? open.last(where: { r.displayDate($0) >= day }) : section == .upcoming ? nil : open.last)
        let candidate = store.nextDue(r, now: section == .upcoming ? tomorrow : now)
        let next = section == .today ? candidate.flatMap { $0 < tomorrow ? $0 : nil } : candidate
        let nextOriginal = next.flatMap { date in
            r.displayedOccurrences(from: date, through: date).first { r.completed[r.key($0)] == nil }
        }
        let today = r.completed.values.filter { Calendar.current.isDateInToday($0) }.max()
        return VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top) {
                ReminderIconTile(icon: r.resolvedIcon, size: 44)
                VStack(alignment: .leading, spacing: 5) { Text(r.title).font(typeface.font(.body, weight: .medium)).foregroundStyle(ink); Text(r.summary).font(typeface.font(.subheadline)).foregroundStyle(.secondary); if let date = due ?? nextOriginal, !r.note(on: date).isEmpty { Text(r.note(on: date)).font(typeface.font(.subheadline)).foregroundStyle(accent) }; if r.automaticRetry { Label("До выполнения · \(r.retryMinutes) мин.", systemImage: "bell.badge").font(typeface.font(.caption)).foregroundStyle(accent) } }
                Spacer(); Button {
                    if let chosen = due ?? r.displayedOccurrences(from: section == .upcoming ? tomorrow : now, through: Calendar.current.date(byAdding: .day, value: 366, to: now) ?? now).first(where: { r.completed[r.key($0)] == nil }) {
                        dateDraft = CalendarReminderEntry(reminder: r, due: chosen, date: r.displayDate(chosen))
                    } else { draft = r }
                } label: { Image(systemName: "ellipsis").padding(8).foregroundStyle(accent) }.accessibilityLabel("Редактировать")
            }
            if r.isSuspended(on: now) { Label("На паузе сегодня", systemImage: "pause.circle").font(typeface.font(.caption)).foregroundStyle(.secondary) }
            if !r.enabled { Text("Отключено").foregroundStyle(.secondary) }
            else {
                if let today { Label("Сегодня · отмечено в \(today.formatted(date: .omitted, time: .shortened))", systemImage: "checkmark.circle.fill").font(typeface.font(.subheadline)).foregroundStyle(accent) }
                if r.medication && r.rule != .once {
                    let cal = Calendar.current
                    if let yesterday = cal.date(byAdding: .day, value: -1, to: Date()) {
                        let start = cal.startOfDay(for: yesterday), end = cal.startOfDay(for: Date()).addingTimeInterval(-1)
                        let dates = r.occurrences(from: start, through: end)
                        if !dates.isEmpty { let mark = dates.compactMap { r.completed[r.key($0)] }.last; Text(mark.map { "Вчера · отмечено в \($0.formatted(date: .omitted, time: .shortened))" } ?? "Вчера — нет отметки").font(typeface.font(.caption)).foregroundStyle(.secondary) }
                    }
                }
                if let due {
                    if let s = r.snoozed[r.key(due)], s > Date() { Text("Отложено до \(s.formatted(date: .omitted, time: .shortened))").font(typeface.font(.subheadline)).foregroundStyle(accent) }
                    else { Text("Ожидает отметки · \(r.displayDate(due).formatted(date: .abbreviated, time: .shortened))").font(typeface.font(.subheadline)).foregroundStyle(accent) }
                    HStack(spacing: 8) {
                        Button { Task { await store.mark(r.id, due: due, snooze: false) } } label: {
                            Text(r.medication ? "Приняла" : "Готово")
                                .frame(maxWidth: .infinity).padding(10)
                                .background(palette.button, in: RoundedRectangle(cornerRadius: 12))
                                .foregroundStyle(palette.buttonText)
                        }
                        Menu {
                            ForEach(SnoozeChoice.choices(medication: r.medication), id: \.rawValue) { choice in
                                Button(choice.title) { Task { await store.mark(r.id, due: due, snooze: true, snoozeChoice: choice) } }
                            }
                            if !r.medication {
                                Divider()
                                ForEach([DeferChoice.evening, .tomorrowMorning, .tomorrow], id: \.rawValue) { choice in
                                    Button(choice.title) { Task { await store.mark(r.id, due: due, snooze: false, deferChoice: choice) } }
                                }
                            }
                        } label: {
                            Label("Отложить", systemImage: "clock")
                                .frame(maxWidth: .infinity).padding(10)
                                .background(paper, in: RoundedRectangle(cornerRadius: 12)).foregroundStyle(accent)
                        }
                    }.font(typeface.font(.subheadline, weight: .medium)).buttonStyle(.plain)
                }
                if let next { Text("Следующее: \(next.formatted(date: .abbreviated, time: .shortened))").font(typeface.font(.caption)).foregroundStyle(.secondary) }
                if due == nil && next == nil && !r.completed.isEmpty { Text("Выполнено").font(typeface.font(.caption)).foregroundStyle(accent) }
            }
        }.padding(16).background(.white, in: RoundedRectangle(cornerRadius: 22))
    }
}
private struct HistoryEntry: Identifiable {
    let reminder: Reminder
    let key: String
    let mark: Date
    var id: String { reminder.id.uuidString + "|" + key }
    var reminderID: UUID { reminder.id }
    var title: String { reminder.title }
    var medication: Bool { reminder.medication }
    var due: Date? { Double(key).map { Date(timeIntervalSince1970: $0) } }
    var canRestore: Bool { reminder.canRestoreCompletion(key, now: Date()) }
}

private struct WorkPlannerView: View {
    @EnvironmentObject private var store: ReminderStore
    @AppStorage("appearance.font") private var typeface: InterfaceFont = .standard
    @AppStorage("appearance.theme") private var classicTheme: AppearanceTheme = .green
    @AppStorage("appearance.rhythm") private var rhythmEnabled = true
    private var theme: AppearanceTheme { rhythmEnabled ? .rhythm : classicTheme.nonFloral }
    @State private var selectedDay: Date? = nil
    @State private var monthMode = false
    @State private var draft: Reminder?
    @State private var editEntry: CalendarReminderEntry?
    @State private var editTemplate: Reminder?
    @State private var restoreEntry: CalendarReminderEntry?
    @State private var expandedPeriods: Set<Int> = [0, 1, 2]
    @State private var showTemplates = false
    @State private var moveTomorrowError = false

    private var palette: Palette { theme.palette }
    private var calendar: Calendar { var c = Calendar.current; c.firstWeekday = 2; return c }
    private var templates: [Reminder] { WorkPlanner.work(store.reminders).filter { !$0.archived } }

    var body: some View {
        TimelineView(.periodic(from: .now, by: 30)) { context in
            let now = context.date
            let day = calendar.startOfDay(for: selectedDay ?? now)
            ScrollView {
                VStack(alignment: .leading, spacing: theme.isRhythm ? 9 : 15) {
                    HStack {
                        Text("Работа")
                            .font(theme.isRhythm && typeface == .standard ? .system(.title, design: .serif) : theme.isModern && typeface == .standard ? .system(.largeTitle, design: .serif) : typeface.font(.largeTitle))
                            .foregroundStyle(palette.ink).accessibilityAddTraits(.isHeader)
                        Spacer()
                        Button("Сегодня") { selectedDay = nil; monthMode = false }
                            .font(typeface.font(.subheadline)).foregroundStyle(palette.accent)
                        if theme.isRhythm {
                            Button { add(on: day, now: now) } label: {
                                Image(systemName: "plus").font(.system(size: 16, weight: .medium))
                                    .frame(width: 34, height: 34).foregroundStyle(palette.buttonText)
                                    .background(palette.button, in: Circle()).frame(width: 44, height: 44)
                            }.buttonStyle(.plain).accessibilityLabel("Добавить задачу")
                        }
                    }
                    Picker("Период", selection: $monthMode) {
                        Text("День").tag(false)
                        Text("Месяц").tag(true)
                    }.pickerStyle(.segmented)
                    if let warning = store.warning { Text(warning).font(typeface.font(.footnote)).foregroundStyle(.orange) }
                    if monthMode { monthly(day: day, now: now) }
                    else { daily(day: day, now: now) }
                    DisclosureGroup("Все рабочие задачи", isExpanded: $showTemplates) {
                        if templates.isEmpty { Text("Пока нет задач").foregroundStyle(.secondary).font(typeface.font(.caption)) }
                        ForEach(templates) { r in
                            Button { editTemplate = r } label: {
                                HStack {
                                    VStack(alignment: .leading, spacing: 3) {
                                        Text(r.title).foregroundStyle(palette.ink)
                                        Text(r.enabled ? r.repeatCaption : "Отключено").font(typeface.font(.caption)).foregroundStyle(.secondary)
                                    }
                                    Spacer()
                                    Image(systemName: "chevron.right").font(.caption).foregroundStyle(palette.accent)
                                }.padding(.vertical, 8).frame(minHeight: 44)
                            }.buttonStyle(.plain)
                        }
                    }.font(typeface.font(.subheadline, weight: .medium)).foregroundStyle(palette.accent)
                    .padding(12).background(theme.panel, in: RoundedRectangle(cornerRadius: 13))
                }.padding(.horizontal, 18).padding(.vertical, 12)
            }
            .safeAreaInset(edge: .bottom) {
                if !theme.isRhythm { Button { add(on: day, now: now) } label: {
                    Label("Добавить задачу", systemImage: "plus")
                        .font(typeface.font(.body, weight: .medium)).frame(maxWidth: .infinity, minHeight: 46)
                        .foregroundStyle(palette.buttonText).background(palette.button, in: RoundedRectangle(cornerRadius: 11))
                }.padding(.horizontal, 10).padding(.vertical, 4)
                .background(palette.paper.opacity(0.94)) }
            }
        }
        .sheet(item: $draft) { r in ReminderEditor(reminder: r) }
        .sheet(item: $editEntry) { entry in ReminderEditor(reminder: entry.reminder, editing: true, focusDate: entry.due) }
        .sheet(item: $editTemplate) { r in ReminderEditor(reminder: r, editing: true) }
        .alert("Вернуть задачу?", isPresented: Binding(get: { restoreEntry != nil }, set: { if !$0 { restoreEntry = nil } }), presenting: restoreEntry) { entry in
            Button("Вернуть") {
                Task { await store.restoreHistory(entry.reminder.id, key: entry.reminder.key(entry.due)) }
                restoreEntry = nil
            }
            Button("Отмена", role: .cancel) { restoreEntry = nil }
        } message: { _ in Text("Задача снова будет в списке невыполненных.") }
        .alert("Не удалось перенести задачу", isPresented: $moveTomorrowError) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Проверь, что задача ещё не выполнена, а завтра не стоит пауза. При необходимости выбери другую дату в редакторе.")
        }
    }

    private func add(on day: Date, now: Date) {
        var r = Reminder()
        r.workPreference = true
        r.chosenIcon = .work
        r.automaticRetry = false
        r.start = calendar.date(bySettingHour: 9, minute: 0, second: 0, of: day) ?? day
        if calendar.isDate(day, inSameDayAs: now) {
            let nextHour = now.addingTimeInterval(3600)
            r.start = calendar.isDate(nextHour, inSameDayAs: day) ? nextHour :
                (calendar.date(bySettingHour: 23, minute: 59, second: 0, of: day) ?? now)
        }
        draft = r
    }

    private func shift(_ day: Date, by amount: Int, unit: Calendar.Component) {
        if let date = calendar.date(byAdding: unit, value: amount, to: day) { selectedDay = date }
    }

    private func header(_ title: String, day: Date, unit: Calendar.Component) -> some View {
        HStack {
            Button { shift(day, by: -1, unit: unit) } label: {
                Image(systemName: "chevron.left").frame(width: 44, height: 44)
            }.accessibilityLabel(unit == .month ? "Предыдущий месяц" : "Предыдущий день")
            Spacer(minLength: 0)
            Text(title).font(typeface.font(.title3, weight: .medium)).foregroundStyle(palette.ink)
                .multilineTextAlignment(.center).minimumScaleFactor(0.7)
            Spacer(minLength: 0)
            Button { shift(day, by: 1, unit: unit) } label: {
                Image(systemName: "chevron.right").frame(width: 44, height: 44)
            }.accessibilityLabel(unit == .month ? "Следующий месяц" : "Следующий день")
        }.buttonStyle(.plain).foregroundStyle(palette.accent)
    }

    private func progress(_ entries: [CalendarReminderEntry], title: String) -> some View {
        let done = entries.filter(\.completed).count
        return VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(title).font(typeface.font(.subheadline, weight: .medium))
                Spacer()
                Text("\(done) из \(entries.count)").font(typeface.font(.subheadline)).monospacedDigit()
            }
            ProgressView(value: Double(done), total: Double(max(1, entries.count)))
                .tint(theme.isWarm ? theme.sage : palette.accent)
            Text(entries.isEmpty ? "Пока нет запланированных задач" : done == entries.count ? "Все задачи выполнены" : "Осталось: \(entries.count - done)")
                .font(typeface.font(.caption)).foregroundStyle(.secondary)
        }.foregroundStyle(palette.ink).padding(theme.isRhythm ? 9 : 14).background(theme.isWarm || theme.isRhythm ? theme.warmCard.opacity(theme.isRhythm ? 0.55 : 1) : theme.panel, in: RoundedRectangle(cornerRadius: 15))
    }

    private func daily(day: Date, now: Date) -> some View {
        let entries = ReminderCalendar.dayEntries(WorkPlanner.work(store.reminders), day: day, calendar: calendar)
        let overdue = calendar.isDate(day, inSameDayAs: now) ? WorkPlanner.overdue(store.reminders, now: now, calendar: calendar) : []
        let week = calendar.dateInterval(of: .weekOfYear, for: day)?.start ?? day
        let days = (0..<7).compactMap { calendar.date(byAdding: .day, value: $0, to: week) }
        return VStack(alignment: .leading, spacing: theme.isRhythm ? 6 : 12) {
            header(day.formatted(.dateTime.weekday(.wide).day().month(.wide)), day: day, unit: .day)
            HStack(spacing: 3) {
                ForEach(days, id: \.self) { date in
                    dateCell(date, selected: day, entries: ReminderCalendar.dayEntries(WorkPlanner.work(store.reminders), day: date, calendar: calendar), showWeekday: true)
                }
            }.padding(6).background(theme.panel, in: RoundedRectangle(cornerRadius: 12))
            progress(entries, title: "Задачи дня")
            if !overdue.isEmpty {
                Text("Просрочено · \(overdue.count)").font(typeface.font(.headline)).foregroundStyle(.orange)
                ForEach(overdue) { entry in taskRow(entry, now: now, fullDate: true) }
            }
            Text("На этот день").font(typeface.font(.headline)).foregroundStyle(palette.ink)
            if entries.isEmpty {
                Text("Свободный день. Можно добавить задачу на любую дату.").font(typeface.font(.subheadline)).foregroundStyle(.secondary)
            }
            ForEach(entries.filter { !$0.completed }) { entry in taskRow(entry, now: now) }
            if entries.contains(where: \.completed) {
                Text("Выполнено").font(typeface.font(.subheadline, weight: .medium)).foregroundStyle(palette.accent)
                ForEach(entries.filter(\.completed)) { entry in taskRow(entry, now: now) }
            }
        }
    }

    private func monthly(day: Date, now: Date) -> some View {
        let entries = WorkPlanner.monthEntries(store.reminders, day: day, calendar: calendar)
        let grouped = Dictionary(grouping: entries) { calendar.startOfDay(for: $0.date) }
        let month = calendar.dateInterval(of: .month, for: day)?.start ?? day
        let count = calendar.range(of: .day, in: .month, for: month)?.count ?? 31
        let leading = (calendar.component(.weekday, from: month) + 5) % 7
        let dates = (0..<count).compactMap { calendar.date(byAdding: .day, value: $0, to: month) }
        return VStack(alignment: .leading, spacing: theme.isRhythm ? 6 : 12) {
            header(month.formatted(.dateTime.month(.wide).year()), day: month, unit: .month)
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 2), count: 7), spacing: 3) {
                ForEach(["Пн", "Вт", "Ср", "Чт", "Пт", "Сб", "Вс"], id: \.self) { Text($0).font(typeface.font(.caption2)).foregroundStyle(.secondary) }
                ForEach(0..<leading, id: \.self) { _ in Color.clear.frame(height: 44) }
                ForEach(dates, id: \.self) { date in
                    dateCell(date, selected: day, entries: grouped[date] ?? [], showWeekday: false)
                }
            }.padding(8).background(theme.panel, in: RoundedRectangle(cornerRadius: 13))
            Button { monthMode = false } label: {
                Label("Открыть " + day.formatted(.dateTime.day().month(.wide)), systemImage: "calendar.day.timeline.left")
                    .font(typeface.font(.subheadline)).foregroundStyle(palette.accent).frame(minHeight: 44)
            }.buttonStyle(.plain)
            progress(entries, title: "План месяца")
            ForEach(0..<3, id: \.self) { period in
                let tasks = entries.filter { WorkPlanner.period($0.date, calendar: calendar) == period }
                DisclosureGroup(isExpanded: Binding(get: { expandedPeriods.contains(period) }, set: { expanded in
                    if expanded { expandedPeriods.insert(period) } else { expandedPeriods.remove(period) }
                })) {
                    if tasks.isEmpty { Text("Нет задач").font(typeface.font(.caption)).foregroundStyle(.secondary).padding(.vertical, 8) }
                    ForEach(tasks) { entry in taskRow(entry, now: now, fullDate: true) }
                } label: {
                    let titles = ["Начало месяца · 1–10", "Середина · 11–20", "Конец · 21–\(count)"]
                    VStack(alignment: .leading, spacing: 3) {
                        Text(titles[period]).font(typeface.font(.subheadline, weight: .medium))
                        Text("\(tasks.filter(\.completed).count) / \(tasks.count) выполнено").font(typeface.font(.caption)).foregroundStyle(.secondary)
                    }.padding(.vertical, 4)
                }.foregroundStyle(palette.ink).padding(11).background(theme.panel, in: RoundedRectangle(cornerRadius: 13))
            }
        }
    }

    private func dateCell(_ date: Date, selected: Date, entries: [CalendarReminderEntry], showWeekday: Bool) -> some View {
        let isSelected = calendar.isDate(date, inSameDayAs: selected)
        let allDone = !entries.isEmpty && entries.allSatisfy(\.completed)
        return Button {
            selectedDay = date
        } label: {
            VStack(spacing: 3) {
                if showWeekday { Text(Reminder.names[calendar.component(.weekday, from: date)] ?? "").font(typeface.font(.caption2)) }
                Text("\(calendar.component(.day, from: date))").font(typeface.font(.subheadline, weight: .medium))
                Circle().fill(entries.isEmpty ? Color.clear : isSelected ? palette.buttonText : allDone ? theme.sage : palette.accent)
                    .frame(width: 5, height: 5)
            }.frame(maxWidth: .infinity, minHeight: showWeekday ? 53 : 44)
                .foregroundStyle(isSelected ? palette.buttonText : RussianHolidays.name(on: date, calendar: calendar) != nil ? Color.red : palette.ink)
                .background(isSelected ? palette.button : Color.clear, in: RoundedRectangle(cornerRadius: 10))
        }.buttonStyle(.plain)
        .accessibilityLabel(date.formatted(date: .complete, time: .omitted) + ", задач: \(entries.count)")
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private func taskRow(_ entry: CalendarReminderEntry, now: Date, fullDate: Bool = false) -> some View {
        let r = entry.reminder
        let canComplete = r.canCompleteWork(entry.due, now: now, calendar: calendar)
        let canRestore = r.canRestoreCompletion(r.key(entry.due), now: now, calendar: calendar)
        return HStack(spacing: 8) {
            Button {
                if entry.completed && canRestore { restoreEntry = entry }
                else if canComplete { Task { await store.mark(r.id, due: entry.due, snooze: false) } }
            } label: {
                Image(systemName: entry.completed ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 23)).foregroundStyle(palette.accent.opacity(canComplete || entry.completed ? 1 : 0.4))
                    .frame(width: 44, height: 44)
            }.buttonStyle(.plain).disabled(!canComplete && !canRestore)
                .accessibilityLabel(entry.completed ? "Вернуть задачу" : "Выполнить " + r.title)
            Button {
                if !r.archived { editEntry = entry }
            } label: {
                VStack(alignment: .leading, spacing: 4) {
                    Text(r.title).font(typeface.font(.subheadline, weight: .medium)).foregroundStyle(palette.ink).strikethrough(entry.completed)
                        .fixedSize(horizontal: false, vertical: true)
                    Text((fullDate ? entry.date.formatted(date: .abbreviated, time: .shortened) : entry.date.formatted(date: .omitted, time: .shortened)) + " · " + r.repeatCaption)
                        .font(typeface.font(.caption2)).foregroundStyle(.secondary)
                    if let note = r.workNote, !note.isEmpty { Text(note).font(typeface.font(.caption)).foregroundStyle(.secondary) }
                    if !r.note(on: entry.due).isEmpty { Text(r.note(on: entry.due)).font(typeface.font(.caption)).foregroundStyle(palette.accent) }
                }.frame(maxWidth: .infinity, alignment: .leading).padding(.vertical, 7).frame(minHeight: 44)
            }.buttonStyle(.plain).disabled(r.archived)
            if !r.archived {
                Menu {
                    if !entry.completed && canComplete {
                        Button {
                            if !store.moveWorkToTomorrow(r.id, due: entry.due) { moveTomorrowError = true }
                        } label: { Label("На завтра", systemImage: "calendar.badge.clock") }
                    }
                    Button { editEntry = entry } label: {
                        Label("Редактировать", systemImage: "pencil")
                    }
                } label: {
                    Image(systemName: "ellipsis").foregroundStyle(palette.accent).frame(width: theme.isRhythm ? 44 : 32, height: 44)
                }.buttonStyle(.plain).accessibilityLabel("Действия с задачей")
            }
        }.padding(.trailing, 4).background(theme.isRhythm ? Color.clear : entry.completed && theme.isWarm ? theme.finishedCard : theme.panel, in: RoundedRectangle(cornerRadius: 11))
            .overlay(alignment: .bottom) { if theme.isRhythm { Divider().overlay(palette.shape.opacity(0.55)) } }
    }
}

private struct ReminderCalendarView: View {
    @EnvironmentObject private var store: ReminderStore
    @AppStorage("appearance.font") private var typeface: InterfaceFont = .standard
    @AppStorage("appearance.theme") private var classicTheme: AppearanceTheme = .green
    @AppStorage("appearance.rhythm") private var rhythmEnabled = true
    private var theme: AppearanceTheme { rhythmEnabled ? .rhythm : classicTheme.nonFloral }
    @Binding var selectedDay: Date
    let onEdit: (CalendarReminderEntry) -> Void
    let onRestore: (HistoryEntry) -> Void
    private var calendar: Calendar { var c = Calendar.current; c.firstWeekday = 2; return c }
    private var palette: Palette { theme.palette }
    private var month: Date { calendar.dateInterval(of: .month, for: selectedDay)?.start ?? selectedDay }
    private var entriesByDay: [Date:[CalendarReminderEntry]] {
        guard let end = calendar.date(byAdding: .month, value: 1, to: month) else { return [:] }
        let entries = ReminderCalendar.entries(WorkPlanner.personal(store.reminders), from: month, through: end.addingTimeInterval(-1), calendar: calendar)
        return Dictionary(grouping: entries) { calendar.startOfDay(for: $0.date) }
    }
    private func shift(_ amount: Int) {
        if let date = calendar.date(byAdding: .month, value: amount, to: month) {
            withAnimation(.easeInOut(duration: 0.18)) { selectedDay = date }
        }
    }
    var body: some View {
        let grouped = entriesByDay
        let count = calendar.range(of: .day, in: .month, for: month)?.count ?? 31
        let leading = (calendar.component(.weekday, from: month) + 5) % 7
        let dates = (0..<count).compactMap { calendar.date(byAdding: .day, value: $0, to: month) }
        let entries = grouped[calendar.startOfDay(for: selectedDay)] ?? []
        return ScrollView {
            VStack(alignment: .leading, spacing: theme.isRhythm ? 10 : 16) {
                HStack {
                    Text("Календарь").font(theme.isRhythm && typeface == .standard ? .system(.title, design: .serif) : theme.isModern && typeface == .standard ? .system(.largeTitle, design: .serif) : typeface.font(.title3)).foregroundStyle(palette.ink)
                    Spacer()
                    Button("Сегодня") { selectedDay = calendar.startOfDay(for: Date()) }
                        .font(typeface.font(.subheadline)).foregroundStyle(palette.accent)
                }
                VStack(spacing: 10) {
                    HStack {
                        Button { shift(-1) } label: { Image(systemName: "chevron.left").frame(width: 44, height: 44) }.accessibilityLabel("Предыдущий месяц")
                        Spacer()
                        Text(month.formatted(.dateTime.month(.wide).year())).font(typeface.font(.title3)).foregroundStyle(palette.ink)
                        Spacer()
                        Button { shift(1) } label: { Image(systemName: "chevron.right").frame(width: 44, height: 44) }.accessibilityLabel("Следующий месяц")
                    }.buttonStyle(.plain).foregroundStyle(palette.accent)
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 2), count: 7), spacing: 5) {
                        ForEach(["Пн","Вт","Ср","Чт","Пт","Сб","Вс"], id: \.self) { Text($0).font(typeface.font(.caption)).foregroundStyle(.secondary) }
                        ForEach(0..<leading, id: \.self) { _ in Color.clear.frame(height: 52) }
                        ForEach(dates, id: \.self) { date in
                            dayCell(date, entries: grouped[date] ?? [])
                        }
                    }
                    Text("Точки — дела дня. Красные даты — праздничные выходные.").font(typeface.font(.caption2)).foregroundStyle(.secondary)
                }.padding(9).background(theme.isModern ? theme.panel : Color.white.opacity(0.65), in: RoundedRectangle(cornerRadius: theme.isLinen ? 11 : 20))
                    .overlay { if theme.isLinen { RoundedRectangle(cornerRadius: 11).strokeBorder(palette.shape, lineWidth: 1) } }
                Text(selectedDay.formatted(.dateTime.day().month(.wide).year())).font(typeface.font(.title3)).foregroundStyle(palette.ink)
                if let holiday = RussianHolidays.name(on: selectedDay, calendar: calendar) {
                    Label(holiday, systemImage: "calendar").font(typeface.font(.subheadline)).foregroundStyle(.red)
                } else if RussianHolidays.isTransferredWorkday(selectedDay, calendar: calendar) {
                    Text("Рабочая суббота").font(typeface.font(.subheadline)).foregroundStyle(.secondary)
                }
                if entries.isEmpty {
                    Text("На этот день ничего не запланировано.").font(typeface.font(.subheadline)).foregroundStyle(.secondary)
                }
                ForEach(entries) { entry in calendarRow(entry) }
            }.padding(.horizontal, 22).padding(.vertical, 16)
        }
    }
    private func dayCell(_ date: Date, entries: [CalendarReminderEntry]) -> some View {
        let selected = calendar.isDate(date, inSameDayAs: selectedDay)
        let isToday = calendar.isDateInToday(date)
        let holiday = RussianHolidays.name(on: date, calendar: calendar)
        let shown = Array(entries.prefix(3))
        return Button {
            withAnimation(.easeInOut(duration: 0.15)) { selectedDay = date }
        } label: {
            VStack(spacing: 4) {
                Text(String(calendar.component(.day, from: date)))
                    .font(typeface.font(.body, weight: selected || isToday ? .medium : .regular))
                    .foregroundStyle(holiday != nil ? Color.red : (theme.isModern && selected ? palette.buttonText : palette.ink))
                    .padding(theme.isModern ? 5 : 0)
                    .background { if theme.isModern && selected { Circle().fill(palette.button) } }
                HStack(spacing: 1) {
                    ForEach(shown) { entry in
                        Circle()
                            .fill((theme.isLinen ? palette.accent : entry.reminder.resolvedIcon.tint).opacity(entry.completed ? 0.30 : 0.76))
                            .frame(width: 5, height: 5)
                    }
                    if entries.count > 3 {
                        Text("+\(entries.count - 3)").font(.system(size: 8)).foregroundStyle(palette.accent).lineLimit(1).minimumScaleFactor(0.6)
                    }
                }.frame(height: 13).scaleEffect(selected ? 1.08 : 1)
            }.frame(maxWidth: .infinity, minHeight: 52)
                .background(selected && !theme.isModern ? palette.shape : Color.clear, in: RoundedRectangle(cornerRadius: 13))
                .overlay { if isToday { RoundedRectangle(cornerRadius: 13).strokeBorder(palette.accent.opacity(0.45), lineWidth: 1) } }
        }.buttonStyle(.plain)
            .accessibilityLabel(date.formatted(date: .complete, time: .omitted) + (holiday.map { ", " + $0 } ?? "") + ", дел: \(entries.count)")
            .accessibilityAddTraits(selected ? .isSelected : [])
    }
    private func calendarRow(_ entry: CalendarReminderEntry) -> some View {
        let r = entry.reminder
        let eligible = r.openOccurrences(at: Date()).contains(entry.due)
        let canRestore = r.canRestoreCompletion(r.key(entry.due), now: Date())
        return HStack(spacing: 8) {
            Text(entry.date.formatted(date: .omitted, time: .shortened)).font(typeface.font(.caption)).foregroundStyle(palette.accent).monospacedDigit().frame(width: 43)
            HStack(spacing: 0) {
                Button { if !r.archived { onEdit(entry) } } label: {
                    HStack(spacing: 8) {
                        ReminderIconTile(icon: r.resolvedIcon, size: 36)
                        VStack(alignment: .leading, spacing: 3) {
                            Text(r.title).font(typeface.font(theme.isRhythm ? .subheadline : .body)).foregroundStyle(palette.ink).strikethrough(entry.completed)
                            if !r.note(on: entry.due).isEmpty {
                                Text(r.note(on: entry.due)).font(typeface.font(.subheadline)).foregroundStyle(palette.accent)
                            }
                            Text(entry.completed ? "Выполнено" : !r.enabled ? "Отключено" : entry.date < Date() ? "Нет отметки" : r.repeatCaption)
                                .font(typeface.font(.caption)).foregroundStyle(.secondary)
                        }.frame(maxWidth: .infinity, alignment: .leading)
                    }.padding(theme.isRhythm ? 5 : 10).contentShape(Rectangle())
                }.buttonStyle(.plain)
                Button {
                    if entry.completed, canRestore, let mark = r.completed[r.key(entry.due)] {
                        onRestore(HistoryEntry(reminder: r, key: r.key(entry.due), mark: mark))
                    } else if eligible {
                        Task { await store.mark(r.id, due: entry.due, snooze: false) }
                    }
                } label: {
                    Image(systemName: entry.completed ? "checkmark.circle.fill" : "circle")
                        .font(.system(size: 20)).foregroundStyle(palette.accent.opacity(eligible || entry.completed ? 1 : 0.4))
                        .frame(width: 44, height: 44)
                }.buttonStyle(.plain).disabled(!eligible && !canRestore)
                    .accessibilityLabel(entry.completed ? "Вернуть напоминание" : r.medication ? "Приняла" : "Готово")
            }.background(theme.isRhythm ? Color.clear : theme.isModern ? theme.panel : Color.white.opacity(0.91), in: RoundedRectangle(cornerRadius: theme.isLinen ? 11 : 17))
        }
    }
}
private struct ReminderIconPicker: View {
    @Binding var reminder: Reminder
    let typeface: InterfaceFont
    let accent: Color
    @State private var expanded = false
    var body: some View {
        DisclosureGroup(isExpanded: $expanded) {
            Button {
                reminder.chosenIcon = nil
            } label: {
                HStack {
                    Text("Автоматически").foregroundStyle(accent)
                    Spacer()
                    if reminder.chosenIcon == nil { Image(systemName: "checkmark").foregroundStyle(accent) }
                }
            }.buttonStyle(.plain).padding(.vertical, 8)
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 4), spacing: 10) {
                ForEach(ReminderIcon.allCases) { choice in
                    Button {
                        reminder.chosenIcon = choice
                    } label: {
                        VStack(spacing: 4) {
                            ReminderIconTile(icon: choice, size: 36)
                                .overlay {
                                    if reminder.chosenIcon == choice {
                                        RoundedRectangle(cornerRadius: 11).strokeBorder(accent, lineWidth: 2)
                                    }
                                }
                            Text(choice.name).font(typeface.font(.caption2))
                                .foregroundStyle(.primary).lineLimit(2)
                                .minimumScaleFactor(0.8)
                        }.frame(maxWidth: .infinity, minHeight: 62)
                            .contentShape(Rectangle())
                    }.buttonStyle(.plain)
                        .accessibilityLabel(choice.name)
                        .accessibilityAddTraits(reminder.chosenIcon == choice ? .isSelected : [])
                }
            }.padding(.bottom, 6)
        } label: {
            HStack(spacing: 9) {
                Text("Значок")
                Spacer()
                ReminderIconTile(icon: reminder.resolvedIcon, size: 29)
                Text(reminder.chosenIcon == nil ? "Автоматически" : reminder.resolvedIcon.name)
                    .font(typeface.font(.subheadline)).foregroundStyle(.secondary)
            }
        }
    }
}
struct ReminderEditor: View {
    @AppStorage("appearance.font") private var typeface: InterfaceFont = .standard
    @AppStorage("appearance.theme") private var classicTheme: AppearanceTheme = .green
    @AppStorage("appearance.rhythm") private var rhythmEnabled = true
    private var theme: AppearanceTheme { rhythmEnabled ? .rhythm : classicTheme.nonFloral }
    private var palette: Palette { theme.palette }
    private var paper: Color { palette.paper }
    private var ink: Color { palette.ink }
    private var accent: Color { palette.accent }

    @EnvironmentObject var store: ReminderStore
    @Environment(\.dismiss) var dismiss
    @State var reminder: Reminder
    var editing = false
    private let sourceThoughtID: UUID?
    @State private var conversionError = false
    @State private var confirmDelete = false
    @State private var custom = false
    @State private var editorDetails = false
    @State private var editorNotes = false
    @State private var editorPause = false
    @State private var intervalText: String
    @State private var retryText: String
    @State private var noteDay: Date
    @State private var pauseFrom: Date
    @State private var pauseThrough: Date
    private let focusDate: Date?
    private let moveDue: Date?
    private let initialMoveDate: Date
    private let originalSchedule: Reminder
    @State private var moveDate: Date
    @State private var wholeSchedule = false
    @State private var moveError = false
    init(reminder: Reminder, editing: Bool = false, sourceThoughtID: UUID? = nil, focusDate: Date? = nil) {
        var initial = reminder
        if !editing {
            initial.retryMinutes = UserDefaults.standard.object(forKey: Reminder.retryDefaultKey) as? Int ?? (initial.isWork ? 30 : 10)
        }
        _reminder = State(initialValue: initial)
        _intervalText = State(initialValue: String(initial.interval))
        _retryText = State(initialValue: String(initial.retryMinutes))
        let selected = focusDate ?? max(Date(), initial.start)
        _noteDay = State(initialValue: selected)
        _pauseFrom = State(initialValue: selected)
        _pauseThrough = State(initialValue: selected)
        self.focusDate = focusDate
        let now = Date()
        let horizon = Calendar.current.date(byAdding: .day, value: 366, to: now) ?? now
        let candidate = focusDate ?? initial.openOccurrences(at: now).last ?? initial.displayedOccurrences(from: now, through: horizon).first { initial.completed[initial.key($0)] == nil }
        let eligible = candidate.flatMap { due -> Date? in
            guard editing, !initial.medication, initial.rule != .once, initial.completed[initial.key(due)] == nil,
                  !initial.isSkipped(due), initial.matchesOccurrence(due) else { return nil }
            return due
        }
        self.moveDue = eligible
        let actual = eligible.map { initial.displayDate($0) } ?? initial.start
        self.initialMoveDate = actual
        self.originalSchedule = initial
        _moveDate = State(initialValue: actual)
        self.editing = editing
        self.sourceThoughtID = sourceThoughtID
    }
    private var occurrenceToSkip: Date? {
        guard let live = store.reminders.first(where: { $0.id == reminder.id }), live.enabled, !live.archived, live.rule != .once else { return nil }
        if let focusDate { return live.completed[live.key(focusDate)] == nil && !live.isSkipped(focusDate) ? focusDate : nil }
        let now = Date()
        if let due = live.openOccurrences(at: now).last { return due }
        let horizon = Calendar.current.date(byAdding: .day, value: 366, to: now) ?? now
        return live.displayedOccurrences(from: now, through: horizon).first { live.completed[live.key($0)] == nil }
    }
    private var dateNoteSection: some View {
        Section {
            if theme.isRhythm { DisclosureGroup("Примечание на дату", isExpanded: $editorNotes) { dateNoteFields } }
            else { dateNoteFields }
        } header: { if !theme.isRhythm { Text("Примечание на конкретную дату") } } footer: {
            if !theme.isRhythm || editorNotes { Text("Появится в уведомлениях этой даты. Текст остальных напоминаний не изменится.") }
        }
    }
    private var dateNoteFields: some View {
        Group {
            DatePicker("Дата примечания", selection: $noteDay, displayedComponents: .date)
            TextField("Например, пополнить на 70 000 ₽", text: Binding(
                get: { reminder.note(on: noteDay) },
                set: { reminder.setNote($0, on: noteDay) }
            ), axis: .vertical).lineLimit(2...5)
            if let notes = reminder.dateNotes, !notes.isEmpty {
                DisclosureGroup("Все примечания (\(notes.count))") {
                    ForEach(notes.keys.sorted(), id: \.self) { day in
                        VStack(alignment: .leading, spacing: 3) {
                            Text(day).font(typeface.font(.caption)).foregroundStyle(.secondary)
                            Text(notes[day] ?? "").font(typeface.font(.body))
                            Button("Удалить", role: .destructive) { reminder.dateNotes?.removeValue(forKey: day) }
                                .font(typeface.font(.caption))
                        }
                    }
                }
            }
        }
    }
    private var pauseSection: some View {
        Section {
            if theme.isRhythm { DisclosureGroup("Праздники и паузы", isExpanded: $editorPause) { pauseFields } }
            else { pauseFields }
        } header: { if !theme.isRhythm { Text("Исключения из расписания") } } footer: {
            if !theme.isRhythm || editorPause { Text("Пауза действует только для этого напоминания. Повторы возобновятся по прежнему расписанию. Праздничные переносы учтены на 2027 год; в других годах — фиксированные федеральные праздники.") }
        }
    }
    private var pauseFields: some View {
        Group {
            Toggle("Пропускать праздничные дни", isOn: $reminder.skipHolidays)
            Button {
                let range = ReminderPause(from: noteDay, through: noteDay)
                var pauses = reminder.pausedPeriods ?? []
                if !pauses.contains(where: { $0.first == range.first && $0.last == range.last }) { pauses.append(range) }
                reminder.pausedPeriods = pauses
            } label: { Label("Пропустить " + noteDay.formatted(date: .abbreviated, time: .omitted), systemImage: "calendar.badge.minus") }
            DatePicker("Пауза с", selection: $pauseFrom, displayedComponents: .date)
            DatePicker("По включительно", selection: $pauseThrough, displayedComponents: .date)
            Button {
                let range = ReminderPause(from: pauseFrom, through: pauseThrough)
                var pauses = reminder.pausedPeriods ?? []
                if !pauses.contains(where: { $0.first == range.first && $0.last == range.last }) { pauses.append(range) }
                reminder.pausedPeriods = pauses
            } label: { Label("Добавить период паузы", systemImage: "pause.circle") }
                .disabled(Calendar.current.startOfDay(for: pauseThrough) < Calendar.current.startOfDay(for: pauseFrom))
            ForEach(reminder.pausedPeriods ?? []) { range in
                HStack {
                    Text(range.caption).font(typeface.font(.subheadline))
                    Spacer()
                    Button(role: .destructive) { reminder.pausedPeriods?.removeAll { $0.id == range.id } } label: {
                        Image(systemName: "trash")
                    }.buttonStyle(.borderless).accessibilityLabel("Удалить паузу " + range.caption)
                }
            }
        }
        .onChange(of: pauseFrom) { newDate in
            if Calendar.current.startOfDay(for: pauseThrough) < Calendar.current.startOfDay(for: newDate) { pauseThrough = newDate }
        }
    }
    private var customInterval: Bool { reminder.rule == .days || reminder.rule == .weeks || reminder.rule == .months }
    private var intervalLimit: Int { reminder.rule == .months ? 12 : reminder.rule == .weeks ? 52 : 365 }
    private var intervalQuantityLabel: String {
        switch reminder.rule {
        case .months: return "Количество месяцев"
        case .weeks: return "Количество недель"
        default: return "Количество дней"
        }
    }
    private var intervalValid: Bool {
        guard customInterval else { return true }
        guard let n = Int(intervalText) else { return false }
        return (1...intervalLimit).contains(n)
    }
    private var repeatChoice: Binding<RepeatRule> {
        Binding(get: { customInterval ? .days : reminder.rule }, set: { choice in
            if choice == .days && customInterval { return }
            reminder.rule = choice
            if choice == .days { intervalText = String(reminder.interval) }
        })
    }
    private var retryValid: Bool {
        guard !reminder.isWork && reminder.automaticRetry else { return true }
        return Int(retryText).map { Reminder.retryRange.contains($0) } ?? false
    }
    private var singleOccurrence: Bool { moveDue != nil && !wholeSchedule && !reminder.medication }
    private var changedMove: Bool { singleOccurrence && moveDate != initialMoveDate }
    private func saveDraft() {
        if customInterval, let n = Int(intervalText) { reminder.interval = n }
        if reminder.isWork { reminder.automaticRetry = false }
        else if let n = Int(retryText), Reminder.retryRange.contains(n) { reminder.retryMinutes = n }
        reminder.title = reminder.title.trimmingCharacters(in: .whitespacesAndNewlines)
        if singleOccurrence {
            reminder.start = originalSchedule.start
            reminder.rule = originalSchedule.rule
            reminder.interval = originalSchedule.interval
            reminder.weekdays = originalSchedule.weekdays
            reminder.customTimes = originalSchedule.customTimes
        }
        if !singleOccurrence { reminder.start = Calendar.current.dateInterval(of: .minute, for: reminder.start)?.start ?? reminder.start }
        if let sourceThoughtID {
            if store.convertThought(sourceThoughtID, to: reminder) { dismiss() } else { conversionError = true }
        } else if changedMove, let moveDue {
            let target = Calendar.current.dateInterval(of: .minute, for: moveDate)?.start ?? moveDate
            if store.saveMovedOccurrence(reminder, due: moveDue, target: target) { dismiss() } else { moveError = true }
        } else { store.upsert(reminder); dismiss() }
    }
    var valid: Bool {
        !reminder.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        (reminder.rule != .selected || !reminder.weekdays.isEmpty) && intervalValid && retryValid &&
        (sourceThoughtID == nil || reminder.start > Date()) && (!changedMove || (moveDate > Date() && !reminder.isSuspended(on: moveDate)))
    }
    private var scheduleSection: some View {
                Section("Когда") {
                    if moveDue != nil && !reminder.medication {
                        Picker("Изменить дату", selection: $wholeSchedule) {
                            Text("Только это напоминание").tag(false)
                            Text("Всё расписание").tag(true)
                        }
                    }
                    if singleOccurrence {
                        DatePicker("Дата и время", selection: $moveDate, displayedComponents: [.date,.hourAndMinute])
                        Text("Остальные повторения останутся на прежних датах.").font(typeface.font(.caption)).foregroundStyle(.secondary)
                        if changedMove && (moveDate <= Date() || reminder.isSuspended(on: moveDate)) {
                            Text("Выбери будущую дату вне периода паузы.").font(typeface.font(.caption)).foregroundStyle(.red)
                        }
                    } else {
                    DatePicker("Дата и время", selection: $reminder.start, displayedComponents: [.date,.hourAndMinute])
                    if !reminder.isWork || reminder.rule != .once {
                    Picker("Повтор", selection: repeatChoice) {
                        ForEach(RepeatRule.allCases.filter { $0 != .weeks && $0 != .months }) { rule in
                            Text(rule == .days ? "Настроить…" : rule.label).tag(rule)
                        }
                    }
                    if reminder.rule == .selected { ForEach(Reminder.dayOrder, id: \.self) { d in Toggle(Reminder.names[d] ?? "", isOn: Binding(get: { reminder.weekdays.contains(d) }, set: { v in if v { if !reminder.weekdays.contains(d) { reminder.weekdays.append(d) } } else { reminder.weekdays.removeAll { $0 == d } } })) } }
                    if customInterval {
                        Picker("Единица повтора", selection: $reminder.rule) {
                            Text("Дни").tag(RepeatRule.days)
                            Text("Недели").tag(RepeatRule.weeks)
                            Text("Месяцы").tag(RepeatRule.months)
                        }
                        HStack {
                            Text(intervalQuantityLabel)
                            Spacer()
                            TextField("Число", text: $intervalText)
                                .keyboardType(.numberPad)
                                .multilineTextAlignment(.trailing)
                                .frame(minWidth: 60, maxWidth: 100)
                                .accessibilityLabel(intervalQuantityLabel)
                        }
                        if !intervalValid {
                            Text("Введи число от 1 до \(intervalLimit).")
                                .font(typeface.font(.footnote)).foregroundStyle(.red)
                        } else {
                            Text("Повторяется от выбранной даты, даже если отметишь дело позже.")
                                .font(typeface.font(.footnote)).foregroundStyle(.secondary)
                        }
                    }
                    if !reminder.days.isEmpty {
                        DisclosureGroup("Разное время по дням", isExpanded: $custom) {
                            ForEach(reminder.days, id: \.self) { d in DatePicker(Reminder.names[d] ?? "", selection: Binding(get: { (reminder.customTimes[d] ?? ClockTime(reminder.start)).date() }, set: { reminder.customTimes[d] = ClockTime($0) }), displayedComponents: .hourAndMinute) }
                            Button("Одинаковое время") { reminder.customTimes = [:] }
                        }
                    }
                    if intervalValid {
                        Text(reminder.summary).font(typeface.font(.subheadline, weight: .medium)).foregroundStyle(accent)
                    }
                    if reminder.rule == .months || reminder.rule == .halfYearly { Text("Если нужного числа нет, напомню в последний день месяца. Следующие даты сохранят исходное число.").font(typeface.font(.caption)).foregroundStyle(.secondary) }
                    if reminder.rule == .monthly { Text(reminder.isWork ? "Если нужного числа нет, задача появится в последний день месяца." : "Если такого числа в месяце нет, этот месяц пропускается.").font(typeface.font(.caption)).foregroundStyle(.secondary) }
                    if reminder.rule == .yearly, Calendar.current.component(.month, from: reminder.start) == 2, Calendar.current.component(.day, from: reminder.start) == 29 { Text("В невисокосные годы напоминание придёт 28 февраля.").font(typeface.font(.caption)).foregroundStyle(.secondary) }
                    }
                    }
                }
    }
    private var personalDetails: some View {
        Group {
            Toggle("Менять фразу", isOn: $reminder.vary)
            if reminder.vary || reminder.medication {
                Text(reminder.body(at: 0, character: store.character)).font(typeface.font(.footnote)).foregroundStyle(.secondary)
            }
            ReminderIconPicker(reminder: $reminder, typeface: typeface, accent: accent)
        }
    }

    @ViewBuilder private var priorityField: some View {
        if reminder.medication {
            Label("Приоритет: лекарство", systemImage: "bell.badge.fill").foregroundStyle(accent)
        } else {
            Toggle("Приоритетное напоминание", isOn: $reminder.priority)
        }
    }

    @ViewBuilder private var rhythmEditorFields: some View {
                    Section {
                        TextField(reminder.isWork ? "Название задачи" : "О чём напомнить?", text: $reminder.title, axis: .vertical)
                            .lineLimit(1...4).font(typeface.font(.headline))
                        if reminder.isWork && reminder.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                            Text("Укажи название, чтобы сохранить задачу.").font(typeface.font(.caption)).foregroundStyle(.secondary)
                        }
                        if !reminder.isWork {
                            Picker("Тип", selection: $reminder.medication) {
                                Text("Обычное").tag(false); Text("Приём лекарства").tag(true)
                            }.pickerStyle(.menu)
                        }
                        if reminder.isWork && !singleOccurrence {
                            Picker("Тип", selection: Binding(get: { reminder.rule != .once }, set: { regular in
                                reminder.rule = regular ? .daily : .once
                            })) {
                                Text("Разовая").tag(false); Text("Регулярная").tag(true)
                            }.pickerStyle(.segmented)
                        }
                    }
                    scheduleSection
                    if !reminder.isWork {
                        Section {
                            Toggle("Напоминать до выполнения", isOn: $reminder.automaticRetry)
                            if reminder.automaticRetry { RetryIntervalField(value: $retryText); priorityField }
                        }
                    }
                    Section {
                        DisclosureGroup("Дополнительно", isExpanded: $editorDetails) {
                            if reminder.isWork {
                                TextField("Примечание", text: Binding(get: { reminder.workNote ?? "" }, set: { reminder.workNote = $0 }), axis: .vertical).lineLimit(1...5)
                            } else { personalDetails }
                        }
                    }
                    dateNoteSection
    }
    @ViewBuilder private var legacyEditorFields: some View {
                if focusDate != nil { dateNoteSection }
                if reminder.isWork {
                    Section("Рабочая задача") {
                        TextField("Название задачи", text: $reminder.title, axis: .vertical).lineLimit(2...5)
                        if reminder.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                            Text("Укажи название, чтобы сохранить задачу.").font(typeface.font(.caption)).foregroundStyle(.secondary)
                        }
                        if !singleOccurrence {
                            Picker("Тип", selection: Binding(get: { reminder.rule != .once }, set: { regular in
                                reminder.rule = regular ? .daily : .once
                            })) {
                                Text("Разовая").tag(false)
                                Text("Регулярная").tag(true)
                            }.pickerStyle(.segmented)
                        }
                        TextField("Примечание (необязательно)", text: Binding(get: { reminder.workNote ?? "" }, set: { reminder.workNote = $0 }), axis: .vertical).lineLimit(2...5)
                    }
                } else {
                Section("О чём напомнить?") { TextField("Напиши, о чём тебе напомнить…", text: $reminder.title, axis: .vertical).lineLimit(2...5); Picker("Тип напоминания", selection: $reminder.medication) { Text("Обычное").tag(false); Text("Приём лекарства").tag(true) }; Toggle("Менять фразу", isOn: $reminder.vary); if reminder.vary || reminder.medication { Text(reminder.body(at: 0, character: store.character)).font(typeface.font(.footnote)).foregroundStyle(.secondary) } }
                Section {
                    ReminderIconPicker(reminder: $reminder, typeface: typeface, accent: accent)
                }
                }
                if !reminder.isWork {
                Section {
                    Toggle("Напоминать до выполнения", isOn: $reminder.automaticRetry)
                    if reminder.automaticRetry {
                        RetryIntervalField(value: $retryText)
                        priorityField
                    }
                } footer: {
                    Text(reminder.automaticRetry ? "Повторы прекращаются после отметки. На следующую запланированную дату интервал действует снова." : "Без автоматических повторов. Уведомление придёт один раз.")
                }
                }
                scheduleSection
                if focusDate == nil { dateNoteSection }
    }

    var body: some View {
        NavigationStack {
            Form {
                if theme.isRhythm { rhythmEditorFields }
                else { legacyEditorFields }
                if reminder.rule != .once && !reminder.medication { pauseSection }
                if editing { Section { Toggle(reminder.isWork ? "Задача включена" : "Напоминание включено", isOn: $reminder.enabled); Button(reminder.isWork ? "Удалить задачу" : "Удалить напоминание", role: .destructive) { confirmDelete = true } } }
            }.scrollContentBackground(.hidden).background { BrandBackground() }.font(typeface.font(theme.isRhythm ? .callout : .body)).tint(accent).navigationTitle(editing ? "Редактировать" : (reminder.isWork ? "Новая рабочая задача" : theme.isRhythm ? "Новое дело" : "Новое напоминание")).navigationBarTitleDisplayMode(.inline).toolbarBackground(.hidden, for: .navigationBar).toolbar { ToolbarItem(placement: .cancellationAction) { Button("Отмена") { dismiss() } }; ToolbarItem(placement: .confirmationAction) { Button("Сохранить") { saveDraft() }.disabled(!valid) } }.confirmationDialog("Что удалить?", isPresented: $confirmDelete, titleVisibility: .visible) {
                Button("Текущие и будущие · оставить историю", role: .destructive) { store.archiveReminder(reminder.id); dismiss() }
                Button("Всё, включая выполненные", role: .destructive) { store.remove(reminder.id); dismiss() }
                if let due = occurrenceToSkip {
                    Button("Только " + (store.reminders.first(where: { $0.id == reminder.id })?.displayDate(due) ?? due).formatted(date: .abbreviated, time: .shortened), role: .destructive) { store.skipReminderOccurrence(reminder.id, due: due); dismiss() }
                }
                Button("Отмена", role: .cancel) {}
            } message: {
                Text(reminder.isWork ? "Можно убрать текущие и будущие задачи, сохранив историю, либо удалить задачу целиком. У регулярной задачи можно пропустить одну дату." : "Можно прекратить все будущие оповещения, сохранив выполненные записи, или удалить напоминание вместе с историей. У регулярного дела можно также пропустить одну указанную дату.")
            }
        }.alert("Не удалось создать напоминание", isPresented: $conversionError) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Выбери будущую дату и время. Запись в блокноте сохранена. Если напоминание уже создано, его можно найти в разделе «Все напоминания».")
        }
        .alert("Не удалось перенести напоминание", isPresented: $moveError) {
            Button("OK", role: .cancel) {}
        } message: { Text("Проверь, что напоминание ещё не выполнено, а новая дата — в будущем и вне паузы.") }
        .onAppear { custom = !reminder.customTimes.isEmpty; editorNotes = focusDate != nil }
        .onChange(of: intervalText) { text in
            if customInterval, let n = Int(text), (1...intervalLimit).contains(n) { reminder.interval = n }
        }
        .onChange(of: reminder.rule) { _ in
            if customInterval, let n = Int(intervalText), (1...intervalLimit).contains(n) { reminder.interval = n }
        }
    }
}

private struct ShoppingListView: View {
    @EnvironmentObject private var store: ReminderStore
    @AppStorage("appearance.theme") private var classicTheme: AppearanceTheme = .green
    @AppStorage("appearance.rhythm") private var rhythmEnabled = true
    private var theme: AppearanceTheme { rhythmEnabled ? .rhythm : classicTheme.nonFloral }
    @AppStorage("appearance.font") private var typeface: InterfaceFont = .standard
    @State private var name = ""
    @State private var editing: ShoppingItem?
    @State private var editedName = ""
    @State private var deleting: ShoppingItem?
    @State private var trashExpanded = false
    @State private var confirmClear = false
    @State private var failed = false
    @FocusState private var inputFocused: Bool
    private var palette: Palette { theme.palette }

    private func add() {
        guard !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
        if store.addPurchase(name) { name = "" } else { failed = true }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 6) {
                HStack(alignment: .center) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Список покупок").font(theme.isRhythm && typeface == .standard ? .system(.title, design: .serif) : typeface.font(.headline, weight: .regular))
                            .foregroundStyle(palette.ink).accessibilityAddTraits(.isHeader)
                        Text("Осталось купить: \(store.shopping.pending.count)")
                            .font(typeface.font(.caption)).foregroundStyle(.secondary)
                    }
                    Spacer()
                    Image(systemName: "basket").font(.system(size: 22, weight: .light)).foregroundStyle(palette.accent)
                }
                if !store.shoppingAvailable {
                    Text("Не удалось прочитать список. Сохранённые данные не будут перезаписаны.")
                        .font(typeface.font(.subheadline)).foregroundStyle(.red)
                } else {
                    HStack(spacing: 6) {
                        TextField("Что нужно купить?", text: $name)
                            .font(typeface.font(.subheadline)).focused($inputFocused)
                            .submitLabel(.done).onSubmit { add() }
                            .padding(.leading, 10).frame(minHeight: 44)
                            .accessibilityLabel("Название покупки")
                        Button { add() } label: {
                            Image(systemName: "plus").font(.system(size: 16, weight: .medium))
                                .frame(width: 44, height: 44)
                                .foregroundStyle(palette.buttonText)
                                .background(palette.button, in: RoundedRectangle(cornerRadius: 11))
                        }.buttonStyle(.plain)
                            .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                            .accessibilityLabel("Добавить покупку")
                    }.padding(3).background(.white.opacity(0.91), in: RoundedRectangle(cornerRadius: 12))
                    if store.shopping.items.isEmpty {
                        Text("Список пока пуст. Добавь первую покупку.")
                            .font(typeface.font(.subheadline)).foregroundStyle(.secondary)
                            .padding(.vertical, 12)
                    } else {
                        if !store.shopping.pending.isEmpty {
                            Text("Нужно купить").font(typeface.font(.caption, weight: .medium)).foregroundStyle(palette.ink).padding(.top, 4)
                            ForEach(store.shopping.pending) { item in purchaseRow(item) }
                        }

                    }
                    DisclosureGroup(isExpanded: $trashExpanded) {
                        if store.shopping.purchased.isEmpty {
                            Text("Корзина пуста").font(typeface.font(.subheadline)).foregroundStyle(.secondary)
                                .frame(maxWidth: .infinity, alignment: .leading).padding(.vertical, 8)
                        } else {
                            ForEach(store.shopping.purchased) { item in trashRow(item) }
                            Button(role: .destructive) { confirmClear = true } label: {
                                Label("Очистить корзину", systemImage: "trash")
                                    .font(typeface.font(.subheadline)).frame(maxWidth: .infinity, minHeight: 44)
                            }.buttonStyle(.plain).foregroundStyle(.red)
                        }
                    } label: {
                        Label("Корзина · \(store.shopping.purchased.count)", systemImage: "trash")
                            .font(typeface.font(.subheadline, weight: .medium)).foregroundStyle(palette.ink)
                            .frame(minHeight: 44)
                    }.padding(.horizontal, 12).background(.white.opacity(0.91), in: RoundedRectangle(cornerRadius: 12))

                }
            }.padding(.horizontal, 16).padding(.vertical, 10)
                .frame(maxWidth: .infinity, alignment: .leading)
        }.scrollDismissesKeyboard(.interactively)
            .tint(palette.accent)
            .alert("Изменить покупку", isPresented: Binding(get: { editing != nil }, set: { if !$0 { editing = nil } })) {
                TextField("Название", text: $editedName)
                Button("Сохранить") {
                    if let item = editing, !store.renamePurchase(item.id, to: editedName) { failed = true }
                    editing = nil
                }.disabled(editedName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                Button("Отмена", role: .cancel) { editing = nil }
            }
            .alert("Удалить покупку?", isPresented: Binding(get: { deleting != nil }, set: { if !$0 { deleting = nil } }), presenting: deleting) { item in
                Button("Удалить", role: .destructive) {
                    if !store.removePurchase(item.id) { failed = true }
                    deleting = nil
                }
                Button("Отмена", role: .cancel) { deleting = nil }
            } message: { item in Text(item.name) }
            .alert("Очистить корзину?", isPresented: $confirmClear) {
                Button("Очистить", role: .destructive) { if !store.clearPurchased() { failed = true } }
                Button("Отмена", role: .cancel) {}
            } message: { Text("Позиции, которые ещё нужно купить, останутся в списке.") }
            .alert("Не удалось сохранить покупку", isPresented: $failed) {
                Button("Понятно", role: .cancel) {}
            }
    }

    private func trashRow(_ item: ShoppingItem) -> some View {
        HStack(spacing: 4) {
            Text(item.name).font(typeface.font(.subheadline)).strikethrough()
                .foregroundStyle(.secondary).frame(maxWidth: .infinity, alignment: .leading)
            Button {
                withAnimation { if !store.togglePurchase(item.id) { failed = true } }
            } label: {
                Image(systemName: "arrow.uturn.backward").frame(width: 44, height: 44)
            }.buttonStyle(.plain).foregroundStyle(palette.accent)
                .accessibilityLabel("Восстановить " + item.name)
            Button(role: .destructive) {
                withAnimation { if !store.removePurchase(item.id) { failed = true } }
            } label: {
                Image(systemName: "trash").frame(width: 44, height: 44)
            }.buttonStyle(.plain).foregroundStyle(.red)
                .accessibilityLabel("Удалить навсегда " + item.name)
        }.padding(.leading, 6)
    }

    private func purchaseRow(_ item: ShoppingItem) -> some View {
        HStack(spacing: 0) {
            Button {
                withAnimation(.easeInOut(duration: 0.18)) {
                    if !store.togglePurchase(item.id) { failed = true }
                }
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: item.purchased ? "checkmark.circle.fill" : "circle")
                        .font(.system(size: 20, weight: .regular)).foregroundStyle(palette.accent)
                    Text(item.name).font(typeface.font(.subheadline))
                        .foregroundStyle(item.purchased ? Color.secondary : palette.ink)
                        .strikethrough(item.purchased)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }.padding(.leading, 10).padding(.vertical, 4)
                    .frame(minHeight: 44).contentShape(Rectangle())
            }.buttonStyle(.plain)
                .accessibilityLabel(item.name)
                .accessibilityHint(item.purchased ? "Вернуть в список покупок" : "Отметить купленным")
            Menu {
                Button { editedName = item.name; editing = item } label: { Label("Изменить", systemImage: "pencil") }
                Button(role: .destructive) { deleting = item } label: { Label("Удалить", systemImage: "trash") }
            } label: {
                Image(systemName: "ellipsis").foregroundStyle(palette.accent)
                    .frame(width: 44, height: 44)
            }.accessibilityLabel("Действия: " + item.name)
        }.background(theme.isRhythm ? Color.clear : .white.opacity(0.91), in: RoundedRectangle(cornerRadius: 12))
            .overlay(alignment: .bottom) { if theme.isRhythm { Divider().overlay(palette.shape.opacity(0.55)) } }
    }
}
private struct NotebookView: View {
    @EnvironmentObject private var store: ReminderStore
    @AppStorage("appearance.theme") private var classicTheme: AppearanceTheme = .green
    @AppStorage("appearance.rhythm") private var rhythmEnabled = true
    private var theme: AppearanceTheme { rhythmEnabled ? .rhythm : classicTheme.nonFloral }
    @AppStorage("appearance.font") private var typeface: InterfaceFont = .standard
    @State private var draft: Thought?
    @State private var converting: Thought?
    private var palette: Palette { theme.palette }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("Выгрузить из головы")
                    .font(typeface.font(.title3, weight: .regular))
                    .foregroundStyle(palette.ink)
                    .accessibilityAddTraits(.isHeader)
                    Text("Всё, что крутится в голове. Просто запиши — без даты и времени.")
                        .font(typeface.font(.subheadline)).foregroundStyle(.secondary)
                    if !store.notebookAvailable {
                        Text("Не удалось прочитать записи. Они не будут перезаписаны.")
                            .foregroundStyle(.red)
                    } else if store.notebook.notes.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            Image(systemName: "note.text").font(.system(size: 28, weight: .light)).foregroundStyle(palette.accent)
                            Text("Здесь пока тихо").font(typeface.font(.title3))
                            Text("Оставь здесь любую мысль, чтобы не держать её в голове.")
                                .font(typeface.font(.subheadline)).foregroundStyle(.secondary)
                        }.frame(maxWidth: .infinity, alignment: .leading).padding(16)
                            .background(Color.white.opacity(0.8), in: RoundedRectangle(cornerRadius: 12))
                    } else {
                        ForEach(store.notebook.ordered) { note in
                            VStack(alignment: .leading, spacing: 8) {
                                Button { draft = note } label: {
                                    HStack(alignment: .top) {
                                        Text(note.text).font(typeface.font(.body))
                                            .multilineTextAlignment(.leading)
                                            .foregroundStyle(palette.ink)
                                            .frame(maxWidth: .infinity, alignment: .leading)
                                        Image(systemName: "pencil").font(.system(size: 14))
                                            .foregroundStyle(palette.accent)
                                    }.contentShape(Rectangle())
                                }.buttonStyle(.plain)
                                HStack {
                                    Text(note.created.formatted(date: .abbreviated, time: .omitted))
                                        .font(typeface.font(.caption)).foregroundStyle(.secondary)
                                    Spacer()
                                    Button { converting = note } label: {
                                        Label("Напомнить", systemImage: "bell")
                                            .font(typeface.font(.subheadline))
                                            .foregroundStyle(palette.accent)
                                            .padding(.vertical, 8)
                                    }.buttonStyle(.plain)
                                }
                            }.padding(12)
                                .background(Color.white.opacity(0.85), in: RoundedRectangle(cornerRadius: 12))
                                .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(palette.accent.opacity(0.12), lineWidth: 0.7))
                        }
                    }
                }.padding(20)
            }.safeAreaInset(edge: .bottom) {
                Button { draft = Thought() } label: {
                    Label("Записать мысль", systemImage: "plus")
                        .font(typeface.font(.body, weight: .medium))
                        .frame(maxWidth: .infinity, minHeight: 46)
                        .foregroundStyle(palette.buttonText)
                        .background(palette.button, in: RoundedRectangle(cornerRadius: 11))
                }.buttonStyle(.plain).disabled(!store.notebookAvailable)
                    .padding(.horizontal, 24).padding(.vertical, 6)
                    .background(palette.paper.opacity(0.94))
            }
            .font(typeface.font(.body)).tint(palette.accent)
            .sheet(item: $draft) { note in ThoughtEditor(note: note) }
            .sheet(item: $converting) { note in
                ReminderEditor(reminder: note.reminderDraft(), sourceThoughtID: note.id)
            }
    }
}
private struct ThoughtEditor: View {
    @EnvironmentObject private var store: ReminderStore
    @Environment(\.dismiss) private var dismiss
    @AppStorage("appearance.theme") private var classicTheme: AppearanceTheme = .green
    @AppStorage("appearance.rhythm") private var rhythmEnabled = true
    private var theme: AppearanceTheme { rhythmEnabled ? .rhythm : classicTheme.nonFloral }
    @AppStorage("appearance.font") private var typeface: InterfaceFont = .standard
    @State private var note: Thought
    @State private var confirmDelete = false
    @State private var failed = false
    @FocusState private var focused: Bool
    init(note: Thought) { _note = State(initialValue: note) }
    private var exists: Bool { store.notebook.notes.contains { $0.id == note.id } }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Что у тебя на уме?", text: $note.text, axis: .vertical)
                        .lineLimit(4...12).focused($focused)
                        .foregroundStyle(theme.palette.ink)
                } footer: {
                    Text("Никаких сроков и уведомлений. Просто оставь мысль здесь.")
                }
                if exists {
                    Section {
                        Button("Удалить запись", role: .destructive) { confirmDelete = true }
                    }
                }
            }.scrollContentBackground(.hidden).background { BrandBackground() }
                .font(typeface.font(.body)).tint(theme.palette.accent)
                .navigationTitle(exists ? "Редактировать мысль" : "Новая мысль")
                .navigationBarTitleDisplayMode(.inline)
                .toolbarBackground(.hidden, for: .navigationBar)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) { Button("Отмена") { dismiss() } }
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Сохранить") {
                            if store.saveThought(note) { dismiss() } else { failed = true }
                        }.disabled(note.cleanedText.isEmpty)
                    }
                }
                .confirmationDialog("Удалить эту запись?", isPresented: $confirmDelete) {
                    Button("Удалить", role: .destructive) {
                        if store.removeThought(note.id) { dismiss() } else { failed = true }
                    }
                }
                .alert("Не удалось сохранить изменения", isPresented: $failed) {
                    Button("OK", role: .cancel) {}
                }
        }.onAppear { if !exists { focused = true } }
    }
}
private struct CharacterSettings: View {
    @EnvironmentObject private var store: ReminderStore
    @AppStorage("appearance.theme") private var classicTheme: AppearanceTheme = .green
    @AppStorage("appearance.rhythm") private var rhythmEnabled = true
    private var theme: AppearanceTheme { rhythmEnabled ? .rhythm : classicTheme.nonFloral }
    @AppStorage("appearance.font") private var typeface: InterfaceFont = .standard
    @State private var example = 0
    @State private var medication = false
    private var sample: Reminder {
        var reminder = Reminder()
        reminder.title = medication ? "Принять таблетку" : "Оплатить сплит"
        reminder.medication = medication
        reminder.vary = true
        return reminder
    }
    var body: some View {
        Form {
            Section {
                ForEach(ReminderCharacter.allCases) { choice in
                    Button {
                        example = 0
                        store.selectCharacter(choice)
                    } label: {
                        HStack(spacing: 12) {
                            Image(systemName: choice.symbol).foregroundStyle(theme.palette.accent)
                            Text(choice.name).foregroundStyle(theme.palette.ink)
                            Spacer()
                            if store.character == choice {
                                Image(systemName: "checkmark").foregroundStyle(theme.palette.accent)
                            }
                        }.frame(minHeight: 40).contentShape(Rectangle())
                    }.buttonStyle(.plain)
                        .accessibilityAddTraits(store.character == choice ? .isSelected : [])
                }
            } footer: {
                Text("Для развёрнутых уведомлений с включённым «Менять фразу».")
            }
            Section("Как будет звучать") {
                Picker("Пример", selection: $medication) {
                    Text("Обычное").tag(false)
                    Text("Таблетка").tag(true)
                }.pickerStyle(.segmented)
                VStack(alignment: .leading, spacing: 6) {
                    Text("Не забыла?").font(typeface.font(.caption)).foregroundStyle(theme.palette.accent)
                    if store.compactNotices {
                        Text(sample.title).font(typeface.font(.headline)).foregroundStyle(theme.palette.ink)
                        Text(sample.compactNotificationBody(at: example == 0 ? 0 : 1, occurrence: sample.start)).foregroundStyle(theme.palette.ink)
                    } else {
                        Text(sample.body(at: example, character: store.character)).foregroundStyle(theme.palette.ink)
                    }
                }.padding(.vertical, 6)
                Button(store.compactNotices ? "Следующий пример" : "Ещё фраза") { example = (example + 1) % (store.compactNotices ? 2 : ReminderCharacter.variantCount) }
            }
        }.scrollContentBackground(.hidden).background { BrandBackground() }
            .font(typeface.font(.body)).tint(theme.palette.accent)
            .navigationTitle("Характер напоминаний").navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(.hidden, for: .navigationBar)
    }
}
private struct SoundSettings: View {
    @EnvironmentObject private var store: ReminderStore
    @Environment(\.scenePhase) private var phase
    @AppStorage("appearance.theme") private var classicTheme: AppearanceTheme = .green
    @AppStorage("appearance.rhythm") private var rhythmEnabled = true
    private var theme: AppearanceTheme { rhythmEnabled ? .rhythm : classicTheme.nonFloral }
    @AppStorage("appearance.font") private var typeface: InterfaceFont = .standard
    @State private var previewing = false
    @State private var message: String?
    @State private var testing = false

    var body: some View {
        Form {
            Section {
                ForEach(NoticeTone.allCases) { choice in
                    Button {
                        store.selectTone(choice)
                        preview(choice)
                    } label: {
                        HStack(spacing: 12) {
                            Image(systemName: choice == .silent ? "speaker.slash" : "speaker.wave.2")
                                .font(.system(size: 16)).foregroundStyle(theme.palette.accent)
                            Text(choice.name).foregroundStyle(theme.palette.ink)
                            Spacer()
                            if store.tone == choice {
                                Image(systemName: "checkmark").foregroundStyle(theme.palette.accent)
                            }
                        }.frame(minHeight: 40).contentShape(Rectangle())
                    }.buttonStyle(.plain)
                        .disabled(previewing || testing)
                        .accessibilityAddTraits(store.tone == choice ? .isSelected : [])
                }
            } header: {
                Text("Мелодия")
            } footer: {
                Text("Нажми на мелодию, чтобы выбрать и прослушать её. Громкость зависит от системных настроек звука iPhone.")
            }
            Section("Проверка") {
                if store.tone != .silent && store.soundPermission != .enabled {
                    Text("Чтобы уведомления звучали, разреши «Звуки» в настройках iPhone.")
                        .font(typeface.font(.footnote)).foregroundStyle(.secondary)
                    Button("Открыть настройки iPhone") {
                        if let url = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(url) }
                    }
                }
                Button {
                    testing = true
                    Task {
                        defer { testing = false }
                        do {
                            try await store.testSound()
                            message = "Через 5 секунд появится пробное уведомление."
                        } catch { message = error.localizedDescription }
                    }
                } label: { Label("Проверить уведомление", systemImage: "bell.badge") }
                .disabled(testing || previewing)
                Text("Выбранный звук применяется ко всем напоминаниям. Системный звук проверяется настоящим уведомлением.")
                    .font(typeface.font(.footnote)).foregroundStyle(.secondary)
            }
        }.scrollContentBackground(.hidden).background { BrandBackground() }
            .font(typeface.font(.body)).tint(theme.palette.accent)
            .navigationTitle("Звук уведомлений").navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(.hidden, for: .navigationBar)
            .task(id: phase) { if phase == .active { await store.refreshSoundPermission() } }
            .alert("Звук уведомлений", isPresented: Binding(get: { message != nil }, set: { if !$0 { message = nil } })) {
                Button("OK") { message = nil }
            } message: { Text(message ?? "") }
    }

    private func preview(_ choice: NoticeTone) {
        guard choice != .silent, !previewing else { return }
        if choice == .system {
            previewing = true
            AudioServicesPlaySystemSoundWithCompletion(1007) {
                Task { @MainActor in previewing = false }
            }
            return
        }
        guard let filename = choice.filename else { return }
        let resource = (filename as NSString).deletingPathExtension
        guard let url = Bundle.main.url(forResource: resource, withExtension: "wav") else {
            message = "Файл мелодии не найден: " + filename
            return
        }
        var soundID: SystemSoundID = 0
        let status = AudioServicesCreateSystemSoundID(url as CFURL, &soundID)
        guard status == kAudioServicesNoError, soundID != 0 else {
            message = "Не удалось открыть «" + choice.name + "». Код iOS: " + String(status)
            return
        }
        let id = soundID
        previewing = true
        AudioServicesPlaySystemSoundWithCompletion(id) {
            AudioServicesDisposeSystemSoundID(id)
            Task { @MainActor in previewing = false }
        }
    }
}

    
private struct RetryIntervalField: View {
    @Binding var value: String
    private var valid: Bool { Int(value).map { Reminder.retryRange.contains($0) } ?? false }
    var body: some View {
        HStack {
            Text("Повторять через")
            Spacer()
            TextField("10", text: $value)
                .keyboardType(.numberPad)
                .multilineTextAlignment(.trailing)
                .frame(minWidth: 55, maxWidth: 85)
                .accessibilityLabel("Интервал повторного уведомления в минутах")
            Text("мин.").foregroundStyle(.secondary)
        }
        Menu("Готовые интервалы") {
            ForEach([5, 10, 15, 20, 30, 60, 120], id: \.self) { minutes in
                Button("\(minutes) мин.") { value = String(minutes) }
            }
        }
        if !valid {
            Text("Введи число от 1 до 1440 минут.").font(.footnote).foregroundStyle(.red)
        }
    }
}

private struct RetryDefaultsSettings: View {
    @AppStorage(Reminder.retryDefaultKey) private var defaultMinutes = 10
    @AppStorage("appearance.theme") private var classicTheme: AppearanceTheme = .green
    @AppStorage("appearance.rhythm") private var rhythmEnabled = true
    private var theme: AppearanceTheme { rhythmEnabled ? .rhythm : classicTheme.nonFloral }
    @AppStorage("appearance.font") private var typeface: InterfaceFont = .standard
    @State private var value = ""
    var body: some View {
        Form {
            Section {
                RetryIntervalField(value: $value)
            } footer: {
                Text("Интервал по умолчанию для новых напоминаний. Его можно изменить в каждом напоминании. Существующие записи не меняются.")
            }
        }
        .scrollContentBackground(.hidden)
        .background { BrandBackground() }
        .font(typeface.font(.body))
        .tint(theme.palette.accent)
        .navigationTitle("Интервал повторов")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { value = String(Reminder.validRetryMinutes(defaultMinutes)) }
        .onChange(of: value) { text in
            if let n = Int(text), Reminder.retryRange.contains(n) { defaultMinutes = n }
        }
    }
}



// A separate multiple-note notebook. Closed titles and bodies never enter
// the normal list, search index, reminder text, or app-switcher preview.
private struct PersonalNotesView: View {
    @ObservedObject var notes: NotesStore
    @EnvironmentObject private var store: ReminderStore
    @Environment(\.scenePhase) private var phase
    @AppStorage("appearance.theme") private var classicTheme: AppearanceTheme = .green
    @AppStorage("appearance.rhythm") private var rhythmEnabled = true
    private var theme: AppearanceTheme { rhythmEnabled ? .rhythm : classicTheme.nonFloral }
    @AppStorage("appearance.font") private var typeface: InterfaceFont = .standard
    @State private var inVault = false
    @State private var search = ""
    @State private var category: String? = nil
    @State private var editor: PersonalNote?
    @State private var editingPrivate = false
    @State private var protectDraft = false
    @State private var showGate = false
    @State private var noteToDelete: PersonalNote?
    @State private var error: String?
    @State private var remind = false
    @State private var reminderDate = Date().addingTimeInterval(3600)
    private var p: Palette { theme.palette }
    private var categories: [String] {
        let base = ["Здоровье", "Дом", "Работа", "Личное"]
        let extra = (inVault ? notes.privateNotes : notes.file.normal).map(\.category).filter { !base.contains($0) && !$0.isEmpty }
        return base + Array(Set(extra)).sorted()
    }
    private var visibleNotes: [PersonalNote] {
        PersonalNote.ordered(inVault ? notes.privateNotes : notes.file.normal, query: search, category: category)
    }

    var body: some View {
        Group {
            if !notes.readable {
                VStack(spacing: 12) {
                    Image(systemName: "exclamationmark.triangle")
                    Text("Блокнот недоступен. Сохранённые данные не будут перезаписаны.")
                }.padding(24)
            } else if showGate || (inVault && !notes.unlocked) {
                NotesGate(notes: notes, cancel: {
                    notes.lock(); showGate = false
                    if inVault { inVault = false; clearFilter() }
                }, success: { showGate = false })
                .id(inVault)
            } else if editor != nil {
                editView
            } else {
                listView
            }
        }
        .background { BrandBackground() }
        .foregroundStyle(p.ink)
        .font(typeface.font(.body))
        .tint(p.accent)
        .overlay {
            if phase != .active && (inVault || editingPrivate || protectDraft || showGate) {
                p.paper.ignoresSafeArea().overlay {
                    Image(systemName: "lock.fill").font(.largeTitle).foregroundStyle(p.accent)
                }.accessibilityHidden(true)
            }
        }
        .onChange(of: phase) { value in
            if value == .background { closeSensitive() }
            else if value == .inactive && notes.unlocked && !notes.busy { closeSensitive() }
        }
        .onChange(of: notes.unlocked) { value in
            if !value && (inVault || editingPrivate || protectDraft) {
                editor = nil; noteToDelete = nil; showGate = false; clearFilter()
            }
        }
        .onDisappear { closeSensitive() }
        .alert("Не удалось выполнить действие", isPresented: Binding(get: { error != nil }, set: { if !$0 { error = nil } })) {
            Button("Хорошо", role: .cancel) { error = nil }
        } message: { Text(error ?? "") }
        .confirmationDialog("Удалить заметку?", isPresented: Binding(get: { noteToDelete != nil }, set: { if !$0 { noteToDelete = nil } }), titleVisibility: .visible) {
            Button("Удалить", role: .destructive) {
                if let note = noteToDelete {
                    do {
                        try notes.delete(note.id, protected: inVault || editingPrivate)
                        if !store.setNoteReminder(note.id, fire: nil) { error = "Напоминание не удалось удалить." }
                        editor = nil
                    } catch { self.error = error.localizedDescription }
                }
                noteToDelete = nil
            }
            Button("Отмена", role: .cancel) { noteToDelete = nil }
        }
    }

    private func closeSensitive() {
        notes.lock()
        if inVault || editingPrivate || protectDraft || showGate {
            editor = nil; showGate = false; noteToDelete = nil; clearFilter()
            editingPrivate = false; protectDraft = false
        }
    }
    private func clearFilter() { search = ""; category = nil }
    private func start(_ note: PersonalNote = PersonalNote()) {
        editingPrivate = inVault
        protectDraft = inVault
        let date = store.noteReminderDate(note.id)
        remind = date != nil
        reminderDate = date ?? Date().addingTimeInterval(3600)
        editor = note
    }
    private func header(_ title: String) -> some View {
        Text(title)
            .font(theme.isRhythm && typeface == .standard ? .system(.title, design: .serif) : theme.isModern && typeface == .standard ? .system(.largeTitle, design: .serif) : typeface.font(.largeTitle))
            .foregroundStyle(p.ink).accessibilityAddTraits(.isHeader)
    }
    private func listViewBody() -> some View {
        VStack(alignment: .leading, spacing: theme.isRhythm ? 10 : 15) {
            if inVault {
                HStack {
                    Button { notes.lock(); inVault = false; clearFilter() } label: { Label("Заметки", systemImage: "chevron.left") }
                    Spacer()
                    Button { notes.lock(); clearFilter() } label: { Label("Закрыть", systemImage: "lock") }
                }.font(typeface.font(.subheadline)).foregroundStyle(p.accent)
            }
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    header(inVault ? "Закрытые заметки" : "Заметки")
                    Text(inVault ? "Только для тебя" : "Всё важное в одном месте").font(typeface.font(.subheadline)).foregroundStyle(.secondary)
                }
                Spacer()
                Button { start() } label: {
                    Image(systemName: "plus").font(.title2).frame(width: 46, height: 44)
                        .foregroundStyle(p.buttonText).background(p.button, in: RoundedRectangle(cornerRadius: 13))
                }.buttonStyle(.plain).accessibilityLabel("Новая заметка")
            }
            if inVault {
                Toggle("Вход через Face ID", isOn: Binding(get: { notes.file.faceID }, set: { value in
                    do { try notes.setFaceID(value) } catch { self.error = error.localizedDescription }
                })).disabled(!notes.canUseFaceID && !notes.file.faceID)
                    .padding(12).background(theme.panel, in: RoundedRectangle(cornerRadius: 12))
                Text("При смене Face ID потребуется пароль. Не забудь его: восстановить закрытые записи без ключа нельзя.")
                    .font(typeface.font(.caption)).foregroundStyle(.secondary)
            }
            HStack {
                Image(systemName: "magnifyingglass").foregroundStyle(p.accent)
                TextField("Поиск по заметкам", text: $search)
                if !search.isEmpty { Button { search = "" } label: { Image(systemName: "xmark.circle.fill") }.accessibilityLabel("Очистить поиск") }
            }.padding(12).background(theme.panel, in: RoundedRectangle(cornerRadius: 12))
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 7) {
                    categoryButton("Все", nil)
                    ForEach(categories, id: \.self) { cat in categoryButton(cat, cat) }
                }
            }
            if !inVault {
                Button {
                    clearFilter(); inVault = true
                } label: {
                    HStack(spacing: 12) {
                        Image(systemName: "lock.fill").font(.title2).foregroundStyle(p.accent)
                            .frame(width: 43, height: 43).background(theme.panel, in: RoundedRectangle(cornerRadius: 12))
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Закрытые заметки").font(typeface.font(.headline))
                            Text("Пароль или Face ID").font(typeface.font(.caption)).foregroundStyle(.secondary)
                        }
                        Spacer(); Image(systemName: "chevron.right").foregroundStyle(p.accent)
                    }.padding(13).background(p.shape.opacity(0.75), in: RoundedRectangle(cornerRadius: 14))
                }.buttonStyle(.plain)
            }
            if visibleNotes.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Image(systemName: "note.text").font(.title2).foregroundStyle(p.accent)
                    Text(search.isEmpty && category == nil ? "Пока нет заметок" : "Ничего не найдено").font(typeface.font(.headline))
                    Text("Создай столько заметок, сколько нужно. Точную дату можно добавить позже.").font(typeface.font(.subheadline)).foregroundStyle(.secondary)
                }.frame(maxWidth: .infinity, alignment: .leading).padding(16).background(theme.panel, in: RoundedRectangle(cornerRadius: 13))
            } else {
                if visibleNotes.contains(where: { $0.pinned }) {
                    Text("Закреплённые").font(typeface.font(.subheadline, weight: .medium)).foregroundStyle(.secondary)
                    ForEach(visibleNotes.filter { $0.pinned }) { noteRow($0) }
                }
                if visibleNotes.contains(where: { !$0.pinned }) {
                    Text("Все заметки").font(typeface.font(.subheadline, weight: .medium)).foregroundStyle(.secondary)
                    ForEach(visibleNotes.filter { !$0.pinned }) { noteRow($0) }
                }
            }
            if !inVault && !store.notebook.notes.isEmpty {
                NavigationLink { NotebookView().toolbar(.visible, for: .navigationBar).navigationTitle("Сохранённые мысли") } label: {
                    Label("Ранее сохранённые мысли", systemImage: "book.closed").font(typeface.font(.subheadline))
                }
            }
        }
    }
    private var listView: some View {
        ScrollView { listViewBody().padding(20).frame(maxWidth: .infinity, alignment: .leading) }
    }
    private func categoryButton(_ label: String, _ value: String?) -> some View {
        Button { category = value } label: {
            Text(label).font(typeface.font(.caption, weight: .medium)).padding(.horizontal, 12).padding(.vertical, 8)
                .foregroundStyle(category == value ? p.buttonText : p.ink)
                .background(category == value ? p.button : p.shape.opacity(0.6), in: Capsule())
        }.buttonStyle(.plain)
    }
    private func noteRow(_ note: PersonalNote) -> some View {
        Button { start(note) } label: {
            VStack(alignment: .leading, spacing: 7) {
                HStack {
                    Text(note.displayTitle).font(typeface.font(theme.isRhythm ? .subheadline : .headline, weight: .medium)).lineLimit(2)
                    Spacer()
                    if note.pinned { Image(systemName: "pin.fill").font(.caption).foregroundStyle(p.accent) }
                    Image(systemName: "chevron.right").font(.caption).foregroundStyle(p.accent)
                }
                if !note.text.isEmpty {
                    Text(note.text).font(typeface.font(.subheadline)).foregroundStyle(.secondary).lineLimit(2)
                }
                if !note.checklist.isEmpty {
                    Text("Список: \(note.checklist.filter { $0.done }.count)/\(note.checklist.count)").font(typeface.font(.caption)).foregroundStyle(.secondary)
                }
                HStack {
                    Text(note.category.isEmpty ? "Личное" : note.category)
                    Spacer()
                    if let date = note.date {
                        Label(date.formatted(date: .abbreviated, time: .omitted), systemImage: "calendar")
                    } else { Text("Дата не назначена") }
                    if store.noteReminderDate(note.id) != nil { Image(systemName: "bell") }
                }.font(typeface.font(.caption)).foregroundStyle(p.accent)
            }.frame(maxWidth: .infinity, alignment: .leading).padding(theme.isRhythm ? 9 : 13)
                .background(note.pinned ? (theme.isWarm ? theme.finishedCard : p.shape.opacity(0.65)) : theme.isRhythm ? Color.clear : theme.panel,
                            in: RoundedRectangle(cornerRadius: 13))
                .overlay(alignment: .bottom) { if theme.isRhythm { Divider().overlay(p.shape.opacity(0.55)) } }
                .contentShape(Rectangle())
        }.buttonStyle(.plain)
    }

    private var draftBinding: Binding<PersonalNote> {
        Binding(get: { editor ?? PersonalNote() }, set: { editor = $0 })
    }
    private var editView: some View {
        let draft = draftBinding
        let isExisting = notes.file.normal.contains { $0.id == editor?.id } || notes.privateNotes.contains { $0.id == editor?.id }
        return ScrollView {
            VStack(alignment: .leading, spacing: theme.isRhythm ? 10 : 15) {
                HStack {
                    header(isExisting ? "Заметка" : "Новая заметка")
                    Spacer()
                    Button("Отмена") { editor = nil; protectDraft = false; editingPrivate = false; if !inVault { notes.lock() } }.foregroundStyle(p.accent)
                }
                Text("Название").font(typeface.font(.caption, weight: .medium)).foregroundStyle(.secondary)
                TextField("Название заметки", text: draft.title)
                    .padding(14).background(theme.panel, in: RoundedRectangle(cornerRadius: 12))
                Text("Текст заметки").font(typeface.font(.caption, weight: .medium)).foregroundStyle(.secondary)
                TextEditor(text: draft.text).frame(minHeight: 125)
                    .scrollContentBackground(.hidden).padding(9).background(theme.panel, in: RoundedRectangle(cornerRadius: 12))
                VStack(alignment: .leading, spacing: 10) {
                    ForEach(draft.checklist) { $item in
                        HStack {
                            Button { item.done.toggle() } label: { Image(systemName: item.done ? "checkmark.circle.fill" : "circle").foregroundStyle(p.accent) }
                                .accessibilityLabel(item.done ? "Снять отметку" : "Отметить выполненным")
                            TextField("Пункт списка", text: $item.text)
                            Button { let id = item.id; draft.wrappedValue.checklist.removeAll { $0.id == id } } label: {
                                Image(systemName: "minus.circle").foregroundStyle(.secondary)
                            }.accessibilityLabel("Удалить пункт")
                        }.buttonStyle(.plain)
                    }
                    Button { draft.wrappedValue.checklist.append(NoteCheck()) } label: { Label("Добавить пункт списка", systemImage: "checklist") }.foregroundStyle(p.accent)
                }.padding(13).background(theme.panel, in: RoundedRectangle(cornerRadius: 12))
                Text("Организация").font(typeface.font(.caption, weight: .medium)).foregroundStyle(.secondary)
                VStack(alignment: .leading, spacing: 13) {
                    TextField("Категория", text: draft.category)
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack {
                            ForEach(["Здоровье", "Дом", "Работа", "Личное"], id: \.self) { cat in
                                Button(cat) { draft.wrappedValue.category = cat }
                                    .font(typeface.font(.caption)).padding(6).background(p.shape.opacity(0.65), in: Capsule())
                            }
                        }.buttonStyle(.plain)
                    }
                    Divider()
                    Toggle("Указать дату", isOn: Binding(get: { editor?.date != nil }, set: { isOn in draft.wrappedValue.date = isOn ? Date() : nil }))
                    if editor?.date != nil {
                        DatePicker("Дата", selection: Binding(get: { editor?.date ?? Date() }, set: { draft.wrappedValue.date = $0 }), displayedComponents: .date)
                    }
                    Divider()
                    Toggle("Напомнить", isOn: $remind)
                    if remind {
                        DatePicker("Когда", selection: $reminderDate)
                        Text("Уведомление будет называться «Проверить заметку» и не покажет её содержимое.").font(typeface.font(.caption)).foregroundStyle(.secondary)
                    }
                }.padding(13).background(theme.panel, in: RoundedRectangle(cornerRadius: 12))
                VStack(spacing: 12) {
                    Toggle("Закрепить заметку", isOn: draft.pinned)
                    Divider()
                    Toggle("Закрыть паролем", isOn: $protectDraft)
                }.padding(13).background(theme.panel, in: RoundedRectangle(cornerRadius: 12))
                Button {
                    if protectDraft && !notes.unlocked { showGate = true; return }
                    saveDraft()
                } label: {
                    Text("Сохранить заметку").font(typeface.font(.headline))
                        .frame(maxWidth: .infinity, minHeight: 46).foregroundStyle(p.buttonText)
                        .background(p.button, in: RoundedRectangle(cornerRadius: 12))
                }.buttonStyle(.plain).disabled(!(editor?.valid ?? false))
                if isExisting {
                    Button("Удалить заметку", role: .destructive) { noteToDelete = editor }.frame(maxWidth: .infinity)
                }
            }.padding(20)
        }.scrollDismissesKeyboard(.interactively)
    }
    private func saveDraft() {
        guard var note = editor else { return }
        guard !remind || reminderDate > Date() || store.noteReminderDate(note.id) == reminderDate else {
            error = "Выбери будущее время напоминания."; return
        }
        note.category = note.category.trimmingCharacters(in: .whitespacesAndNewlines)
        if note.category.isEmpty { note.category = "Личное" }
        do {
            try notes.save(note, protected: protectDraft)
            if !store.setNoteReminder(note.id, fire: remind ? reminderDate : nil) {
                error = "Заметка сохранена, но напоминание не удалось изменить."; return
            }
            editor = nil; editingPrivate = false; protectDraft = false
            if !inVault { notes.lock() }
        } catch { self.error = error.localizedDescription }
    }
}

private struct NotesGate: View {
    @ObservedObject var notes: NotesStore
    let cancel: () -> Void
    let success: () -> Void
    @Environment(\.scenePhase) private var phase
    @AppStorage("appearance.theme") private var classicTheme: AppearanceTheme = .green
    @AppStorage("appearance.rhythm") private var rhythmEnabled = true
    private var theme: AppearanceTheme { rhythmEnabled ? .rhythm : classicTheme.nonFloral }
    @AppStorage("appearance.font") private var typeface: InterfaceFont = .standard
    @State private var password = ""
    @State private var confirmation = ""
    @State private var message: String?
    private var p: Palette { theme.palette }
    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                HStack { Button(action: cancel) { Label("Назад", systemImage: "chevron.left") }; Spacer() }.foregroundStyle(p.accent)
                Image(systemName: "lock.fill").font(.system(size: 42, weight: .light)).foregroundStyle(p.accent)
                    .frame(width: 104, height: 104).background(p.shape, in: Circle()).padding(.top, 32)
                Text(notes.configured ? "Закрытые заметки" : "Создать пароль")
                    .font(theme.isModern && typeface == .standard ? .system(.title, design: .serif) : typeface.font(.title))
                    .foregroundStyle(p.ink)
                Text(notes.configured ? "Только для тебя" : "Минимум 8 символов. Сохрани пароль: восстановить его невозможно.")
                    .font(typeface.font(.subheadline)).foregroundStyle(.secondary).multilineTextAlignment(.center)
                SecureField(notes.configured ? "Введите пароль" : "Новый пароль", text: $password)
                    .textContentType(notes.configured ? .password : .newPassword)
                    .padding(14).background(theme.panel, in: RoundedRectangle(cornerRadius: 12))
                if !notes.configured {
                    SecureField("Повтори пароль", text: $confirmation).textContentType(.newPassword)
                        .padding(14).background(theme.panel, in: RoundedRectangle(cornerRadius: 12))
                }
                Button {
                    let create = !notes.configured
                    let value = password
                    password = ""; confirmation = ""; message = nil
                    Task {
                        do { try await notes.preparePassword(value, create: create); success() }
                        catch { message = error.localizedDescription }
                    }
                } label: {
                    Text(notes.configured ? "Открыть" : "Создать пароль")
                        .frame(maxWidth: .infinity, minHeight: 46)
                        .foregroundStyle(p.buttonText).background(p.button, in: RoundedRectangle(cornerRadius: 12))
                }.buttonStyle(.plain)
                    .disabled(notes.busy || password.isEmpty || (!notes.configured && (password.count < 8 || password != confirmation)))
                if notes.configured && notes.file.faceID {
                    Button {
                        password = ""; confirmation = ""; message = nil
                        Task {
                            do { try await notes.unlockFaceID(); success() }
                            catch { message = error.localizedDescription }
                        }
                    } label: {
                        Label("Войти через Face ID", systemImage: "faceid")
                            .frame(maxWidth: .infinity, minHeight: 46).foregroundStyle(p.accent)
                            .background(theme.panel, in: RoundedRectangle(cornerRadius: 12))
                    }.buttonStyle(.plain).disabled(notes.busy)
                }
                if notes.busy { ProgressView() }
                if let message { Text(message).font(typeface.font(.footnote)).foregroundStyle(.red).multilineTextAlignment(.center) }
                VStack(spacing: 5) {
                    Text("Содержимое скрыто").font(typeface.font(.headline)).foregroundStyle(p.accent)
                    Text("Автоблокировка при выходе").font(typeface.font(.caption)).foregroundStyle(.secondary)
                }.frame(maxWidth: .infinity).padding(15).background(p.shape.opacity(0.55), in: RoundedRectangle(cornerRadius: 12))
            }.padding(24)
        }
        .onChange(of: phase) { value in if value == .background { password = ""; confirmation = ""; message = nil } }
        .onDisappear { password = ""; confirmation = "" }
    }
}
