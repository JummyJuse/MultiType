import Foundation
precondition(FontStyle.plain.apply("Hello") == "Hello")
precondition(FontStyle.bold.apply("Ab9") == "𝐀𝐛𝟗")
precondition(FontStyle.italic.apply("h") == "ℎ")
precondition(FontStyle.double.apply("CHNPQRZ") == "ℂℍℕℙℚℝℤ")
precondition(FontStyle.circled.apply("A0") == "Ⓐ⓪")
precondition(FontStyle.mono.apply("ñ🙂") == "ñ🙂")
print("Font checks passed")

let original = CustomLetters.original
precondition(CustomLetters.valid(original))
precondition(CustomLetters.decode(CustomLetters.encode(original)!) == original)
precondition(CustomLetters.decode("MultiType-layout-v1:a|b") == nil)
precondition(CustomLetters.rows(original).map(\.count) == [10,9,7])
let repeated = Array(repeating: "ñ", count: 26)
precondition(CustomLetters.decode(CustomLetters.encode(repeated)!) == repeated)
precondition(!CustomLetters.valid(Array(repeating: "ab", count: 26)))
print("Custom layout checks passed")
