# Phrase Practice — System Features, Architecture & User Flow Presentation

This document serves as the complete **technical overview, system flow presentation, and live demo guide** for **Phrase Practice** (Flutter + Firebase + Gemini AI Logic + Text-to-Speech).

---

## 1. Executive Summary & Requirement Matrix

Phrase Practice is a calm, content-first language-learning app for travelers and everyday learners. It delivers every core project requirement plus the text-to-speech stretch goal with **0 static analysis issues** and **190 passing automated tests**.

| Project Requirement | Implementation Status | Where to See It |
|---|---|---|
| **Phrase categories** (greetings, food, directions, travel, safety) | **Complete** — 20 categories across 3 groups (*Everyday*, *Travel*, *Safety*), 200 curated phrases | `HomeScreen`, `CategoriesScreen`, `CategoryPhrasesScreen` |
| **Multi-language support** (bidirectional switching) | **Complete** — Active: English (`en`), Spanish (`es`), Filipino (`fil`), French (`fr`); 4 additional scripts ready (`ru`, `ja`, `ko`, `zh`) | `OnboardingScreen`, `StretchLanguageBox`, `LanguagePickerBottomSheet` |
| **Save favorite phrases** | **Complete** — Per-user Firestore sync, optimistic star toggle, Undo snackbar, guest sign-in prompt | `FavoritesScreen`, `PhraseCard`, `PhraseStudyScreen` |
| **Quiz mode with score** | **Complete** — Category, direction & question count setup, 4-option multiple choice, immediate feedback, score & accuracy summary, Review Mistakes, Firestore history | `QuizSetupScreen`, `QuizScreen`, `QuizResultScreen`, `ReviewMistakesScreen` |
| **Progress screen** | **Complete** — Learned counts & progress bars per target language, category breakdown, 20-attempt quiz stats | `ProgressScreen` |
| **AI Translator** (translation + example + pronunciation) | **Complete** — Gemini `gemini-3.5-flash-lite` via Firebase AI Logic (no client API key), strict JSON schema, usage note, history-first reuse, cooldown & verified-email gate | `TranslatorScreen`, `TranslatorHistoryScreen` |
| **Stretch Goal: Text-to-Speech** | **Complete** — `flutter_tts` on-device/browser speech, Normal/Slow speed, per-language voice selector, voice availability check, Recall Mode audio | `AppAudioButton`, `PhraseStudyScreen`, `ProfileScreen` |
| **Light & Dark Theme + Responsive UI** | **Complete** — Soft Lavender & Royal Iris (Light) / Obsidian Slate & Luminous Iris (Dark), `Aa` text zoom, verified at 320px–1280px & 1.0x–2.0x text scales | `AppTheme`, `AppColors`, `screen_overflow_matrix_test.dart` |

---

## 2. System Architecture Overview

```mermaid
flowchart TB
    subgraph UI["Presentation Layer (Flutter Material 3)"]
        Shell["5-Tab AppScaffoldShell\nHome · Categories · Quiz · Progress · Profile"]
        Study["Study & Discovery\nCategoryPhrases · PhraseStudy · Search · Favorites"]
        QuizUI["Quiz Flow\nQuizSetup · Quiz · QuizResult · ReviewMistakes"]
        AIUI["AI Translator\nTranslator · TranslatorHistory"]
        AuthUI["Auth & Onboarding\nSplash · Onboarding · Login · Register · ForgotPassword · Privacy"]
    end

    subgraph Logic["State & Domain Layer (InheritedNotifier Scopes)"]
        Settings["LanguageSettingsController\n(Pair · Theme · Aa · Recall · Speed)"]
        AuthCtrl["AuthController\n(Session · Verification · Delete)"]
        PhraseCtrl["UserPhraseController\n(Favorites · Learned · Recent)"]
        QuizCtrl["QuizController\n(Generator · Scoring · Attempts)"]
        ProgCtrl["ProgressController\n(Mastery & Quiz Aggregates)"]
        TransCtrl["TranslatorController\n(Validation · Cooldown · History-First)"]
        Speech["SpeechService + TtsVoiceSelector\n(Locale Mapping · Voice Ranking)"]
    end

    subgraph Data["Data & Cloud Services"]
        Local["SharedPreferences\n(Local Persistence)"]
        TTS["flutter_tts\n(OS / Browser Speech Engine)"]
        Auth["Firebase Authentication"]
        Firestore["Cloud Firestore\n(Public Content + Private User Subcollections)"]
        Gemini["Firebase AI Logic\n(Gemini 3.5 Flash-Lite · Structured JSON)"]
    end

    UI --> Logic
    Settings --> Local
    Speech --> TTS
    AuthCtrl --> Auth
    PhraseCtrl --> Firestore
    QuizCtrl --> Firestore
    ProgCtrl --> Firestore
    TransCtrl --> Firestore
    TransCtrl --> Gemini
```

