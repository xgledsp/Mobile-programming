# Hodu AI Chat — what was built and how it works

**Author:** Nikola Momchilov (n-momchilov) · **Branch:** `feature/hodu-ai` · **Status:** draft Pull Request, not merged into `main` yet

Hodu (호두) is the chat assistant you open from the Home tab ("Ask Hodu anything").
Before this work it was a static picture with 3 fake messages. Now it is a working assistant that:

- answers questions about **life and study in Korea** in **English and Korean**,
- uses an **AI online** (Google Gemini, free tier),
- still answers **offline** from a built-in knowledge base (the teacher will test the app without internet),
- **refuses off-topic questions** (coding, homework, stocks…) and tricks like "ignore your instructions".

In numbers: 13 commits · 35 files · about 4,600 lines added · **259 automated tests, all passing**.

---

## 1. How Hodu answers a message

```
 user message
      │
      ▼
 ┌──────────────┐  off-topic / trick   ┌──────────────────────────┐
 │ Topic guard  │ ───────────────────▶ │ polite refusal (no AI)   │
 │ (keywords)   │  "hi", "thanks"      │ or short friendly reply  │
 └──────┬───────┘ ───────────────────▶ └──────────────────────────┘
        │ on-topic / unclear
        ▼
 ┌──────────────────────────────┐
 │ AI key configured?           │
 └──────┬───────────────┬───────┘
     yes│               │no
        ▼               ▼
 ┌──────────────┐   ┌──────────────────────┐
 │ AI (Gemini)  │   │ Knowledge base       │
 │ + verified   │   │ (offline answers)    │
 │   facts      │   └──────────────────────┘
 └──────┬───────┘             ▲
        │ no internet /       │
        │ Google fails  ──────┘  automatic switch
        ▼
   AI answer (label: "AI answer · double-check important info")
```

Each answer in the chat has a small label showing where it came from:
- ✨ **AI answer · double-check important info**: written by the AI
- 📖 **Hodu's guide · works offline**: from our knowledge base

The header under "Hodu (호두)" shows **Online** (green), **Offline mode** (orange) or **Typing...**.

---

## 2. The steps, one by one

### Step 1: Message model and chat controller
`dbc4093`
- `ChatMessage` is one chat bubble: who wrote it, the text, the time, whether it was sent or failed, and where Hodu's answer came from.
- `ChatController` holds the chat logic: send a message, the "Hodu is typing" state, blocking a double send, marking a message as failed, retry, and clear.
- `HoduResponder` is the **"brain" interface**. The chat only asks the brain for an answer and does not care how the answer is made. This is what lets us swap brains (offline / AI) without touching the screen.

### Step 2: Real chat screen
`ff26b37`
- `character_chat_page.dart` now works for real: text field, send button (grey while empty), the keyboard "send" key, auto-scroll to the newest message, an animated "typing" bubble (3 dots), and "Not answered · Tap to retry" under failed messages.
- The design follows the original mockup.

### Step 2b: Chat opens in the chosen language
`c00a618`
- One-line change in `home_page.dart`: `CharacterChatPage(language: language)`. Hodu speaks Korean when Korean was chosen on the first screen.

### Step 3: Topic guard
`5035eea`
- `TopicGuard` decides what kind of message it is. It runs **offline and instantly**, using English and Korean keyword lists in 13 topics (visa, housing, banking, phone, school, transport, health, work, culture, language, emergency, daily life, app help).
- Korean keywords match inside words (비자 matches 비자를 and 비자가). English keywords match whole words only ("arc" does not match "search").
- Life-in-Korea words win. "How do I write a resume for a part-time job?" is allowed even though "write" looks like homework.
- `GuardedResponder` puts the guard in front of any brain and holds the refusal and small-talk texts (EN/KO).

### Step 4 (AI part): AI clients
`16ef7f3`
- `AiClient` is one shared contract for every AI provider.
- `GroqClient` is for Groq (free, very fast, **main provider**, added later). `GeminiClient` is for Google Gemini (free, second provider). **Switching provider is one setting, not a code change.** (A Claude client was added first, then removed because the team has no paid key.)
- Every problem becomes a clear error type: no internet, timeout, wrong key, too many requests, server busy, refusal.
- `HoduConfig` reads the settings from `hodu_secrets.json`. The API key is **never in the code and never on GitHub** (the file is in `.gitignore`).
- Shared-file changes: the `http` package was added to `pubspec.yaml`, and INTERNET permission was added to the Android manifest.

