# Memento — Flutter Field Journal & Firebase AI Logic Research Workspace

**Built for #BuildHybridAI 2026**

Memento is an offline-first multimedia field journal and investigative research workspace for documentary makers, content creators, and field reporters—built with **Flutter** and **Firebase AI Logic** (`firebase_ai`).

## Features

1. **Project Dashboard** — Manage investigations; pre-loaded with *"The Abandoned Hospitals of the Soviet Era"* sample case.
2. **Field Capture** — Record observations, photos (camera/gallery), audio/voice notes, location tags, and epistemic status (**Recorded Evidence**, **Verified Fact**, **AI / Unverified Lead**) with one-tap **Organise with AI**.
3. **Chronological Timeline** — Search and filter by media type, inspect AI interpretations separately from raw captured evidence, and cycle verification status.
4. **Connected Memories** — Link related evidence (`supports`, `contradicts`, `same_location`, `same_event`, `same_person`, `same_topic`) with human-in-the-loop approval for AI-suggested links.
5. **AI Research Assistant** — Multi-turn chat grounded in all project entries and connections, citing exact entry IDs.
6. **Story Builder** — Generate editable Documentary Outlines, Investigative Research Dossiers, or Field Reports with Markdown export.
7. **Firebase AI Logic Lab** — Live structured-JSON analysis tester and AI telemetry log.

## Firebase Services Integrated

- **Firebase AI Logic** (`firebase_ai`) — Structured JSON output, multimodal image analysis, multi-turn chat, and story synthesis
- **Cloud Firestore** — Owner-scoped collections with offline persistence and security rules ([firestore.rules](firestore.rules))
- **Firebase Storage** — User-scoped media uploads ([storage.rules](storage.rules))
- **Firebase Authentication** — Anonymous sign-in for instant demo access
- **Firebase App Check** — Debug provider in development, Play Integrity / App Attest in production
- **Firebase Remote Config** — Dynamic Gemini model selection ([remote_config.json](remote_config.json))

## How to Run

1. **Install dependencies:**
   ```bash
   flutter pub get
   ```
2. **(Optional, for native iOS/Android Firebase app IDs):**
   ```bash
   dart pub global activate flutterfire_cli
   flutterfire configure --project=memento-hybrid-ai-2026
   ```
3. **Run on iOS Simulator, Android Emulator, macOS, or Chrome:**
   ```bash
   flutter run -d chrome
   # or
   flutter run
   ```

## License

Licensed under the [Apache License 2.0](LICENSE).
