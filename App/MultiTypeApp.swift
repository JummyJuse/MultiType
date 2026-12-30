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
