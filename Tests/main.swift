import Foundation
precondition(FontStyle.plain.apply("Hello") == "Hello")
precondition(FontStyle.bold.apply("Ab9") == "𝐀𝐛𝟗")
precondition(FontStyle.italic.apply("h") == "ℎ")
precondition(FontStyle.double.apply("CHNPQRZ") == "ℂℍℕℙℚℝℤ")
precondition(FontStyle.circled.apply("A0") == "Ⓐ⓪")
precondition(FontStyle.mono.apply("ñ🙂") == "ñ🙂")
print("Font checks passed")
