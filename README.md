# Memento — Field Journal & Gamified Hybrid AI Investigation Canvas

**Built for #BuildHybridAI 2026**

## Download & Live Demo

| Platform | Link | Notes |
| :--- | :--- | :--- |
| **Live Web App** | **[memento-hybrid-ai-2026.web.app](https://memento-hybrid-ai-2026.web.app)** | Try immediately in your browser |
| **Demo Video (1080p)** | **[Watch / Download Demo (`2:31`)](https://github.com/IshwarPatro/Memento/blob/main/Memento_BuildHybridAI_2026_Demo.mp4)** | Full walkthrough with Google Gemini TTS narration |
| **Android App (APK)** | **[Download Android APK (`arm64-v8a`)](https://github.com/IshwarPatro/Memento/releases/latest/download/app-arm64-v8a-release.apk)** · [All Releases](https://github.com/IshwarPatro/Memento/releases/latest) | Modern Android phones (includes LiteRT-LM on-device AI) |
| **iOS App (IPA)** | **[Download iOS IPA (Unsigned)](https://github.com/IshwarPatro/Memento/releases/latest/download/Memento-iOS-unsigned.ipa)** · [All Releases](https://github.com/IshwarPatro/Memento/releases/latest) | Unsigned `.ipa` (iOS 16+) — sideload via AltStore / Sideloadly / Xcode |

---

Memento is an offline-first, retro-pixel field journal and investigative research workspace for documentary makers, reporters, and creators—built with **Flutter**, **LiteRT-LM On-Device Gemma (`flutter_gemma`)**, and **Firebase AI Logic (`firebase_ai`)**.

## Core Experience

1. **Retro Manila Case Folders**: Create separate investigation folders on a 2-column retro computer desktop grid. Choose per folder whether to keep it **LOCAL** (device-only) or toggle **CLOUD** sync to your signed-in Google account.
2. **Blank Sticky-Note Investigation Canvas**: Inside each folder, drop **Sticky Notes**, **Photo Polaroids** (camera/gallery), and **Audio Tapes** (live microphone recording) anywhere on a zoomable, pannable retro pixel dot-grid canvas. Drag cards freely or tap **Snap Order** to arrange them sequentially (`#1`, `#2`, `#3`).
3. **Gamified Connector Pins**: Every card has a color-coded push-pin (`Navy` = Verified, `Leather` = Unverified/AI, `Black` = Recorded). Tap **PIN** to string connector threads (`SUPPORTS`, `CONTRADICTS`, `SAME LOCATION`, `SAME EVENT`) between cards. AI-suggested threads render dashed until you tap to **LOCK PIN** or **CUT THREAD**.
4. **Inline AI on Every Card (No Separate Chatbot Tab)**:
   - **IMPROVE** — Rewrites sticky-note text for clarity without inventing facts (**On-Device Gemma** → **Firebase AI Logic** fallback)
   - **TAG/AI** — Categorizes & summarizes photos, audio recordings, and notes (**On-Device Gemma** → **Firebase AI Logic** fallback)
   - **SPEAK** — Instant offline Text-to-Speech read-aloud (`flutter_tts`)
   - **BOARD AI** — Slide-up command sheet to **Auto-Connect Pins**, **Ask Board** (with card citations), **Generate Field Sketch** (Firebase AI Logic image generation), and **Copy Story Dossier (`.md`)**
5. **Hybrid AI Lab & Field Guide**: Open the retro bottom drawer (`MENU`) for **Google Account Sign-In**, one-tap **On-Device Gemma Download** + telemetry in **AI Lab**, and the built-in **Field Guide**.

## Firebase & Edge AI Architecture

- **On-Device Edge AI (`flutter_gemma` / LiteRT-LM)**: Runs Gemma locally for private, offline text improvement, photo categorization, and audio categorization (`LOCAL:NANO` / `EDGE:READY`).
- **Cloud AI (`firebase_ai` — Firebase AI Logic)**: Automatic cloud fallback when no local model is loaded, plus multi-card board Q&A, Auto-Connect Pins, Story Dossier synthesis, and archival Field Sketch generation (`CLOUD:GEMINI`).
- **Firebase Authentication**: Google Sign-In for per-user cloud backup.
- **Cloud Firestore & Firebase Storage**: Owner-scoped security rules ([firestore.rules](firestore.rules), [storage.rules](storage.rules)) with per-folder `syncToCloud` control.
- **Firebase App Check & Remote Config**: Protects AI & backend calls and dynamically configures `cloud_model_name` and `edge_model_url` ([remote_config.json](remote_config.json)).

## How to Run

```bash
flutter pub get
flutter run          # Android / iOS / macOS
flutter run -d chrome # Web
```

## License

Licensed under the [Apache License 2.0](LICENSE).
