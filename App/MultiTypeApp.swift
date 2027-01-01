import SwiftUI
import Translation
import UIKit

@main
struct MultiTypeApp: App {
    var body: some Scene { WindowGroup { SetupView() } }
}

struct SetupView: View {
    @State private var source = "en"
    @State private var target = "es"
    @State private var sample = "I just walked past a woman."
    @State private var result = ""
    @State private var status = "Choose languages to download."
    @State private var configuration: TranslationSession.Configuration?
    @State private var busy = false
    @State private var prepareOnly = false
    @State private var font: FontStyle = .plain
    @State private var keyboardTest = ""
    var body: some View {
        NavigationStack {
            Form {
                Section {
                    HStack(spacing: 14) {
                        Image(systemName: "textformat.abc").font(.system(size: 36, weight: .bold)).foregroundStyle(.mint)
                        VStack(alignment: .leading) {
                            Text("MultiType").font(.largeTitle.bold())
                            Text("Your words, in any style.").foregroundStyle(.secondary)
                        }
                    }.padding(.vertical, 8)
                    Button("Open keyboard settings") {
                        if let url = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(url) }
                    }
                    Text("Settings → General → Keyboard → Keyboards → Add New Keyboard → MultiType. Enable Full Access only for clipboard features.").font(.footnote)
                }
                Section("Translation languages") {
                    Picker("From", selection: $source) { ForEach(TypingLanguage.choices) { Text($0.name).tag($0.id) } }
                    Picker("To", selection: $target) { ForEach(TypingLanguage.choices) { Text($0.name).tag($0.id) } }
                    Button("Download / prepare languages") { start(prepare: true) }.disabled(busy || source == target)
                    TextField("Try a sentence", text: $sample, axis: .vertical)
                    Button("Test translation") { start(prepare: false) }.disabled(busy || source == target || sample.isEmpty)
                    if !result.isEmpty { Text(result).foregroundStyle(.mint).textSelection(.enabled) }
                    Text(status).font(.footnote).foregroundStyle(.secondary)
                }
                Section("Font studio") {
                    Picker("Style", selection: $font) { ForEach(FontStyle.allCases) { Text($0.rawValue).tag($0) } }
                    Text(font.apply(sample)).textSelection(.enabled)
                    Button("Copy styled text") { UIPasteboard.general.string = font.apply(sample) }
                }
                Section("Custom letter keyboard") {
                    NavigationLink("Edit individual keys") { CustomLayoutEditor() }
                    Text("Make a second layout where each of the 26 letter keys types a letter of your choice. Space, shift, delete and return stay in place.").font(.footnote)
                }
                Section("Try your keyboard") {
                    TextField("Tap here and switch keyboards", text: $keyboardTest, axis: .vertical)
                    Text("Tap the globe key to switch. In MultiType, tap Translate to compose, or Clipboard to translate copied messages.").font(.footnote)
                }
                Section("Privacy") {
                    Text("Translation uses Apple's on-device models. MultiType does not send messages to a custom server, and clipboard history is disabled by default.").font(.footnote)
                }
            }.navigationTitle("Keyboard setup").tint(.teal)
                .translationTask(configuration) { session in
                    do {
                        try await session.prepareTranslation()
                        if prepareOnly {
                            status = "Languages ready. Use the same pair in the keyboard."
                        } else {
                            result = try await session.translate(sample).targetText
                            status = "Translation complete."
                        }
                    } catch { status = "Translation unavailable: \(error.localizedDescription)" }
                    busy = false
                }
        }
    }
    private func start(prepare: Bool) {
        prepareOnly = prepare
        busy = true
        result = ""
        status = "Preparing translation…"
        configuration = .init(source: TypingLanguage.get(source).locale, target: TypingLanguage.get(target).locale)
        configuration?.invalidate()
    }
}


struct CustomLayoutEditor: View {
    @State private var letters = Array(repeating: "e", count: 26)
    @State private var selected = 0
    @State private var replacement = ""
    @State private var saved = ""
    @FocusState private var editing: Bool
    var body: some View {
        Form {
            Section("Tap a key to edit") {
                VStack(spacing: 6) {
                    ForEach(0..<3, id: \.self) { row in
                        HStack(spacing: 4) {
                            ForEach(indices(row), id: \.self) { i in
                                Button {
                                    selected = i
                                    replacement = letters[i]
                                    editing = true
                                } label: {
                                    Text(letters[i]).font(.system(size: 21, weight: .medium))
                                        .frame(maxWidth: .infinity, minHeight: 40)
                                        .background(i == selected ? Color.teal.opacity(0.35) : Color.gray.opacity(0.15), in: RoundedRectangle(cornerRadius: 6))
                                }.buttonStyle(.plain)
                                .accessibilityLabel("Key \(i + 1), \(letters[i])")
                            }
                        }.padding(.horizontal, row == 1 ? 12 : row == 2 ? 26 : 0)
                    }
                }
                HStack {
                    Text("Key \(selected + 1)")
                    TextField("One letter", text: $replacement)
                        .focused($editing)
                        .autocorrectionDisabled()
                        .textInputAutocapitalization(.never)
                    Button("Set") {
                        if replacement.count == 1, replacement.first?.isLetter == true {
                            letters[selected] = replacement
                            persist()
                            editing = false
                        }
                    }.disabled(replacement.count != 1 || replacement.first?.isLetter != true)
                }
                Button("Fill every key with this letter") {
                    guard replacement.count == 1, replacement.first?.isLetter == true else { return }
                    letters = Array(repeating: replacement, count: 26)
                    persist()
                    editing = false
                }.disabled(replacement.count != 1 || replacement.first?.isLetter != true)
                Text("With autocorrect enabled, each key remembers its QWERTY position. Type with the repeated letters, then press space to reveal and correct the intended word.").font(.footnote)
                Button("Reset to QWERTY", role: .destructive) {
                    letters = CustomLetters.original
                    replacement = letters[selected]
                    persist()
                }
            }
            Section("Apply to keyboard") {
                Button("Copy layout") {
                    guard let code = CustomLetters.encode(letters) else { return }
                    UIPasteboard.general.string = code
                    persist()
                    saved = "Copied. In MultiType, tap ••• → Layout → Import copied layout."
                    editing = false
                }
                Text("For sideloading compatibility, the app transfers the layout through the clipboard rather than requiring an App Group entitlement. Enable Full Access, then import it once. Your layout is saved locally in the keyboard.").font(.footnote)
                if !saved.isEmpty { Text(saved).foregroundStyle(.teal).font(.footnote) }
                TextField("Test the layout here", text: $testText)
            }
        }.navigationTitle("Letter layout")
        .onAppear {
            let stored = UserDefaults.standard.stringArray(forKey: "editableCustomLetters") ?? []
            if CustomLetters.valid(stored) { letters = stored }
            replacement = letters[selected]
        }
    }
    @State private var testText = ""
    private func persist() { UserDefaults.standard.set(letters, forKey: "editableCustomLetters") }
    private func indices(_ row: Int) -> Range<Int> {
        switch row {
        case 0: return 0..<10
        case 1: return 10..<19
        default: return 19..<26
        }
    }
}