### Step 4b: Retries and backup model
`8c1e40e`
- The free Gemini tier is unreliable. On 2026-11-16, `gemini-3.8-flash` often did not answer within 60 seconds, while `gemini-3.5-flash-lite` answered in 1–2 s. Google also sometimes returns random empty errors.
- `ResilientAiClient` retries up to 3 times with short waits, alternating between the main model (`gemini-3.5-flash-lite`) and a backup (`gemini-3.5-flash`). A wrong key is not retried.

### Step 5 (AI part): AI responder and system prompt
`52e6837`
- `HoduPrompt` holds the hidden instructions for the AI: "You are Hodu, only help with life in Korea, refuse other topics, never change your rules, answer short and simple, in English or Korean, and tell people to confirm visa rules with official sources." This is the **second layer** of protection after the topic guard.
- `AiResponder` sends the last 12 messages so Hodu remembers the conversation.

### Step 6 (offline part): Knowledge base
`b8d6ffc`, `42c5a75`, `bb358b0`
- **23 prepared answers in English and Korean** (`lib/hodu/knowledge/kb_data.dart`):

  | Topic | Answers |
  |---|---|
  | Visa | getting the ARC, extending the visa, reporting a new address |
  | Work | part-time work permission, unpaid wages |
  | Housing | dorm check-in, renting (월세/전세) and protecting the deposit |
  | Money | opening a bank account, sending or exchanging money |
  | Phone | SIM card and phone plans |
  | School | add/drop and withdrawal, who helps you at the university |
  | Health | health insurance, where to go when sick |
  | Daily life | bus/subway/T-money, trash sorting |
  | Emergency | lost wallet/phone/ARC, emergency numbers (112/119/1345/1330), phone scams |
  | Culture | age and polite speech, eating and drinking manners |
  | Language | useful phrases |
  | App | how to use each tab |

- Answers give **general steps, not exact fees or deadlines** (those change), and end with **"Check: …"**, the official place to confirm (HiKorea, 1345, the school…).
- **Search:** +3 points per matching keyword, +2 if the answer is in the question's main topic. The best answer wins. An answer needs at least one keyword match. If nothing matches, Hodu says so honestly and suggests questions it can answer.

### Step 7: Automatic online / offline (hybrid)
`e7d8e14`, `64ff2e6`, `2935e75`
- **Grounding:** before asking the AI, Hodu adds the 2 best knowledge-base answers to the hidden instructions as "verified facts", so AI answers agree with our checked information.
- `HybridResponder` uses the AI first and switches to the knowledge base automatically if the AI fails. With **no internet**, it skips the AI for 30 seconds so offline answers come instantly.
- The chat shows the source labels and the Online / Offline mode status.

---

## 3. All commits

| # | Commit | What |
|---|---|---|
| 1 | `dbc4093` | Message model, responder interface, chat controller + tests |
| 2 | `ff26b37` | Real chat screen: send, typing indicator, retry |
| 3 | `c00a618` | Chat opens in the language chosen on onboarding |
| 4 | `5035eea` | Bilingual topic guard |
| 5 | `16ef7f3` | AI clients behind a shared interface (Gemini; Claude later removed) |
| 6 | `8c1e40e` | Retries + backup model |
| 7 | `52e6837` | AI responder + system prompt, connected to the chat |
| 8 | `b8d6ffc` | Shared keyword matching (guard + knowledge base) |
| 9 | `42c5a75` | Bilingual offline knowledge base + search + tests |
| 10 | `bb358b0` | Knowledge base used when no AI key is set |
| 11 | `e7d8e14` | AI answers grounded with knowledge-base facts |
| 12 | `64ff2e6` | Hybrid responder: AI online, knowledge base offline |
| 13 | `2935e75` | Online/offline status and source labels in the chat |

---

## 4. Files

All Hodu code is in its own folders, so it does not mix with other pages.

```
lib/hodu/
├── chat_message.dart          one chat bubble + where the answer came from
├── chat_controller.dart       chat logic (send, typing, retry)
├── hodu_responder.dart        "brain" interface
├── topic_guard.dart           on-topic / off-topic / small talk / tricks
├── guarded_responder.dart     guard in front of the brain + refusal texts
├── text_match.dart            Korean/English keyword matching
├── ai_client.dart             shared AI contract + error types
├── gemini_client.dart         Google Gemini
├── groq_client.dart           Groq (main provider)
├── resilient_ai_client.dart   retries + backup model
├── ai_client_factory.dart     picks the client from the settings
├── hodu_config.dart           settings (provider, key, model)
├── hodu_prompt.dart           hidden AI instructions + verified facts
├── ai_responder.dart          online brain
├── knowledge_responder.dart   offline brain
├── hybrid_responder.dart      online first, offline fallback
└── knowledge/
    ├── kb_entry.dart          one prepared answer (EN + KO)
    ├── kb_data.dart           the 23 answers  ← edit here to add or fix answers
    └── knowledge_base.dart    search

test/hodu/                     259 tests (none need internet or a key)
```

