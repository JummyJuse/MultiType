# MultiType
A native iOS 26+ keyboard extension with on-device translation, Unicode fonts and symbols.

## Install
1. Open the repository's Actions tab and choose a successful **Build MultiType IPA** run. Download and unzip the MultiType-IPA artifact.
2. Sideload MultiType.ipa as a **standalone** app using a signer that preserves and signs the bundled keyboard .appex. An unsigned IPA is not directly installable.
3. Open MultiType and prepare the desired languages. English/Spanish are the defaults.
4. Settings > General > Keyboard > Keyboards > Add New Keyboard > MultiType. Allow Full Access only if you want clipboard integration. Switch with the globe.
5. One extra App ID is typically needed for the embedded extension. LiveContainer guest apps cannot register system keyboard extensions.

## Keyboard controls
- **Translate** opens a private draft composer. Text stays in the keyboard until you choose Insert. Change languages, swap direction, or enable auto-detection in the menu. Disable Live preview to translate only on demand.
- **Clipboard** explicitly reads copied text (including incoming messages) and can translate it in either direction. No automatic reading or chat scraping. Reverse direction swaps the selected language pair. Full Access may be required.
- **Aa** chooses one of 15 Unicode styles. These affect inserted text and directly typed characters; they are not installed fonts and not all characters have styled equivalents.
- **123** menu switches letters, numbers, symbols, math, accents and kaomoji. Shift double-tap toggles caps lock.
- **•••** includes themes, haptics, live preview, language detection, spelling check, and opt-in clipboard history held in memory for the current keyboard session only. The spelling check suggests a correction; full grammatical rewriting is not implemented.
- The translation companion prepares Apple language models and tests translation in the app.

## Known limits
Apple TranslationSession is used directly with preinstalled languages (iOS 26). Whether the system permits it from a custom keyboard extension on a sideloaded phone must be tested on hardware. If the extension gets an error, the companion app still offers translation. No external server or API token is used. Secure inputs and apps that block third-party keyboards use the system keyboard instead. This version doesn't access other apps' message content directly. Font characters may render differently across devices.

## Build
Install Xcode 26+ and XcodeGen; run `xcodegen generate`, open MultiType.xcodeproj, set signing for both targets, and build. GitHub Actions builds and verifies the unsigned app and extension in a single IPA.

## Typing update
- Standard layout has staggered letter rows, wider shift/delete keys, a direct ABC/123 switch and a suggestion strip. Autocorrect runs in the active app's editable field when you press space; it uses the local UITextChecker dictionary rather than Apple's private keyboard prediction engine. Tap a suggestion to accept it, or backspace immediately after a correction to undo it. Autocorrect is disabled for styled text in standard mode and fields that request no autocorrection. In custom mode it uses the original QWERTY slot positions: for example, pressing the positions C R O M I U M with all labels set to e inserts eeeeeee, then space replaces it with the intended spelling or a dictionary correction. If the same physical key is pressed repeatedly there is no way to infer an unrelated word. Disable autocorrect to keep literal repeated letters.
- Custom layout: open the companion app, edit each of the 26 letter keys, tap Copy layout, and choose ••• > Layout > Import copied layout in MultiType. Full Access is needed for clipboard import. The layout is saved in keyboard preferences; no additional App ID or App Group entitlement is required. Switch between standard and custom mode from the same menu.