---

## 3. End-to-End System Flows

### 3.1 App Launch, Onboarding & Guest vs. Account Flow

```mermaid
flowchart TD
    Start([App Launch]) --> Splash[SplashScreen\nInitialize Firebase & Controllers]
    Splash --> CheckOnboard{Has Onboarded?}
    CheckOnboard -- No --> Onboard[OnboardingScreen\nPick Native & Target Languages]
    Onboard --> Home[HomeScreen\n5-Tab Navigation Shell]
    CheckOnboard -- Yes --> Home

    Home --> Mode{User State}
    Mode -- Guest Mode --> GuestAllow["Allowed:\n• Browse 20 categories & 200 phrases\n• Study, Recall Mode & TTS audio\n• Search & Practice Quizzes"]
    Mode -- Guest Mode --> GuestGate["Prompt to Sign In:\n• Save Favorites & Mark Learned\n• Progress Dashboard\n• AI Translator"]
    GuestGate --> AuthPortal["AuthPortalView\nLogin / Register / Forgot Password"]
    AuthPortal --> SignedIn[Signed-In User\nFull Firestore Sync]
    SignedIn --> Verified{Email Verified?}
    Verified -- Yes --> FullAccess[All Features + AI Translator Unlocked]
    Verified -- No --> VerifyBanner[Profile Verification Banner\nResend & Refresh Status]
```

---

### 3.2 Phrase Discovery, Study, Recall Mode & TTS Flow

```mermaid
flowchart LR
    Home[HomeScreen\nHero Card · Search · Daily Phrase] --> Cat[CategoriesScreen\n20 Grouped Categories]
    Home --> Search[SearchScreen\nAccent & Multi-Script Search]
    Cat --> List[CategoryPhrasesScreen\n10 Phrases per Category]
    List --> Study[PhraseStudyScreen]
    Search --> Study
    Search -- "No match?" --> Prefill["'Can't find it? Translate it'\nPrefills TranslatorScreen"]

    subgraph StudyControls["PhraseStudyScreen Features"]
        Study --> Recall[Recall Mode Toggle\nHides translation until tapped]
        Study --> Zoom[Aa Text-Size Control\nNormal / Large]
        Study --> Audio[TTS Read Aloud\nNormal / Slow · Phrase & Example]
        Study --> Actions[Star Favorite & Mark Learned\nSyncs to Firestore]
    end
```

---

### 3.3 Practice Quiz & Review Mistakes Flow

```mermaid
flowchart LR
    Setup[QuizSetupScreen\nCategory · Direction · 5/10/15 Qs] --> Gen[Generate Quiz\nRandom target + 3 distractors]
    Gen --> Question[QuizScreen\n4-Option Multiple Choice]
    Question --> Feedback[Immediate Correct / Incorrect Feedback\n+ Pronunciation & Next Button]
    Feedback -- More questions --> Question
    Feedback -- Last question --> Save{Signed In?}
    Save -- Yes --> SaveFS[Save Attempt to\nusers/uid/quizAttempts]
    Save -- No --> Result
    SaveFS --> Result[QuizResultScreen\nScore · Accuracy % · Summary]
    Result -- Missed > 0 --> Review[ReviewMistakesScreen\nMissed Phrases + TTS Audio]
    Result --> Retake[Try Another Quiz]
```

---

### 3.4 AI Translator Request & History-First Flow