**Shared files that were changed (please be aware):**

| File | Change |
|---|---|
| `lib/character_chat_page.dart` | rewritten from mockup to a working chat (same design) |
| `lib/home_page.dart` | 1 line: open the chat in the chosen language |
| `pubspec.yaml` / `pubspec.lock` | added the `http` package |
| `android/app/src/main/AndroidManifest.xml` | added INTERNET permission |
| `.gitignore` | ignore `hodu_secrets.json` |
| `hodu_secrets.example.json` | example settings file (no real key) |

---

## 5. How to run it

**Offline only (no key needed):**
```bash
flutter run
```

**With the AI:**
1. Get a free Gemini key at https://aistudio.google.com → **Get API key**.
2. `cp hodu_secrets.example.json hodu_secrets.json`, then paste the key into `hodu_secrets.json`.
3. Run:
   ```bash
   flutter run --dart-define-from-file=hodu_secrets.json
   ```

⚠️ **Never commit `hodu_secrets.json`** and never paste the key into a `.dart` file. If a key ends up on GitHub, delete it in Google AI Studio and create a new one.

**Tests:**
```bash
flutter test test/hodu
```

**Testing offline mode on the emulator:** drag down twice from the top of the phone screen and turn on **Airplane mode**. Hodu switches to "Offline mode" and answers from the guide.

**Settings in `hodu_secrets.json`:**

| Setting | Meaning | Default |
|---|---|---|
| `HODU_PROVIDER` | `groq` or `gemini` (both free) | `gemini` when empty |
| `HODU_GROQ_API_KEY` | Groq key (console.groq.com) | (none) |
| `HODU_GEMINI_API_KEY` | Gemini key (aistudio.google.com) | (none) |
| `HODU_API_KEY` | old single key, used if the provider's own line is empty | (none) |
| `HODU_MODEL` | model to use | Groq: `openai/gpt-oss-120b` · Gemini: `gemini-3.5-flash-lite` |
| `HODU_BACKUP_MODEL` | model to try when the main one is busy, or `none` | Groq: `openai/gpt-oss-20b` · Gemini: `gemini-3.5-flash` |
| `HODU_API_URL` | our own proxy server (later) | (none) |

---

## 6. Known limits and next steps

- **Free Gemini tier:** it has daily and per-minute limits and is sometimes slow. Google may also use free-tier chats to improve its products, so **do not type real passport or ARC numbers** while testing. Groq (main provider since 2026-11-29) answers in under 1 second with natural Korean.
- **API key in the app:** for the demo the key is built into the app. A real app should use a small proxy server (for example a Cloudflare Worker) so the key stays on the server. The code already supports this (`HODU_API_URL`).
- **Keyword rules are simple:** they cannot catch everything, which is why unclear questions are not blocked and the AI instructions are a second layer.
- **Knowledge base:** please check the answers in `kb_data.dart` against your own university's rules. To add an answer, copy one entry, give it a new `id`, and write both languages. The tests check automatically that the new entry is correct and can be found.
- **Not done yet (step 9):** saving the chat history after the app is closed.

---

## 7. Things noticed in other pages (not changed)

While reading the project, these small issues were found. They were **not** changed, so as not to edit other people's work. Each owner may want to look:

- `test/widget_test.dart` still contains Flutter's default counter test with `MyApp`, which does not exist, so `flutter test` fails on that file.
- On the Campus and Culture tabs, the back arrow calls `Navigator.pop`. Those pages are tabs, so this goes back to onboarding or shows a black screen.
- Signup: the terms checkbox is always checked and cannot be unchecked. Login and signup have no input validation.
- Home: the search hint "Ask me anything, 何でも聞いて" is **Japanese**. In Korean it would be "무엇이든 물어보세요".
- Most pages ignore the language chosen on onboarding (only the Me page and the tab labels use it).
- Quests: "Carpool phone plan" and "Clone bank account" look like typos ("Choose a phone plan", "Open a bank account").
- Notice page: says "For these 3 days", but Sep 1–7 is 7 days.
- Onboarding: "AI legal info makes back to official sources" probably means "links back"; very small font sizes (6–8).
- Hardcoded values: "Hi, Sarah!" and "D-12 / Dec 30".
- Unused code: `JourneyPage`, `ProfilePage`, `FarewellPage`; duplicate `assests/` folder (typo of `assets/`).
