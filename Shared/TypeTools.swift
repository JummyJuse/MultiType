import Foundation
import NaturalLanguage

struct TypingLanguage: Identifiable, Hashable {
    let id: String
    let name: String
    var locale: Locale.Language { Locale.Language(identifier: id) }
    static let choices = [
        Self(id: "en", name: "English"), Self(id: "es", name: "Spanish"),
        Self(id: "fr", name: "French"), Self(id: "de", name: "German"),
        Self(id: "it", name: "Italian"), Self(id: "pt", name: "Portuguese"),
        Self(id: "ja", name: "Japanese"), Self(id: "ko", name: "Korean"),
        Self(id: "zh-Hans", name: "Chinese (Simplified)"), Self(id: "ar", name: "Arabic"),
        Self(id: "ru", name: "Russian"), Self(id: "tr", name: "Turkish"),
        Self(id: "nl", name: "Dutch"), Self(id: "pl", name: "Polish"),
        Self(id: "uk", name: "Ukrainian"), Self(id: "vi", name: "Vietnamese")
    ]
    static func get(_ id: String) -> Self { choices.first { $0.id == id } ?? choices[0] }
    static func detect(_ text: String, fallback: String) -> String {
        let recognizer = NLLanguageRecognizer()
        recognizer.processString(text)
        let id = recognizer.dominantLanguage?.rawValue ?? fallback
        return choices.first { $0.id == id }?.id ?? fallback
    }
}

enum FontStyle: String, CaseIterable, Identifiable {
    case plain = "Plain", bold = "Bold", italic = "Italic", boldItalic = "Bold italic",
         script = "Script", gothic = "Gothic", mono = "Monospace", double = "Double struck",
         sans = "Sans serif", sansBold = "Sans bold", circled = "Circled",
         wide = "Fullwidth", small = "Small caps", underline = "Underline", strike = "Strike"
    var id: String { rawValue }
    func apply(_ input: String) -> String {
        if self == .plain { return input }
        if self == .underline || self == .strike {
            return input.map { $0.isWhitespace ? String($0) : String($0) + (self == .underline ? "\u{0332}" : "\u{0336}") }.joined()
        }
        if self == .small {
            let a = Array("ABCDEFGHIJKLMNOPQRSTUVWXYZ")
            let b = Array("ᴀʙᴄᴅᴇꜰɢʜɪᴊᴋʟᴍɴᴏᴘǫʀꜱᴛᴜᴠᴡxʏᴢ")
            return input.map { c in
                let up = String(c).uppercased()
                if up.count == 1, let first = up.first, let i = a.firstIndex(of: first) { return String(b[i]) }
                return String(c)
            }.joined()
        }
        let bases: (UInt32, UInt32, UInt32?)
        switch self {
        case .bold: bases = (0x1D400,0x1D41A,0x1D7CE)
        case .italic: bases = (0x1D434,0x1D44E,nil)
        case .boldItalic: bases = (0x1D468,0x1D482,nil)
        case .script: bases = (0x1D4D0,0x1D4EA,nil)
        case .gothic: bases = (0x1D56C,0x1D586,nil)
        case .mono: bases = (0x1D670,0x1D68A,0x1D7F6)
        case .double: bases = (0x1D538,0x1D552,0x1D7D8)
        case .sans: bases = (0x1D5A0,0x1D5BA,0x1D7E2)
        case .sansBold: bases = (0x1D5D4,0x1D5EE,0x1D7EC)
        case .circled: bases = (0x24B6,0x24D0,nil)
        case .wide: bases = (0xFF21,0xFF41,0xFF10)
        default: return input
        }
        let special: [UInt32: UInt32] = [67:0x2102,72:0x210D,78:0x2115,80:0x2119,81:0x211A,82:0x211D,90:0x2124]
        return input.unicodeScalars.map { s -> String in
            let v = s.value
            var result: UInt32 = v
            if self == .double, let alt = special[v] { result = alt }
            else if self == .italic && v == 104 { result = 0x210E }
            else if v >= 65 && v <= 90 { result = bases.0 + v - 65 }
            else if v >= 97 && v <= 122 { result = bases.1 + v - 97 }
            else if self == .circled && v == 48 { result = 0x24EA }
            else if self == .circled && v >= 49 && v <= 57 { result = 0x2460 + v - 49 }
            else if v >= 48 && v <= 57, let base = bases.2 { result = base + v - 48 }
            return UnicodeScalar(result).map { String($0) } ?? String(s)
        }.joined()
    }
}

enum Extras {
    static let symbols = ["→","←","↑","↓","↔","∞","π","√","≈","≠","≤","≥","±","×","÷","Ω","μ","∆","∑","∫","°","©","™","★","☆","♡","♥","✦","✧","♪","✓","•","…","—","¿","¡","ñ","é","á","í","ó","ú","ü","ç"]
    static let faces = ["(•‿•)","(¬_¬)","(╥﹏╥)","(ง'̀-'́)ง","(づ｡◕‿‿◕｡)づ","(¬‿¬)","¯\\_(ツ)_/¯","(｡♥‿♥｡)","(◕ᴗ◕✿)","(⌐■_■)"]
}


// A versioned, validated layout exchange. No shared signing entitlement required.
enum CustomLetters {
    static let original = Array("qwertyuiopasdfghjklzxcvbnm").map(String.init)
    static let prefix = "MultiType-layout-v1:"
    static func valid(_ letters: [String]) -> Bool {
        letters.count == 26 && letters.allSatisfy { $0.count == 1 && $0.first?.isLetter == true }
    }
    static func encode(_ letters: [String]) -> String? {
        guard valid(letters) else { return nil }
        return prefix + letters.joined(separator: "|")
    }
    static func decode(_ text: String) -> [String]? {
        guard text.hasPrefix(prefix) else { return nil }
        let letters = String(text.dropFirst(prefix.count)).components(separatedBy: "|")
        return valid(letters) ? letters : nil
    }
    static func rows(_ letters: [String]) -> [[String]] {
        let v = valid(letters) ? letters : original
        return [Array(v[0..<10]), Array(v[10..<19]), Array(v[19..<26])]
    }
}
