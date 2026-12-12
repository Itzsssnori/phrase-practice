# Phrase Practice

A calm, content-first language-learning mobile and web application built with **Flutter**, **Firebase**, **Google Gemini (Firebase AI Logic)**, and on-device **Text-to-Speech**.

Phrase Practice is crafted for **travelers and everyday learners** who want practical, culturally natural phrases without loud gamification. Choose the language you speak and the language you're learning, browse **200 curated phrases across 20 grouped categories**, practice active recall with **Recall Mode** and **Text-to-Speech**, save favorites, take multiple-choice quizzes, track real learning progress, and translate any custom phrase with **Gemini AI**.

> **Presentation & System Flow Guide:** For full architecture diagrams, end-to-end user flows, feature-by-feature technical breakdowns, and a timed live demo script, see **[`docs/presentation-and-functions.md`](docs/presentation-and-functions.md)**.

---

## Key Features

### Core Requirements — All Implemented & Verified
- **Phrase Categories & Curated Library:** **20 active categories** organized into 3 practical groups (*Everyday Conversations*, *Travel & Navigation*, *Safety & Essential Needs*) containing **200 phrases** with embedded multi-language translations, phonetic pronunciations, example sentences, and cultural notes.
- **Multi-Language Support:** **English (`en`)**, **Spanish (`es`, neutral Latin American)**, **Filipino (`fil`, conversational with *po*)**, and **French (`fr`, polite *vous*)** are active and switchable in any direction (`I speak` ↔ `I'm learning`), with multi-script typography and search infrastructure ready for Russian (`ru`), Japanese (`ja`), Korean (`ko`), and Simplified Chinese (`zh`).
- **Save Favorite Phrases:** Per-user Cloud Firestore sync (`users/{uid}/favorites`), optimistic star toggling, Undo snackbar, and calm sign-in prompts for guests.
- **Practice Quiz Mode with Scoring:** Configurable category filter, translation direction, and question count (5 / 10 / 15); 4-option multiple-choice questions, instant answer feedback, score & accuracy summary, **Review Mistakes** screen, and Firestore attempt history.
- **Progress Dashboard:** Real learned-phrase counts and progress bars per target language, per-category mastery breakdown, and quiz performance summary across the 20 most recent attempts.
- **AI Phrase Translator (Gemini via Firebase AI Logic):** Type any phrase to get a structured JSON translation powered by `gemini-3.5-flash-lite` — complete with phonetic pronunciation hint, natural example sentence (with source translation), regional/usage note, `"AI translation"` badge, cooldown/rate-limit protection, and personal history reuse (`All` / `Saved`).

### Stretch Goal & Polish
- **Text-to-Speech (`flutter_tts`):** Free on-device and browser speech synthesis on Phrase Study, Phrase Cards, Quiz Review, and AI Translator results — featuring per-language voice selection, **Normal / Slow** speech speed, voice availability status in Settings, and listening practice in Recall Mode.
- **Soft Lavender & Royal Iris Design System:** Modern editorial aesthetic in both **Light Mode** (`#F6F5FC` lavender paper + `#6D4AFF` royal iris) and **Dark Mode** (`#0C0E14` obsidian slate + `#9378FF` luminous iris), atmospheric hero cards, adjustable `Aa` study text size, and zero-overflow responsiveness across 320px–1280px viewports and 1.0x–2.0x system text scales.
- **Guest Mode & Privacy:** Browse, search, study, listen to audio, and take practice quizzes without an account. Sign-in (Firebase Email/Password with email verification, password reset, and account deletion) is required only for cloud sync and the AI translator.

---

## System Architecture

