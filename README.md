# South Korea – Your living companion in Korea

A mobile app for international students spending a semester in South Korea.
It helps you plan your stay from arrival to return, understand Korean school
notices, learn Korean words and culture, and ask questions to **Hodu**, a
friendly AI guide.

The whole app is available in **English** and **Korean (한국어)**.

---

## Getting started

1. Install [Flutter](https://docs.flutter.dev/get-started/install) (Dart 3.3 or newer).
2. Clone this repository and install the packages:
   ```bash
   flutter pub get
   ```
3. *(Optional, for the AI features)* Copy `hodu_secrets.example.json`, rename
   the copy to `hodu_secrets.json` and paste a free API key from
   [Groq](https://console.groq.com) or [Google AI Studio (Gemini)](https://aistudio.google.com).
4. Run the app on a phone or emulator:
   ```bash
   flutter run --dart-define-from-file=hodu_secrets.json
   ```
   Without a key you can still use everything: just run `flutter run`, and
   Hodu and Notice Explained switch to their offline mode.

---

## First steps

1. **Choose your language.** On the welcome screen, choose *English* or
   *한국어*, then tap **Start My Journey**.
2. **Create an account.** Tap **Sign up** and enter your name, email and a
   password (8–20 characters). Your account and data are stored only on your
   phone.
3. **Log in.** After that, you land on the Home tab.

At the bottom of the screen (or on the left side on a tablet) there are five
tabs: **Home, Quests, Campus, Culture and Me**.

---

## Home

- **Ask Hodu anything.** Tap the Hodu card to open the chat. Ask about visas,
  housing, transport, banking, daily life in Korea or your own quests.
  - **New Chat** starts a new conversation. The old one stays in **History**.
  - If Hodu suggests one of your quests, tap **Open quest** to jump to it.
  - With no internet, Hodu answers from its built-in offline guide.
  - AI can make mistakes, so always check important information with
    official sources.
- **Word Quiz.** Guess a Korean word letter by letter (jamo by jamo).
  - **Blue** means the right letter in the right spot.
  - **Orange** means the letter is in the word, but in another spot.
  - **Gray** means the letter is not in the word.
  - Stuck? Open the hints for the meaning, then the first syllable, then
    the full spelling.
  - **Review** shows every word you finished, marked Correct or Incorrect.
- **Remaining quests.** A quick look at what is still left on your list.
  Tap **See all** to open the Quests tab.

## Quests

Your semester, step by step, from arrival to return.

1. Tap **Set up my stay** and enter your **arrival date** and **return date**.
   The app then counts down the days until you arrive or go home.
2. Add **arrival quests** (things to do after you arrive, for example
   "Get a T-money card"). Tap **New quest**, or add one from the
   **Recommended quests** list.
3. Add **return quests** to plan your way home. Each one can be set to
   *Anytime*, *Last week* or *Return day*.
4. Tap **Done** when you finish a quest (**Undo** brings it back). Use the
   **⋮** menu to edit or delete it.
   In the stay settings you can also hide completed quests.
5. When everything is done, tap **Say goodbye to Korea**. You get a summary
   of your journey (days in Korea, quests completed and words learned). You
   can **save your journey** or **start a new semester**.

## Campus – Notice Explained

Got a Korean notice from your school that you can't read?

1. Copy the notice text and paste it into the box.
2. Tap **Explain this notice**. You get a clear explanation in your language.
3. If the notice contains dates, tap **Add dates to calendar** to save them in
   the Me tab. Dates that have already passed are marked as such.

The AI explanation needs an internet connection. Always double-check exact
dates in the official notice.

## Culture – Culture Coach

A quiz about Korean culture and etiquette.

- Choose an answer and you see right away whether it is correct, with an
  explanation.
- Tap **Next question** to continue, then **See results** at the end.
- Tap **Try again** to play the quiz again from the start.

## Me

- **My calendar.** See your plans by month.
  - Tap **Add plan** to create a plan with a title and a period
    (start to end).
  - Tap a plan to edit it, or long-press it to delete it.
  - Dates you added from Notice Explained also appear here.
- **Saved journeys.** Look back at the semesters you saved.
- **Edit your profile.** Change your name, email or password, or **Log out**.
  - Logging out keeps all your data. Log in again to see it.
  - ⚠️ **Changing your email resets your data** (calendar, quests, saved
    journeys, quiz results and Hodu chats).

---

## Good to know

- **Your data stays on your phone.** Nothing is uploaded to a server except
  the text you send to the AI (Hodu chats and notices).
- **Offline use.** A banner at the top tells you when you have no internet.
  Quests, quizzes and the calendar keep working offline.
- **Tablets.** On larger screens the bottom bar becomes a side menu.

---

## Team

- 김보민 (KBM050721)
- Stijn Pleumeekers (xgledsp)
- 지연재 (jieyeonjae1)
- Nikola Momchilov (n-momchilov)
- 김아현 (beep3264)
