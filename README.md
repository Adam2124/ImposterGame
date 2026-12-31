# Imposter — iOS Party Game (SwiftUI)

A pass-and-play iOS party game built with SwiftUI targeting **iOS 16.0+**.

## Features

- **Pre-populated Default Roster**: Starts with `Ahmad`, `Adam`, `Muneeb`, `Abaid`, `Muhammad`, and `Amir`. Add, rename, remove, or reset to defaults in one tap (persisted via `UserDefaults`).
- **Pass-and-Play Reveal**: 3D tap-to-reveal and tap-to-hide role card with privacy transitions, haptic feedback, and procedural sound effects.
- **Discussion & Voting**: Randomized starting speaker, circular countdown timer (pause, resume, `+30s`, reset), rotating clue prompts, and both **Group Vote** and **Secret Ballot** modes.
- **Word Library**: 8 built-in categories (`Foods`, `Places`, `Objects`, `Movies`, `Animals`, `Everyday Items`, `Sports & Games`, `Jobs & Roles`) with 180+ words and subtle optional imposter hints, plus full **Custom Category** creation, editing, and deletion.
- **Zero External Dependencies**: Uses native SwiftUI, `AVFoundation` (in-memory synthesized PCM audio that respects the silent switch), and `UIKit` haptics.

---

## Building & Exporting an `.ipa` in Xcode (macOS)

### 1. Open & Configure Signing
1. Open `ImposterGame.xcodeproj` in **Xcode 15+**.
2. Select the **ImposterGame** project in the left navigator → select the **ImposterGame** target → **Signing & Capabilities**.
3. Check **Automatically manage signing**, choose your **Team** (free Apple ID or Apple Developer account), and set a unique **Bundle Identifier** (e.g., `com.<yourname>.impostergame`).
4. Optional: Drop a `1024x1024` PNG app icon into `ImposterGame/Assets.xcassets/AppIcon.appiconset`.

### 2. Run Directly on iPhone
1. Connect your iPhone via USB (enable **Settings → Privacy & Security → Developer Mode** on iOS).
2. Select your iPhone as the run destination in Xcode's toolbar and press **⌘R**.

### 3. Archive & Export a Signed `.ipa` (Apple Developer Program)
1. Set the run destination in Xcode's toolbar to **Any iOS Device (arm64)**.
2. Click **Product → Archive**.
3. When the **Organizer** window opens, select the archive and click **Distribute App**.
4. Choose **Debugging** or **Release Testing** (Ad Hoc) → **Export** to produce a signed `ImposterGame.ipa`.

### 4. Build an Unsigned `.ipa` for Sideloading (AltStore / SideStore / Sideloadly)
Run from Terminal in the `ImposterGame` folder on macOS:

```bash
xcodebuild \
  -project ImposterGame.xcodeproj \
  -scheme ImposterGame \
  -configuration Release \
  -sdk iphoneos \
  -derivedDataPath build \
  CODE_SIGN_IDENTITY="" \
  CODE_SIGNING_REQUIRED=NO \
  CODE_SIGNING_ALLOWED=NO \
  build

mkdir -p Payload
cp -r build/Build/Products/Release-iphoneos/ImposterGame.app Payload/
zip -r ImposterGame-unsigned.ipa Payload
```

Install `ImposterGame-unsigned.ipa` onto your iPhone with **AltStore**, **SideStore**, or **Sideloadly**.

### 5. Build Without a Mac (GitHub Actions)
Push this `ImposterGame` folder to a GitHub repository. The included `.github/workflows/build-ipa.yml` workflow compiles on `macos-15` and uploads `ImposterGame-unsigned.ipa` as a downloadable build artifact.