```mermaid
flowchart TB
    subgraph Client["Flutter App (Android & Web)"]
        UI["Screens & Material 3 UI\n(5-Tab Shell + Study/Quiz/Translator/Auth)"]
        State["State Controllers (InheritedNotifier Scopes)\nSettings · Auth · UserPhrases · Quiz · Progress · Translator · Speech"]
        TTS["flutter_tts\n(On-Device / Browser Speech)"]
        Prefs["SharedPreferences\n(Language Pair · Theme · Recall · Speed · Aa)"]
    end

    subgraph Firebase["Firebase Backend (Project: phrase-practice)"]
        Auth["Firebase Authentication\n(Email/Password + Verification)"]
        FS["Cloud Firestore\nPublic: languages, categories, phrases\nPrivate: users/{uid}/*"]
        AI["Firebase AI Logic\n(Gemini Developer API · gemini-3.5-flash-lite)"]
        AC["Firebase App Check\n(Opt-in via ENABLE_APP_CHECK=true)"]
    end

    UI --> State
    State --> Prefs
    State --> TTS
    State --> Auth
    State --> FS
    State --> AI
    AC -.-> AI
```

---

## Tech Stack

| Layer | Technology |
|---|---|
| **Framework** | Flutter (Dart `^3.14.0`), Material 3 |
| **Design System** | Custom Soft Lavender & Royal Iris (Light) / Obsidian Slate & Luminous Iris (Dark) tokens, Inter + script-aware Noto Sans fallbacks (`LocalizedPhraseText`) |
| **Navigation** | Declarative routing with `go_router` (`^18.1.4`) and a 5-tab `StatefulShellRoute` |
| **State Management** | `ChangeNotifier` controllers exposed via `InheritedNotifier` scopes |
| **Database & Auth** | Firebase Authentication (`firebase_auth`) & Cloud Firestore (`cloud_firestore`) |
| **AI Engine** | Google Gemini (`gemini-3.5-flash-lite`) via **Firebase AI Logic** (`firebase_ai`) with strict `Schema.object` JSON output — **no API keys in client code** |
| **Text-to-Speech** | `flutter_tts` (`^4.2.5`) — on-device & browser speech engine |
| **Local Storage** | `shared_preferences` (`^2.5.6`) |
| **Visual Builder Sync** | Companion **FlutterFlow Studio** project (`phrase-practice-3qbhb4`) synced via `flutterflow_cli` (`fft`) |

---

## Getting Started

### Prerequisites
- Flutter SDK (`3.50+` / Dart `^3.14.0`)
- Chrome (for local web runs) and/or Android SDK (for APK builds & device runs)
- Node.js (only needed for database seeding/verification scripts in `tools/seed/`)

### Run Locally
```bash
# 1. Clone the repository
git clone https://github.com/Itzsssnori/phrase-practice.git
cd phrase-practice

# 2. Install Flutter dependencies
flutter pub get

# 3. Run in Chrome
flutter run -d chrome

# 4. Build an Android release APK
flutter build apk --release
```

> **Firebase App Check note:** App Check activation is **opt-in** (`--dart-define=ENABLE_APP_CHECK=true`) so local `flutter run` sessions and sideloaded demo APKs work out of the box when App Check enforcement is disabled in Firebase Console. For Play Store / production web builds, pass `--dart-define=ENABLE_APP_CHECK=true` (and `--dart-define=APP_CHECK_WEB_SITE_KEY=<key>` on web).

### Static Analysis & Automated Tests
```bash
flutter analyze
flutter test
```

- **`flutter analyze`:** 0 issues
- **`flutter test`:** **190 tests passing** (unit tests, widget tests, multi-script typography tests, and a full responsive overflow matrix across 320px–1280px widths and 1.0x–2.0x text scales)

---

## Project Structure