```mermaid
sequenceDiagram
    actor User
    participant Screen as TranslatorScreen
    participant Ctrl as TranslatorController
    participant History as Firestore (translationHistory)
    participant Gemini as Firebase AI Logic (gemini-3.5-flash-lite)

    User->>Screen: Enters phrase & taps Translate
    Screen->>Ctrl: translate(input, sourceLang, targetLang)
    Ctrl->>Ctrl: Gate check (signed in + emailVerified + valid length + 3s cooldown)
    Ctrl->>Ctrl: Check loaded history for identical normalized phrase & pair
    alt Found in personal history
        Ctrl-->>Screen: Return cached TranslationResult (0 AI calls)
    else New phrase
        Ctrl->>Gemini: generateContent (delimited prompt + strict JSON schema)
        Gemini-->>Ctrl: Structured JSON (status, translation, pronunciation, example, note)
        Ctrl->>History: Save entry to users/{uid}/translationHistory
        Ctrl-->>Screen: Render AI Result Card + TTS + Star button
    end
```

---

## 4. Feature-by-Feature System Breakdown

### 4.1 Design System & Visual Identity
- **Dual Palette (`lib/theme/app_colors.dart`):**
  - **Light Mode:** Soft Lavender background (`#F6F5FC`), pure white cards (`#FFFFFF`), Royal Iris primary (`#6D4AFF`), warm Amber (`#F59E0B`) reserved for favorites.
  - **Dark Mode:** Obsidian Slate background (`#0C0E14`), dark surface cards (`#141722`), Luminous Iris primary (`#9378FF`), crisp off-white text (`#F3F4F8`).
- **Atmospheric Hero Cards:** Signature Iris-Lavender linear gradient hero cards (`borderRadius: 24`) on Home, Categories, Quiz Setup, Progress, Profile, and Auth screens.
- **Typography (`LocalizedPhraseText`):** Inter UI typography paired with script-aware Noto Sans fallbacks (Cyrillic, Japanese, Korean, Simplified Chinese) so multi-script phrases render without tofu boxes or line clipping.

### 4.2 Content Architecture & Search
- **Zero-Extra-Read Language Switching:** Every `phrases/{slug}` document embeds all translations in a single `translations` map. Switching between English, Spanish, Filipino, and French updates the entire app instantaneously without re-querying Firestore.
- **Honest Draft Indicators:** Unreviewed seed translations show a subtle draft notice on `PhraseStudyScreen` (highlighted in amber on safety-critical categories like *Emergencies* and *Health & Pharmacy*).
- **Accent-Insensitive Local Search (`SearchNormalizer`):** Strips diacritics (e.g., typing `manana` matches `mañana`) and searches across target text, native meaning, pronunciation, and notes, with a direct hand-off to the AI Translator when a phrase isn't in the phrasebook.

### 4.3 Study Experience & Text-to-Speech
- **Recall Mode:** Hides the native translation so learners test their memory first, with a tap-to-reveal action and full TTS listening support.
- **Text-to-Speech (`SpeechService` + `TtsVoiceSelector`):** Uses `flutter_tts` with zero cloud API keys. Automatically maps language codes to platform locales (`es-MX`, `fil-PH`, `fr-FR`, `en-US`, etc.), ranks available device voices, supports **Normal** and **Slow** playback speeds, and gracefully displays voice availability in `ProfileScreen`.

### 4.4 Practice Quiz & Progress Tracking
- **Smart Distractor Generation:** `QuizController` pulls 3 distinct distractors from the active pool and shuffles all 4 options per question.
- **Mastery & Analytics (`ProgressScreen`):** Computes learned phrase percentage per target language, breaks mastery down by category, and summarizes average accuracy and recent scores from the last 20 saved quiz attempts.

### 4.5 AI Translator Guardrails
- **Security & Cost Controls:** Uses Firebase AI Logic (server-managed Gemini key — zero secrets in client code), requires a signed-in user with a verified email, enforces a 200-character input limit, wraps user input in `<<PHRASE>>...<</PHRASE>>` delimiters against prompt injection, enforces a 3-second request gap and 60-second quota cooldown, and checks personal history before calling Gemini.
- **Honest AI Labeling:** Every AI result displays an `"AI translation"` badge and gracefully handles non-phrase or unsupported inputs (`not_a_phrase`, `unsupported`).

### 4.6 Authentication, Privacy & Security Rules
- **Firebase Auth:** Email/password sign-in, registration, password reset, email verification resend with cooldown, and in-app **Delete Account** (cleans up Firestore user data + Auth account).
- **Strict `firestore.rules`:** Public collections (`languages`, `categories`, `phrases`) are read-only for clients; `users/{uid}` and all 5 subcollections require `request.auth.uid == uid`; all other paths are denied by default.

---

