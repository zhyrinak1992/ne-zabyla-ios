import Foundation
import CoreText
let samples = Array("АБВГДЕЁЖЗИЙКЛМНОПРСТУФХЦЧШЩЪЫЬЭЮЯабвгдеёжзийклмнопрстуфхцчшщъыьэюя0123456789".utf16)
for name in ["MarckScript-Regular", "Pacifico-Regular", "Neucha"] {
    let url = URL(fileURLWithPath: "Sources/Fonts/\(name).ttf")
    guard CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil) else { fatalError("Registration failed: \(name)") }
    let font = CTFontCreateWithName(name as CFString, 20, nil)
    precondition(CTFontCopyPostScriptName(font) as String == name, "Wrong font: \(name)")
    var glyphs = Array(repeating: CGGlyph(0), count: samples.count)
    precondition(CTFontGetGlyphsForCharacters(font, samples, &glyphs, samples.count), "Missing Cyrillic: \(name)")
    print("PASS: \(name) — all Russian letters and digits")
}
