import UIKit
import Translation

final class KeyboardViewController: UIInputViewController {
    private let prefs = UserDefaults.standard
    private var source = "en"
    private var target = "es"
    private var autoDetect = false
    private var style = FontStyle.plain
    private var theme = "Midnight"
    private var haptics = true
    private var live = true
    private var historyEnabled = false
    private var clipboardHistory: [String] = []
    private var composing = false
    private var draft = ""
    private var translated = ""
    private var status = ""
    private var shift = false
    private var caps = false
    private var lastShift = Date.distantPast
    private var page = 0
    private var task: Task<Void, Never>?
    private var generation = 0
    private var root = UIStackView()
    private let preview = UILabel()
    private let output = UILabel()
    private let statusLabel = UILabel()
    private var insertButton: UIButton?
    private var heightConstraint: NSLayoutConstraint?
    private let feedback = UIImpactFeedbackGenerator(style: .soft)
    private var accent: UIColor { theme == "Lavender" ? UIColor(red: 0.76, green: 0.68, blue: 1, alpha: 1) : UIColor(red: 0.42, green: 0.95, blue: 0.76, alpha: 1) }
    private var dark: Bool { theme != "Paper" }
    private var ink: UIColor { dark ? .white : UIColor(white: 0.12, alpha: 1) }
    private var keyColor: UIColor { dark ? UIColor(white: theme == "OLED" ? 0.12 : 0.22, alpha: 1) : UIColor(white: 0.91, alpha: 1) }
    private var bg: UIColor { dark ? UIColor(white: theme == "OLED" ? 0 : 0.09, alpha: 1) : .white }