## 5. Firestore Entity-Relationship Model

```mermaid
erDiagram
    LANGUAGES {
        string code PK
        string name
        string nativeName
        string script
        string ttsLocale
        bool isActive
    }
    CATEGORIES {
        string slug PK
        int sortOrder
        string group
        string priority
        map names
        bool isActive
    }
    PHRASES {
        string slug PK
        string categoryId FK
        int sortOrder
        int difficulty
        map translations
        bool isActive
    }
    USERS {
        string uid PK
        string displayName
        string nativeLanguageCode
        string targetLanguageCode
        timestamp createdAt
    }
    FAVORITES {
        string phraseId PK
        string categoryId
        timestamp savedAt
    }
    LEARNED_PHRASES {
        string phraseId PK
        string targetLanguageCode
        timestamp learnedAt
    }
    QUIZ_ATTEMPTS {
        string attemptId PK
        string categoryId
        int score
        int totalQuestions
        double accuracy
        timestamp completedAt
    }
    TRANSLATION_HISTORY {
        string entryId PK
        string inputText
        string translation
        string pronunciation
        string exampleSentence
        bool isSaved
        timestamp createdAt
    }

    CATEGORIES ||--o{ PHRASES : contains
    USERS ||--o{ FAVORITES : saves
    USERS ||--o{ LEARNED_PHRASES : masters
    USERS ||--o{ QUIZ_ATTEMPTS : records
    USERS ||--o{ TRANSLATION_HISTORY : stores
```

---

## 6. Live Presentation & Demo Script (5–7 Minutes)

| Time | Section | What to Show & Say |
|---|---|---|
| **0:00–0:45** | **1. Intro & Onboarding** | Introduce Phrase Practice: a calm, travel-ready phrasebook built with Flutter, Firebase, Gemini AI Logic, and on-device TTS. Show language pair selection (`English → Spanish` / `Filipino` / `French`) and Light/Dark mode. |
| **0:45–1:45** | **2. Home, Categories & Search** | Walk through the Iris-Lavender greeting hero card, Featured Daily Phrase, and 20 grouped categories (*Everyday*, *Travel*, *Safety*). Tap **Search**, type `gracias` or `manana` (accent-insensitive), then type a custom phrase to show *"Can't find it? Translate it"*. |
| **1:45–2:45** | **3. Phrase Study, Recall Mode & TTS** | Open a phrase in *Greetings* or *Food*. Tap **Play Audio**, toggle **Normal / Slow** speed, toggle **Recall Mode** (hide & reveal meaning), tap **`Aa`** to enlarge text, then tap **Star (Favorite)** and **Mark Learned**. |
| **2:45–3:45** | **4. Practice Quiz & Review Mistakes** | Open the **Quiz** tab, pick a category and 5 questions, answer both right and wrong to show instant feedback, view the **Score & Accuracy** summary, and open **Review Mistakes** with audio playback. |
| **3:45–4:45** | **5. AI Translator & History** | Open **AI Translator** (with a verified account), enter a custom travel phrase like *"Where can I buy a SIM card?"*, highlight the `"AI translation"` badge, pronunciation hint, example sentence, usage note, and TTS button. Show **History** (`All` / `Saved`) and repeat the same phrase to show instant history reuse. |
| **4:45–5:30** | **6. Progress, Profile & Architecture** | Open **Progress** to show learned counts, category progress bars, and recent quiz stats. Open **Profile & Settings** to show Theme toggle, Speech speed, Audio voices, Privacy notice, and mention **0 analyzer issues / 190 passing tests** + Firestore security rules. |

---

## 7. Verification & Quality Metrics

- **Static Analysis:** `flutter analyze` → **0 issues**
- **Automated Test Suite:** `flutter test` → **190 / 190 passing**
  - Unit tests: language settings sync, search normalization, translator validation/parsing/error mapping, TTS voice ranking, quiz generation.
  - Widget tests: onboarding, auth flows, favorites optimistic rollback & Undo, quiz flow, progress/settings, translator gates & history.
  - Layout & Typography tests: multi-script rendering across all 8 languages and responsive overflow matrix across **320px–1280px** widths and **1.0x–2.0x** system text scales.
- **Seed Integrity:** `node tools/seed/verify.js` & `node tools/seed/check-script.js fr` → **PASS** (8 languages, 20 categories, 200 phrases).
