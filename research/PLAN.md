# Lingraph: Learn Kana — Gap Analysis & Product Plan

_Companion to [COMPETITORS.md](./COMPETITORS.md). Constraints: solo developer, everything on-device (PencilKit + Vision + AVSpeechSynthesizer + WidgetKit + StoreKit 2), no paid APIs, no accounts. Date: 2026-12-22._

---

## 1. Where the app is today

From the current codebase (`LearnKana/`):
- 92 basic kana (46 hiragana + 46 katakana) in `Models/KanaData.swift`; **no dakuten/handakuten, no yōon**.
- Trace → copy → recall modes on a PencilKit canvas, Vision text recognition (`RecognitionService`, `KanaMatcher`), guide-line analysis, strictness/romaji/haptics settings.
- Progress is a linear state per character (`PracticeState`: new/traced/copied/recalled/needsReview) — **no scheduling** (no due dates, intervals, review history).
- **No audio, no mnemonics, no stroke-order data, no widget, no monetization.**
- Tech note: `KanaCharacter.id = UUID()` is regenerated on every launch; persist progress keyed by the kana string (or a stable id) before adding SRS history.

## 2. Gap analysis

| Need (evidence) | Market leaders | Lingraph today | Gap |
|---|---|---|---|
| Real handwriting feedback (Longcamp: writing → better long-term letter retention) | Write It!, Kana (App to Learn), Ringotan, Luli | ✅ Vision recognition, strictness setting | Strength. Add stroke **order/direction** checking (Vision can't see it). |
| Stroke-order guidance | Write It!, Dr. Moku (animation), Luli | ❌ guide lines only | **Big gap** — KanjiVG (CC BY-SA 3.0) has kana stroke paths + order. |
| Spaced repetition | Luli, Ringotan, Kana Mind, renshuu | ❌ linear states | **Big gap** — core retention mechanism. |
| Audio | MARU (voice actress), Dr. Moku, Luli | ❌ | **Gap**; broken audio is the #2 complaint across competitors → reliability is a differentiator. |
| Mnemonics | Dr. Moku, Hiragana Quest, Tofugu (web) | ❌ | Gap; the main "teaching" tool for day 1. |
| Confusable-pair training (interleaving research) | Nobody does this explicitly in-app | ❌ | **Open space** — differentiator. |
| Dakuten / yōon | Most leaders | ❌ | Expected baseline; rule-based so cheap to add. |
| Widget / ambient learning | Hourly Kana (paywalled) | ❌ | Opportunity: free widget vs subscription-only competitor. |
| Honest pricing | Kana (free), renshuu (free), Ringotan (free) set user expectations; paid ones get "SCAM / not free" reviews | none yet | Opportunity: clear free scope + one-time unlock. |
| No account, works offline, no ads | Mixed (Dr. Moku forces account, Write It! ads) | ✅ | Strength — say it on the store page. |
| iPad + Apple Pencil, iPhone Duo/foldable | Requested in 2026 reviews of Write It!, MARU | PencilKit already | Cheap win: layout that adapts, pencil-first canvas. |

## 3. Positioning

**Statement:** _For beginners who want to actually **read and write** Japanese kana, Lingraph is the calm, pen-first kana tutor that teaches each character with a mnemonic, shows the strokes, checks your handwriting on-device, and brings back exactly the kana you're about to forget — all of hiragana free, no ads, no account, and one honest unlock for the rest._

Proof points for screenshots (in this order): (1) "Write it. Remember it." — hand drawing a kana with live feedback; (2) stroke-order animation + mnemonic card; (3) "Learns what you forget" — review queue; (4) シ vs ツ contrast drill ("Never mix up シ and ツ again"); (5) widget on Home/Lock Screen; (6) "Hiragana free forever · One-time unlock · No ads · No account · Works offline".

Promise: **"Read and write all hiragana in 7 days, ~10 minutes a day."**

## 4. Prioritized feature plan

Effort for a solo dev: S ≤ 2 days, M ≈ 1 week, L ≈ 2+ weeks. Impact = retention + conversion + ASO/review effect.

### P0 — launch of the redesign (core learning loop + money)

| # | Feature | Impact | Effort | Notes |
|---|---|---|---|---|
| 1 | **SRS review queue** | Very high | M | Leitner boxes (e.g. 10 min → 1 d → 3 d → 7 d → 16 d → 35 d) driven by handwriting grade: first-try correct ↑ box, correct-after-hint stay, wrong → box 1. Store every review event (date, mode, grade, recognized-as) so FSRS-lite can replace it later. Home shows "N due · M new". Daily cap on new items (default 5–8). |
| 2 | **Stroke-order guidance + stroke check** | Very high | M–L | Bundle KanjiVG kana SVGs (CC BY-SA 3.0 → credit in About; share-alike applies to the derived stroke data file). Animate strokes in trace mode; in copy/recall compare each PKStroke's start point, direction and count to reference (simple heuristics: count, start-quadrant, dominant direction). Show gentle "stroke 2 goes upward" hints — this is exactly what separates ソ/ン and シ/ツ. |
| 3 | **Audio (AVSpeechSynthesizer ja-JP)** | High | S | Speak kana on reveal and on tap; prefer enhanced/premium ja-JP voice if installed and offer a one-tap guide to download it. Add sample word per kana (for っ/long vowels). Must work offline and be tested on silent-mode (`AVAudioSession .playback` toggle in settings). |
| 4 | **Mnemonic cards (original, code-drawn)** | High | M | One image + one line per basic kana, shown in "learn" step before trace. Draw simple vector overlays in SwiftUI/Canvas (fits the redesign's code-drawn art style). Localize keyword per language (en/pt-BR/es need different hooks; get native review). Do not copy Tofugu/Dr. Moku imagery. |
| 5 | **Guided path: learn by row, review interleaved** | High | S–M | New kana introduced blocked by row (あ-row, か-row…), reviews interleave all learned kana. Free choice remains (pick script/rows/mode) — "forced curriculum" is a common complaint. |
| 6 | **Monetization: free hiragana + one-time "Lingraph Pro"** | High | S | StoreKit 2 non-consumable, family sharing on, restore button, paywall shown only at natural boundaries (see §5). |
| 7 | **Onboarding that teaches あいうえお in ~2 minutes** | High | S | Goal pick (reading / writing / both), script pick, notification time; then immediately learn あ with mnemonic → trace → write. Skip the long questionnaire. |

### P1 — first update(s) after launch

| # | Feature | Impact | Effort | Notes |
|---|---|---|---|---|
| 8 | **Confusable-pair contrast drills** | High (differentiator) | S–M | Curated sets: シ/ツ, ソ/ン, ノ/メ, ク/ケ/タ, ウ/ワ/フ, コ/ユ, チ/テ, ス/ヌ; ぬ/め, ね/れ/わ, は/ほ/け, る/ろ, き/さ/ち, あ/お, い/こ/り, し/つ, ら/ち, ま/も. Plus **personal** pairs auto-created when recognition says user wrote X for Y. Show both side by side with the distinguishing stroke highlighted, then a quick interleaved run. |
| 9 | **Dakuten/handakuten + yōon sets** | High (baseline) | S–M | Teach as rules ("゛ voices the consonant: か→が", "small ゃゅょ glue to i-column") with short drills; add ~58 + ~66 items to recognition matching (Vision handles small kana inconsistently — normalize small/large in matcher and check size by bounding box). |
| 10 | **Kana-of-the-day widget (free)** | Medium-High | S–M | WidgetKit small/medium + Lock Screen accessory: shows a due/recent kana, mnemonic keyword, tap → deep link to write it. Free for all users (wedge vs Hourly Kana's paywall). |
| 11 | **Quiz modes** | Medium-High | M | (a) Listening → write (best: retrieval + generation); (b) recognition multiple choice with distractors from confusable sets; (c) see kana → type romaji (keyboard, fast review); (d) read short words (ねこ, すし, テレビ) to bridge to real reading. All feed the same SRS grades (weighted: write > type > choose). |
| 12 | **Kind streaks & progress** | Medium | S | Streak counts days with any review; 1–2 automatic "rest days" per week; streak freeze earned, never sold; no guilt copy. Progress map of the kana chart colored by SRS box ("strength"). |
| 13 | **iPad/Pencil & foldable layouts** | Medium | S–M | Larger canvas, pencil-only drawing option (`drawingPolicy`), side-by-side reference + canvas on wide widths. Requested in 2026 competitor reviews. |
| 14 | **iCloud sync** | Medium | M | CloudKit/SwiftData sync of review log; no account. |

### P2 — later / nice to have

- FSRS-lite scheduler using the stored review log (per-user parameters after ~200 reviews).
- Word reading packs (first 200 katakana loanwords, food/anime words) → bridge to vocab; potential second paid pack or included in Pro.
- Recorded native audio for 92 base kana (one-off cost of a voice recording, still no API).
- Apple Watch / Live Activity mini-review, Shortcuts/App Intents ("Review 5 kana").
- Handwriting "style" feedback (balance, proportions) using DrawingGuideAnalyzer.
- Printable practice sheets (PDF export, genkō-yōshi grid).
- Kanji starter (only if kana retention metrics are good).

### Impact vs effort summary

```
Impact ▲
  Very │ 1 SRS(M)   2 Stroke order(M-L)
  high │
  High │ 3 Audio(S) 5 Path(S-M) 6 Pro(S) 7 Onboarding(S)   4 Mnemonics(M)
       │ 8 Confusables(S-M) 9 Dakuten/Yoon(S-M)            11 Quiz modes(M)
  Med  │ 10 Widget(S-M) 12 Kind streaks(S) 13 iPad(S-M)     14 iCloud(M)
       └──────────────────────────────────────────────────────────────► Effort
          S                         M                         L
```

## 5. Monetization recommendation

**Recommend: honest one-time unlock ("Lingraph Pro"), no subscription, no ads.**

Why:
- Kana is a **finite, 1–3-week goal**. A subscription for something you finish in two weeks feels predatory, and reviews say so: Hourly Kana ("no free option", "$7.99 a month just to show me random words"), MochiKana, Skritter (praised alternative Ringotan "not predatory… no subscription fee").
- The free benchmark is strong (Kana by App to Learn: free, no IAP, 13.7k ratings; renshuu unlimited free), so a paywall that blocks the basics will be punished. Paywalls hit after 7–8 characters (Hiragana Quest, Luli) generate "SCAM / not free" reviews.
- Comparable one-time prices: Dr. Moku $4.99/script or $12.99 all Japanese; Hiragana Quest $8.99 both scripts; Write It! Full Unlock $6.99–$19.99; Luli All Lessons $17.99; MARU lifetime $19.99; MOJiKana Pro $3.99.

**Proposed split**
- **Free forever:** all 46 hiragana with the full loop (mnemonic, stroke animation, write + recognition, audio, SRS reviews), the widget, kind streaks. Users finish something real → good reviews.
- **Lingraph Pro — one-time, US $7.99** (launch price $5.99 for the first weeks is optional): all katakana, dakuten/handakuten & yōon for both scripts, confusable-pair drills, all quiz modes, word-reading packs, stats/heatmap, iCloud sync, future kana content. Family Sharing enabled.
- **Regional pricing:** use Apple's price equalisation, then consider lowering BR and LatAm one tier (purchasing power; BR/MX are where localized competition is weakest).
- **Paywall placement & copy:** state "Hiragana free · Katakana & more with a one-time unlock" on the store page, in onboarding, and on the locked rows (lock icon visible from day one, never a surprise). Show the paywall (a) when the user taps a katakana/extra row, (b) once after finishing all hiragana ("You can read hiragana! 🎉 Katakana next?"). No timers, no dark patterns, restore button visible.
- Optional later: **tip jar** consumables ("Buy the developer a matcha") for people who want to support beyond Pro.

## 6. ASO proposals

Limits: title 30, subtitle 30, keyword field 100 characters (comma-separated, no spaces; words in title/subtitle are already indexed, don't repeat them; singular forms are enough). Character counts below were checked with a script. "japonés/japonês" is left out of the keyword fields because it is already in the subtitle (Apple is generally reported to ignore diacritics in matching — verify).

### English (US) — primary
- **Title:** `Lingraph: Learn Kana` (20)
  - Alternative if more keyword weight is wanted: `Lingraph: Hiragana & Katakana` (29) — "hiragana" is the highest-volume term; consider an A/B with Product Page Optimization (only screenshots can be A/B tested; title changes need a release).
- **Subtitle:** `Write Hiragana & Katakana` (25)
- **Keywords (en-US):** `japanese,handwriting,alphabet,stroke,order,practice,quiz,flashcard,pencil,drill,nihongo,jlpt,romaji` (99)

### Spanish (Mexico — also indexed in US; and Spain)
- **Title:** `Lingraph: Hiragana y Katakana` (29)
- **Subtitle:** `Aprende a escribir japonés` (26)
- **Keywords (es-MX):** `kana,alfabeto,escritura,caligrafia,letras,silabario,trazos,orden,practica,quiz,principiante,anime,nihongo` (97)
- Spain (es-ES) can reuse the same set; swap `quiz` → `test`.

### Portuguese (Brazil)
- **Title:** `Lingraph: Hiragana e Katakana` (29)
- **Subtitle:** `Aprenda a escrever japonês` (26)
- **Keywords (pt-BR):** `kana,alfabeto,escrita,caligrafia,letras,silabario,tracos,ordem,treino,quiz,iniciante,anime,nihongo,jlpt` (98)

### ASO notes
- BR/LatAm: top results for "hiragana" are English-titled apps; only MARU has a localized title. "escrita japonesa", "escritura japonesa", "alfabeto japonés/japonês" return weak or irrelevant apps → realistic early ranking targets.
- US: "japanese handwriting" and "write japanese" are low/medium competition and match the app's core; "hiragana"/"katakana" are high competition but unavoidable.
- Localize screenshots' caption text (not just metadata) for pt-BR and es; it affects conversion more than ranking.
- Ask for a rating right after the user completes a row or finishes hiragana (SKStoreReviewController / `requestReview`), never after a failure.
- Store copy should lead with the three things reviewers complain competitors lack: **audio that works, hiragana free, no ads/no account**.