```text
lib/
├── content/
│   └── privacy_copy.dart         # Plain-language Privacy & Data screen content
├── firebase_options.dart         # FlutterFire platform configuration
├── main.dart                     # App entrypoint, Firebase init & InheritedNotifier scopes
├── models/                       # Domain models (Language, Category, Phrase, Quiz, TranslationEntry, UserProfile)
├── router/                       # GoRouter routes & 5-tab AppScaffoldShell
├── screens/                      # 20+ screens (Splash, Onboarding, Home, Categories, CategoryPhrases, PhraseStudy,
│                                 #   Search, Favorites, QuizSetup, Quiz, QuizResult, ReviewMistakes, Progress,
│                                 #   Profile, Privacy, Translator, TranslatorHistory, Login, Register, ForgotPassword)
├── services/                     # Repositories & controllers (BrowseData, Auth, UserPhrase, Quiz, Progress,
│                                 #   Translator, SpeechService, TtsVoiceSelector, AppCheckService, SearchNormalizer)
├── theme/                        # AppColors, AppTypography, AppSpacing, AppTheme
└── widgets/                      # Reusable UI components (AppBrandLogo, AuthCardShell, AuthPortalView,
                                  #   StretchLanguageBox, CategoryCard, PhraseCard, AppAudioButton, Scopes)
docs/
├── content-guidelines.md         # Per-language style, script, pronunciation & review workflow
├── data-model.md                 # Firestore collections, document shapes & indexes
├── presentation-and-functions.md # Complete system features, Mermaid flow diagrams & live demo script
└── qa-and-workflow-guide.md      # Colleague QA checklist, bug report template & fix workflow
tools/seed/                       # Idempotent Node.js seeder, validator & CSV review exporter/importer
firestore.rules                   # Production Firestore security rules (owner-only user data, read-only content)
firestore.indexes.json            # Composite Firestore indexes
```

---

## Firestore Data Model & Security

All translations are embedded inside each `phrases/{slug}` document so switching languages requires **zero extra reads**.

| Collection | Access | Purpose |
|---|---|---|
| `languages/{code}` | Public read, no client writes | Active & planned languages (`en`, `es`, `fil`, `fr`, `ru`, `ja`, `ko`, `zh`) |
| `categories/{slug}` | Public read, no client writes | 20 grouped categories with localized `names` map, `group`, `priority`, `sortOrder` |
| `phrases/{slug}` | Public read, no client writes | 200 phrases with embedded `translations` map (`text`, `pronunciation`, `meaningNote`, `exampleSentence`, `verified`) |
| `users/{uid}` | Owner only (`request.auth.uid == uid`) | User profile & language preferences (validated field allowlist) |
| `users/{uid}/favorites/{phraseId}` | Owner only | Saved favorite phrases |
| `users/{uid}/learnedPhrases/{phraseId}` | Owner only | Mastered phrases tracked per target language |
| `users/{uid}/recentPhrases/{phraseId}` | Owner only | Recently studied phrases (shown in Continue Studying) |
| `users/{uid}/quizAttempts/{attemptId}` | Owner only | Quiz scores, accuracy & missed phrase IDs |
| `users/{uid}/translationHistory/{id}` | Owner only | Personal AI translator history & starred translations |

---

## Screens & Navigation

The app uses a **5-tab Bottom Navigation Shell** (`Home`, `Categories`, `Quiz`, `Progress`, `Profile`) plus focused study, search, favorites, translator, and auth routes:

| Tab / Area | Screens |
|---|---|
| **Launch & Auth** | `SplashScreen`, `OnboardingScreen`, `LoginScreen`, `RegisterScreen`, `ForgotPasswordScreen` |
| **Home & Discovery** | `HomeScreen`, `CategoriesScreen`, `CategoryPhrasesScreen`, `PhraseStudyScreen`, `SearchScreen`, `FavoritesScreen` |
| **Practice & Progress** | `QuizSetupScreen`, `QuizScreen`, `QuizResultScreen`, `ReviewMistakesScreen`, `ProgressScreen` |
| **AI Translator** | `TranslatorScreen`, `TranslatorHistoryScreen` |
| **Settings & Legal** | `ProfileScreen`, `PrivacyScreen` |

---

## Database Seeding & Verification (Maintainers)

```bash
# Verify dataset integrity locally (no credentials needed)
node tools/seed/verify.js
node tools/seed/check-script.js fr

# Seed Firestore using Application Default Credentials or a service account key
cd tools/seed && npm install
node seed.js
```

---

## Team — Three Musketeers

- **Norielle John Buhawe** — Data & AI Lead (Firebase, Firestore, AI Translator, Architecture & FlutterFlow CLI sync)
- **Charmelle Lagare** — Design Lead (Light/Dark UI Redesign, Browse, Search, Language Picker, Favorites & Text-to-Speech)
- **Enzo Machutes** — Auth, Quiz & QA Lead (Authentication, Practice Quiz, Progress, Settings & Team QA)