    override func viewDidLoad() {
        super.viewDidLoad()
        source = prefs.string(forKey: "source") ?? "en"
        target = prefs.string(forKey: "target") ?? "es"
        theme = prefs.string(forKey: "theme") ?? "Midnight"
        style = FontStyle(rawValue: prefs.string(forKey: "font") ?? "") ?? .plain
        haptics = prefs.object(forKey: "haptics") as? Bool ?? true
        live = prefs.object(forKey: "live") as? Bool ?? true
        autoDetect = prefs.bool(forKey: "autoDetect")
        build()
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        task?.cancel()
        generation += 1
        clipboardHistory.removeAll()
        draft = ""; translated = ""; composing = false
    }
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        build()
    }

    private func stack(_ axis: NSLayoutConstraint.Axis, spacing: CGFloat = 5) -> UIStackView {
        let s = UIStackView()
        s.axis = axis; s.spacing = spacing; s.alignment = .fill; s.distribution = .fill
        return s
    }
    private func key(_ title: String, large: Bool = false, highlighted: Bool = false, action: (() -> Void)? = nil) -> UIButton {
        let b = UIButton(type: .system)
        b.setTitle(title, for: .normal)
        b.titleLabel?.font = .systemFont(ofSize: large ? 20 : 12, weight: large ? .regular : .semibold)
        b.titleLabel?.adjustsFontSizeToFitWidth = true
        b.titleLabel?.minimumScaleFactor = 0.5
        b.titleLabel?.lineBreakMode = .byClipping
        b.setTitleColor(highlighted ? UIColor(white: 0.08, alpha: 1) : ink, for: .normal)
        b.backgroundColor = highlighted ? accent : keyColor
        b.layer.cornerRadius = 8
        b.clipsToBounds = true
        b.accessibilityLabel = title
        if let action {
            b.addAction(UIAction { [weak self] _ in
                if self?.haptics == true { self?.feedback.impactOccurred() }
                action()
            }, for: .touchUpInside)
        }
        return b
    }
    private func menuKey(_ title: String, items: [UIMenuElement]) -> UIButton {
        let b = key(title)
        b.menu = UIMenu(children: items)
        b.showsMenuAsPrimaryAction = true
        return b
    }
    private func menuAction(_ title: String, checked: Bool = false, action: @escaping () -> Void) -> UIAction {
        UIAction(title: title, state: checked ? .on : .off) { _ in action() }
    }
    private func row(_ buttons: [UIView]) -> UIStackView {
        let s = stack(.horizontal, spacing: 4)
        s.distribution = .fillEqually
        buttons.forEach { s.addArrangedSubview($0) }
        return s
    }
    private func label(_ label: UILabel, font: UIFont, color: UIColor) {
        label.font = font; label.textColor = color; label.numberOfLines = 2
        label.lineBreakMode = .byTruncatingTail
        label.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
    }

    private func build() {
        guard isViewLoaded else { return }
        root.removeFromSuperview()
        heightConstraint?.isActive = false
        view.backgroundColor = bg
        root = stack(.vertical, spacing: 5)
        root.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(root)
        NSLayoutConstraint.activate([
            root.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 6),
            root.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -6),
            root.topAnchor.constraint(equalTo: view.topAnchor, constant: 5),
            root.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: -5)
        ])
        let height = view.heightAnchor.constraint(equalToConstant: composing ? 342 : 258)
        height.priority = .defaultHigh
        height.isActive = true; heightConstraint = height
        let fontMenu = FontStyle.allCases.map { f in
            menuAction(f.apply("Aa") + "  " + f.rawValue, checked: f == style) { [weak self] in
                self?.style = f; self?.prefs.set(f.rawValue, forKey: "font"); self?.build()
            }
        }
        let settings: [UIMenuElement] = [
            UIMenu(title: "Theme", children: ["Midnight","OLED","Lavender","Paper"].map { t in
                menuAction(t, checked: t == theme) { [weak self] in self?.theme = t; self?.prefs.set(t, forKey: "theme"); self?.build() }
            }),
            menuAction("Haptic feedback", checked: haptics) { [weak self] in guard let self else { return }; haptics.toggle(); prefs.set(haptics, forKey: "haptics"); build() },
            menuAction("Live preview", checked: live) { [weak self] in guard let self else { return }; live.toggle(); prefs.set(live, forKey: "live"); build(); if live && composing { schedule() } },
            menuAction("Auto-detect source", checked: autoDetect) { [weak self] in guard let self else { return }; autoDetect.toggle(); prefs.set(autoDetect, forKey: "autoDetect"); build(); if composing { schedule() } },
            menuAction("Session clipboard history", checked: historyEnabled) { [weak self] in guard let self else { return }; historyEnabled.toggle(); if !historyEnabled { clipboardHistory.removeAll() }; build() },
            menuAction("Spelling check (draft)", checked: false) { [weak self] in self?.spellCheck() }
        ]
        let toolbar = row([
            key(composing ? "Close" : "Translate", highlighted: composing) { [weak self] in self?.toggleCompose() },
            menuKey("Aa · " + style.rawValue, items: fontMenu),
            menuKey("Clipboard", items: clipboardMenu()),
            menuKey("•••", items: settings)
        ])
        toolbar.heightAnchor.constraint(equalToConstant: 32).isActive = true
        root.addArrangedSubview(toolbar)
        if composing {
            let from = menuKey(autoDetect ? "Auto" : TypingLanguage.get(source).name, items: languageMenu(from: true))
            let to = menuKey(TypingLanguage.get(target).name, items: languageMenu(from: false))
            let languageBar = row([from, key("⇄") { [weak self] in self?.swapLanguages() }, to,
                key("Clear") { [weak self] in self?.clearDraft() }])
            languageBar.heightAnchor.constraint(equalToConstant: 27).isActive = true
            root.addArrangedSubview(languageBar)
            label(preview, font: .systemFont(ofSize: 13), color: ink)
            label(output, font: .systemFont(ofSize: 14, weight: .medium), color: dark ? accent : UIColor(red: 0, green: 0.4, blue: 0.26, alpha: 1))
            label(statusLabel, font: .systemFont(ofSize: 10), color: ink.withAlphaComponent(0.7))
            let textStack = stack(.vertical, spacing: 1)
            [preview, output, statusLabel].forEach { textStack.addArrangedSubview($0) }
            textStack.heightAnchor.constraint(equalToConstant: 67).isActive = true
            root.addArrangedSubview(textStack)
            let insert = key("Insert", highlighted: true) { [weak self] in self?.insertTranslation() }
            insertButton = insert
            let actions = row([key("Translate now") { [weak self] in self?.schedule(immediate: true) },
                key("Copy result") { [weak self] in self?.copyResult() }, insert])
            actions.heightAnchor.constraint(equalToConstant: 28).isActive = true
            root.addArrangedSubview(actions)
            updatePreview()
        } else { insertButton = nil }

        let keys = stack(.vertical, spacing: 4)
        keys.distribution = .fillEqually
        let rows: [[String]]
        if page == 0 {
            rows = [Array("qwertyuiop"),Array("asdfghjkl"),Array("zxcvbnm")].map { $0.map(String.init) }
        } else if page == 1 {
            rows = [Array("1234567890"),Array("@#$%&-+()"),Array(".,?!'/:;")].map { $0.map(String.init) }
        } else if page == 2 {
            rows = stride(from: 0, to: 30, by: 10).map { Array(Extras.symbols[$0..<($0+10)]) }
        } else if page == 3 {
            rows = [Array(Extras.symbols[30..<40]),Array(Extras.symbols[40...]),["[","]","{","}","<",">","_","~","|"]]
        } else {
            rows = [Array(Extras.faces[0..<4]),Array(Extras.faces[4..<7]),Array(Extras.faces[7...])]
        }
        for (index, letters) in rows.enumerated() {
            var buttons = letters.map { letter -> UIButton in
                let value = page == 0 && (shift || caps) ? letter.uppercased() : letter
                let display = composing ? value : style.apply(value)
                let b = key(display, large: page != 4) { [weak self] in self?.type(value) }
                return b
            }
            if index == 2 {
                if page == 0 { buttons.insert(key(caps ? "⇪" : "⇧", highlighted: shift || caps) { [weak self] in self?.toggleShift() }, at: 0) }
                let backspace = key("⌫", large: true) { [weak self] in self?.backspace() }
                let hold = UILongPressGestureRecognizer(target: self, action: #selector(repeatDelete(_:)))
                backspace.addGestureRecognizer(hold)
                buttons.append(backspace)
            }
            keys.addArrangedSubview(row(buttons))
        }
        let globe = key("🌐")
        globe.addTarget(self, action: #selector(handleInputModeList(from:with:)), for: .allTouchEvents)
        globe.accessibilityLabel = "Next keyboard"
        let mode = menuKey(page == 0 ? "123" : "ABC", items: [
            menuAction("Letters", checked: page == 0) { [weak self] in self?.setPage(0) },
            menuAction("Numbers", checked: page == 1) { [weak self] in self?.setPage(1) },
            menuAction("Math / Symbols", checked: page == 2) { [weak self] in self?.setPage(2) },
            menuAction("Accents / More", checked: page == 3) { [weak self] in self?.setPage(3) },
            menuAction("Kaomoji", checked: page == 4) { [weak self] in self?.setPage(4) }
        ])
        let bottom = stack(.horizontal, spacing: 4)
        let space = key("space") { [weak self] in self?.type(" ") }
        [globe,mode,space,key("↵") { [weak self] in self?.type("\n") }].forEach { bottom.addArrangedSubview($0) }
        globe.widthAnchor.constraint(equalTo: bottom.widthAnchor, multiplier: 0.14).isActive = true
        mode.widthAnchor.constraint(equalTo: bottom.widthAnchor, multiplier: 0.18).isActive = true
        bottom.arrangedSubviews.last?.widthAnchor.constraint(equalTo: bottom.widthAnchor, multiplier: 0.18).isActive = true
        keys.addArrangedSubview(bottom)
        root.addArrangedSubview(keys)
    }

    private var deleteTimer: Timer?
    @objc private func repeatDelete(_ gesture: UILongPressGestureRecognizer) {
        if gesture.state == .began {
            backspace()
            deleteTimer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { [weak self] _ in self?.backspace() }
        } else if gesture.state == .ended || gesture.state == .cancelled || gesture.state == .failed {
            deleteTimer?.invalidate(); deleteTimer = nil
        }
    }
    private func setPage(_ value: Int) { page = value; build() }
    private func toggleShift() {
        let now = Date()
        if now.timeIntervalSince(lastShift) < 0.35 { caps.toggle(); shift = caps }
        else { caps = false; shift.toggle() }
        lastShift = now; build()
    }
    private func type(_ value: String) {
        if composing {
            guard draft.count < 3000 else { return }
            draft += value; changed()
        } else { textDocumentProxy.insertText(style.apply(value)) }
        if page == 0 && shift && !caps && value.first?.isLetter == true { shift = false; build() }
    }
    private func backspace() {
        if composing { if !draft.isEmpty { draft.removeLast(); changed() } }
        else { textDocumentProxy.deleteBackward() }
    }
    private func toggleCompose() {
        if composing {
            clearDraft(); composing = false
        } else {
            composing = true
        }
        build()
    }
    private func clearDraft() {
        task?.cancel(); generation += 1
        draft = ""; translated = ""; status = ""; updatePreview()
    }
    private func changed() {
        translated = ""; status = live ? "Waiting…" : "Tap Translate now"
        updatePreview()
        if live { schedule() } else { task?.cancel(); generation += 1 }
    }
    private func updatePreview() {
        preview.text = draft.isEmpty ? "Type to translate · stays in keyboard until inserted" : draft
        output.text = translated.isEmpty ? "Translation preview" : translated
        statusLabel.text = status
        insertButton?.isEnabled = !translated.isEmpty
        insertButton?.alpha = translated.isEmpty ? 0.5 : 1
    }
    private func languageMenu(from: Bool) -> [UIMenuElement] {
        TypingLanguage.choices.map { lang in
            menuAction(lang.name, checked: lang.id == (from ? source : target)) { [weak self] in
                guard let self else { return }
                if from { source = lang.id; autoDetect = false; prefs.set(false, forKey: "autoDetect") }
                else { target = lang.id }
                prefs.set(source, forKey: "source"); prefs.set(target, forKey: "target")
                changed(); build()
            }
        }
    }
    private func swapLanguages() {
        let old = source; source = target; target = old
        prefs.set(source, forKey: "source"); prefs.set(target, forKey: "target")
        changed(); build()
    }
    private func clipboardMenu() -> [UIMenuElement] {
        var menus: [UIMenuElement] = [
            menuAction("Translate copied message (reverse direction)") { [weak self] in self?.readClipboard(reverse: true) },
            menuAction("Translate copied text (current direction)") { [weak self] in self?.readClipboard(reverse: false) },
            menuAction("Translate selected editable text") { [weak self] in
                guard let self else { return }
                guard let selected = textDocumentProxy.selectedText, !selected.isEmpty else { composing = true; clearDraft(); status = "Select editable text first."; build(); return }
                loadDraft(selected)
            }
        ]
        if historyEnabled {
            menus.append(UIMenu(title: "This session", children: clipboardHistory.map { item in
                menuAction(String(item.prefix(70))) { [weak self] in self?.loadDraft(item) }
            } + [menuAction("Clear history") { [weak self] in self?.clipboardHistory.removeAll(); self?.build() }]))
        }
        return menus
    }
    private func readClipboard(reverse: Bool) {
        guard hasFullAccess else {
            composing = true; clearDraft(); status = "Allow Full Access in Settings for clipboard."; build(); return
        }
        guard let text = UIPasteboard.general.string, !text.isEmpty else {
            composing = true; clearDraft(); status = "No copied text or paste access denied."; build(); return
        }
        if historyEnabled { clipboardHistory.removeAll { $0 == text }; clipboardHistory.insert(String(text.prefix(3000)), at: 0); clipboardHistory = Array(clipboardHistory.prefix(12)) }
        if reverse {
            let old = source; source = target; target = old
            prefs.set(source, forKey: "source"); prefs.set(target, forKey: "target")
        }
        loadDraft(text)
    }
    private func loadDraft(_ text: String) {
        composing = true; draft = String(text.prefix(3000)); translated = ""; status = ""; build(); schedule(immediate: true)
    }
    private func copyResult() {
        guard !translated.isEmpty else { return }
        guard hasFullAccess else { status = "Full Access required to copy."; updatePreview(); return }
        UIPasteboard.general.string = translated
        status = "Copied"; updatePreview()
    }
    private func insertTranslation() {
        guard !translated.isEmpty else { return }
        textDocumentProxy.insertText(style.apply(translated))
        clearDraft(); composing = false; build()
    }
    private func spellCheck() {
        guard composing, !draft.isEmpty else { composing = true; status = "Type a draft first."; build(); return }
        let checker = UITextChecker()
        let ns = draft as NSString
        let language = source == "en" ? "en_US" : source
        guard UITextChecker.availableLanguages.contains(language) else { status = "Spelling dictionary unavailable for this language."; updatePreview(); return }
        let range = checker.rangeOfMisspelledWord(in: draft, range: NSRange(location: 0, length: ns.length), startingAt: 0, wrap: false, language: language)
        if range.location == NSNotFound { status = "No spelling issue detected." }
        else {
            let word = ns.substring(with: range)
            let guess = checker.guesses(forWordRange: range, in: draft, language: language)?.first
            status = guess.map { "\(word) → \($0)" } ?? "Check spelling: \(word)"
        }
        updatePreview()
    }
    private func schedule(immediate: Bool = false) {
        task?.cancel(); generation += 1
        let request = generation
        let text = draft.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { status = ""; translated = ""; updatePreview(); return }
        let from = autoDetect ? TypingLanguage.detect(text, fallback: source) : source
        let to = target
        if from == to { translated = text; status = "Same language"; updatePreview(); return }
        status = "Translating…"; translated = ""; updatePreview()
        task = Task { @MainActor [weak self] in
            do {
                if !immediate { try await Task.sleep(for: .milliseconds(600)) }
                try Task.checkCancellation()
                let session = TranslationSession(installedSource: TypingLanguage.get(from).locale, target: TypingLanguage.get(to).locale)
                let response = try await session.translate(text)
                try Task.checkCancellation()
                guard let self, self.generation == request else { return }
                self.translated = response.targetText; self.status = "On-device translation"; self.updatePreview()
            } catch is CancellationError {
            } catch {
                guard let self, self.generation == request else { return }
                self.status = "Translation unavailable. Prepare this pair in the MultiType app. " + error.localizedDescription
                self.updatePreview()
            }
        }
    }
}
