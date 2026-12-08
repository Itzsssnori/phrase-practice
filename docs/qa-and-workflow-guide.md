# Phrase Practice — QA Checklist & Team Workflow Guide

Use this guide to run structured Quality Assurance (QA) across **Android APK**, **Web (Chrome)**, and **FlutterFlow Studio (Test/Run Mode)**. Check off each box as you verify it, log any issues using the bug template below, and sign off at the bottom before final release or presentation.

---

## 1. QA & Fix Workflow

```mermaid
flowchart LR
    A[1. Pick Build\nAPK / Chrome / FlutterFlow] --> B[2. Run Guest Mode Pass\nSections A–E]
    B --> C[3. Run Signed-In Pass\nSections E–J]
    C --> D{Any Bugs?}
    D -- Yes --> E[4. Log Bug with\nSeverity P0–P3 + Steps]
    E --> F[5. Fix on Feature Branch\nflutter analyze & test]
    F --> G[6. Merge PR to main\n& Sync FlutterFlow]
    G --> C
    D -- No --> H[7. Sign Off QA Table\nReady for Demo / Release]
```

### Severity Levels
| Level | Meaning | Action Required |
|---|---|---|
| **P0 — Blocker** | App crashes, login fails, data won't load, or AI Translator is completely broken. | Must fix before release/demo. |
| **P1 — Major** | Core feature misbehaves (wrong quiz score, favorites don't sync, unreadable text in dark mode). | Fix before sign-off. |
| **P2 — Minor** | Small visual alignment issue, typo, minor spacing glitch. | Fix if time allows. |
| **P3 — Polish** | Nice-to-have improvement or enhancement idea. | Log for next iteration. |

---

## 2. Pre-QA Setup

Before testing, prepare:
- [ ] **Build under test:**
  - Android: Install latest `phrase-practice-latest.apk` on a physical device or emulator.
  - Web: Run `flutter run -d chrome` on latest `main`.
  - FlutterFlow: Open **Phrase Practice** (`phrase-practice-3qbhb4`) and click **Test Mode / Run Mode**.
- [ ] **Test accounts ready:**
  - **Guest session** (signed out)
  - **Verified test account** (signed in with `emailVerified == true` for AI Translator)
  - **Unverified test account** *(optional, to verify the email-verification gate)*

---

## 3. Feature-by-Feature QA Checklist

### A. Launch, Onboarding & Language Switching
- [ ] App launches cleanly with splash/loading state and no red error screens.
- [ ] First-time onboarding lets you choose **I speak** (native) and **I'm learning** (target) languages.
- [ ] Selecting the same language for both automatically swaps them (cannot set `en → en`).
- [ ] Switching languages from **Home** or **Profile** (`LanguagePickerSheet`) updates all phrase cards and categories immediately across **English (`en`)**, **Spanish (`es`)**, **Filipino (`fil`)**, and **French (`fr`)**.
- [ ] Selected language pair persists after closing and reopening the app.

### B. Home, Categories & Phrase Browsing
- [ ] **Home** displays: Greeting Hero Card, Search bar, Featured Daily Phrase, Practice by Category, Favorites card, and AI Translator card.
- [ ] **Categories** tab loads all **20 active categories** and filters cleanly by **All**, **Everyday**, **Travel**, and **Safety**.
- [ ] Tapping any category opens **Category Phrases** and displays all **10 phrases** for that category (never empty).
- [ ] Pulling to refresh reloads data cleanly without duplicating items.

### C. Phrase Study, Recall Mode & Text-to-Speech (TTS)
- [ ] Opening a phrase shows target phrase, phonetic pronunciation, native translation, example sentence, and usage/cultural note (when present).
- [ ] **Recall Mode toggle:** Hides the native translation until **Reveal translation** is tapped; persists across phrases.
- [ ] **`Aa` text-size toggle:** Switches between Normal and Large study typography without clipping or overflow.
- [ ] **TTS Play button:** Reads the target phrase aloud in the correct language locale (`es`, `fil`, `fr`, `en`).
- [ ] **Speech speed toggle:** Switches between **Normal** and **Slow** playback speed.
- [ ] Navigating back **while TTS is speaking** stops audio cleanly without throwing any framework error.
- [ ] Example sentence audio button plays the example sentence aloud.

### D. Search & AI Translator Handoff
- [ ] Typing a keyword filters phrases across target text, native text, pronunciation, and notes.
- [ ] Accent-insensitive search works (e.g., typing `manana` matches `mañana`).
- [ ] Typing a phrase not in the phrasebook shows **"Can't find it? Translate it"** and tapping it opens **AI Translator** with the search text prefilled (without auto-sending).

### E. Guest Mode vs. Signed-In Authentication
- [ ] **Guest Mode:** Can browse categories, study phrases, use Recall Mode, listen to TTS, search, and take practice quizzes with **zero Firestore permission errors**.
- [ ] **Guest Mode gates:** Opening **Favorites**, **Progress**, or **Translation History** as a guest shows a friendly Sign-In prompt (no crash or permission banner).
- [ ] **Register:** Form rejects empty fields, invalid email, short password, and mismatched confirm password with clear inline messages.
- [ ] **Login:** Valid credentials sign in and route to Home; wrong password shows a friendly error message.
- [ ] **Forgot Password:** Submitting a valid email sends a reset link and shows confirmation feedback.
- [ ] **Sign Out:** Clears user session cleanly and returns to Guest/Login state.
- [ ] **Email Verification (Flutter app):** Unverified accounts see a verification banner with **Resend** and **I've verified** refresh.

### F. Favorites & Learned Phrases Sync
- [ ] Tapping the **Star** icon on a phrase card or Study screen saves it to **Favorites** immediately.
- [ ] Unstarring removes it (and shows an **Undo** snackbar in the Flutter app).
- [ ] Tapping **Mark Learned** updates the button state and increments the count on **Progress**.
- [ ] Favorites and Learned phrases persist after restarting the app or signing back in.

### G. Practice Quiz & Review Mistakes
- [ ] **Quiz Setup** lets you choose Category (All or specific), Direction (`Native → Target` or `Target → Native`), and Question Count (`5`, `10`, `15`).
- [ ] Every quiz question displays 1 prompt and 4 distinct multiple-choice options.
- [ ] Selecting an answer shows immediate **Correct / Incorrect** feedback and prevents double-answering.
- [ ] **Quiz Result** displays accurate `score / total` and accuracy percentage.
- [ ] If at least 1 question was missed, **Review Mistakes** lists each missed phrase with your answer vs. the correct answer and working TTS playback.
- [ ] Signed-in quiz attempts appear in **Progress** stats.

### H. AI Translator & Translation History
- [ ] Empty or whitespace-only input is blocked with a clear validation message.
- [ ] Submitting a valid phrase (e.g., *"Where can I buy a SIM card?"*) shows a loading indicator, then renders:
  - `"AI translation"` badge
  - Translated phrase in target language
  - Phonetic pronunciation hint
  - Example sentence + source translation
  - Usage/regional note (when applicable)
  - Working TTS audio button
- [ ] Repeating the exact same phrase in the same language pair reuses personal history cleanly.
- [ ] **Translation History** shows past translations, supports **All / Saved** filtering, starring, TTS playback, and deleting entries.
- [ ] Rapidly tapping Translate respects the cooldown / disables the button while in-flight.

### I. Theme, Dark Mode & Responsive Layout
- [ ] Switching between **Light Mode** (Soft Lavender & Royal Iris) and **Dark Mode** (Obsidian Slate & Luminous Iris) updates every screen cleanly.
- [ ] **Dark Mode text inputs:** Typed text inside Search, Login, Register, Forgot Password, and AI Translator `TextField`s is clearly readable (light text on dark surface, never black-on-dark).
- [ ] No yellow/black overflow stripes or clipped buttons on narrow phone screens or enlarged system font sizes.
- [ ] All 5 Bottom Navigation tabs (**Home**, **Categories**, **Quiz**, **Progress**, **Profile**) highlight correctly and switch cleanly.

### J. Privacy, Security & Offline Resilience
- [ ] **Privacy & Data** screen opens from Profile and clearly explains stored data, AI Translator, and on-device TTS.
- [ ] Turning off internet shows a friendly network/offline error message with a Retry option (no unhandled crash).
- [ ] **Security check:** No API keys, tokens, or service-account credentials appear anywhere in the app UI, logs, screenshots, or repo.

---

## 4. Bug Report Template

Copy and paste this into a GitHub Issue or team chat whenever a check fails:

```markdown
### Bug Summary
- **Title:** [Short description of what went wrong]
- **Severity:** P0 / P1 / P2 / P3
- **Platform:** Android APK / Chrome Web / FlutterFlow Run Mode
- **Account Mode:** Guest / Signed-In (Unverified) / Signed-In (Verified)
- **Theme:** Light / Dark
- **Language Pair:** e.g. English → Spanish

### Steps to Reproduce
1. Go to ...
2. Tap ...
3. Observe ...

### Expected Result
What should have happened.

### Actual Result
What actually happened (paste exact error message or attach screenshot).
```

---

## 5. Developer Fix & Release Workflow

When fixing a bug found during QA:

1. **Branch from latest `main`:**
   ```bash
   git checkout main && git pull origin main
   git checkout -b fix/<short-bug-name>
   ```
2. **Apply fix & verify locally (required before PR):**
   ```bash
   flutter analyze   # Must report 0 issues
   flutter test      # Must pass all tests (190/190)
   ```
3. **Push & open a Pull Request to `main`:** (`main` is protected — never push directly).
4. **Sync FlutterFlow (if UI/logic changed):**
   - Only **one person edits FlutterFlow at a time**.
   - Run `./fft check` and `./fft push -m "<short summary>"` from `/home/nori/phrase_practice-fft`, then verify in FlutterFlow Test Mode.
5. **Rebuild Android APK (for phone re-test):**
   ```bash
   flutter build apk --release
   ```

---

## 6. QA Sign-Off

| Tester | Platform(s) Tested | Sections Completed | Result (Pass / Fail) | Date | Notes |
|---|---|---|---|---|---|
| Nori | Android APK / Web / FlutterFlow | A–J | | | |
| Enzo | Android APK / Web / FlutterFlow | A–J | | | |
| Charm | Android APK / Web / FlutterFlow | A–J | | | |
