# Investor Journey Assistant: Compliance-First Investor Onboarding

A white-label investing platform that a bank (via Zensar) can brand and deploy. It has three separate workspaces:

- **Investor**: learn, practise with demo money, then verify identity (FICA) and invest real money.
- **Analyst**: check business processes against POPIA and FICA, ask cited legal questions, review onboarding cases.
- **Admin**: users, bank rules, glossary, the legal library, public answers and the audit log.

This is a working prototype. Section 9 states plainly what is real and what is mocked.

## 1. Run it (Windows, macOS or Linux)

You need Python 3.10 or newer. No Node, no npm, no build step.

macOS or Linux:

```bash
cd investor-journey-assistant
bash run.sh
```

Windows (double-click `run.bat`, or in Command Prompt):

```bat
cd investor-journey-assistant
run.bat
```

Open **http://127.0.0.1:8000** (type the numbers, not `localhost`: on some Windows machines `localhost` tries IPv6 first and every request pauses for a second or two). The first run creates a virtual environment, installs FastAPI and Uvicorn, creates a SQLite database and seeds it.

Demo accounts (only seeded while `IJA_SEED_DEMO_USERS=1`, the default):

| Workspace | Email | Secret |
|---|---|---|
| Investor (already verified, with a linked test card and R25 000 real-account cash) | investor@demo.ija | PIN 246810 (duress PIN 135790) |
| Analyst | analyst@demo.ija | Analyst#2026 |
| Admin | admin@demo.ija | Admin#2026 |

Any new email with a 6 digit PIN creates a new, unverified investor account (combined sign-up and login). Use a new account to walk through verification. The Invest tab then shows a **Demo guide** with a Fill test details button, sample photos and the exact steps to pass, plus how to trigger a soft failure and a rejection.

**Sign-in trouble?** The error now shows attempts left, and there is a Show button on the PIN field. If you ever need a clean slate, stop the app, delete `backend/data/ija.db`, and start it again. Everything is re-seeded.

**AI features:** the in-app Guide and the Regenerate button on pros and cons use an LLM when `ANTHROPIC_API_KEY` is set (`export ANTHROPIC_API_KEY=...` before `./run.sh`). Without a key they still work from rules: the Guide gives scripted navigation help and Regenerate shows a different, equally factual selection of strengths and weaknesses.

Tests: `cd backend && python3 -m unittest tests.test_core` (no dependencies) and, after `pip install -r requirements.txt`, `python3 -m unittest tests.test_api`.

Environment variables: `IJA_DEMO_MODE` (1 shows demo controls), `IJA_SEED_DEMO_USERS`, `IJA_DB`, `ANTHROPIC_API_KEY` (optional, lets an LLM phrase retrieved answers), `IJA_LLM_MODEL`.

## 2. Decision: tech stack

**Chosen: Python (FastAPI) for the API and AI logic, plain JavaScript (ES modules) for the frontend, SQLite for storage.**

Why, for a prototype delivered as one ZIP:

- The AI parts (retrieval, scoring, NLP, later FinBERT and a vector database) are Python territory. A single Python service avoids a second runtime and a service-to-service hop.
- No build step and no `npm install`: the frontend is static files, so the ZIP runs with one command on any machine.
- One language for the API and the AI means the group can read and change all the logic.

What we gave up: Angular plus Spring Boot (Gundo) and React plus ASP.NET Core (Sino) are better for large teams and long-lived banking back offices. The boundaries here are clean (a JSON API under `/api`, UI in `frontend/`), so the UI can be replaced by React or Angular and the API can be put behind a .NET or Java gateway without touching the compliance logic. Recommended path to production: keep FastAPI as the AI and rules service, and put the bank-facing gateway in whichever stack the client's engineers run.

## 3. Decision: the community forum

**Implemented: no forum. A curated, AI-cited "Common questions" page, with a moderated suggestion box.**

Assessment of the FAIS risk:

- FAIS defines *advice* broadly: any recommendation, guidance or proposal of a financial nature about a financial product, by any means or medium. It does not require a contract or a fee.
- Topic boards about what to buy invite exactly that content. Even if peers write it, the bank hosts, curates and AI-moderates it, which can look like the bank furnishing or endorsing guidance. Only a licensed provider may do that (FAIS section 7).
- AI fact-checking cannot fix this. A post can be factually accurate and still be personalised advice, and a moderation model will make mistakes at volume. The reputational and regulatory downside falls on the bank.
- A forum also creates POPIA exposure (public posts reveal financial circumstances) and a pump-and-dump and scam recruiting surface.

Gundo's goal, learning from other people, is kept in a safe form: investors submit questions, analysts and admins answer them, and **no answer can be published without at least one citation to an active provision in the legal library**. When a provision changes, every answer citing it is automatically pulled from the public page until an admin re-approves it. This is a position for the group to confirm with the bank's compliance counsel. This README is not legal advice.

## 4. Feature map

| Requirement | Where |
|---|---|
| Minimalist UI, no emojis | `frontend/css/styles.css`. The layout stays black, white and soft grey. Colour is reserved for animation and interaction: confetti, gradient score rings, slider hover states, badges and scenario bars. Severity and status badges stay outline-only |
| Duress PIN | `auth.py` (sign_in, set_duress), `risk.py`, `services.transfer`. Duress login looks normal, transfers above R1 000 return "processing" but never move money and raise a critical audit event |
| Contextual AI security | `risk.py`: new device, impossible travel (country change within 6 hours), anonymising network. No typing-speed or behavioural biometrics |
| Combined sign-up and login | `POST /api/auth/continue` |
| FICA onboarding, selfie, soft failure | `fica.py`, `services.fica_submit`, `fica_manual`. A failed check never locks anyone out: it becomes a soft failure with a manual-upload path to an analyst |
| Progressive profiling | Explore, learn and simulate with only email and PIN. ID is requested on the Invest tab |
| Card validation | `fica.validate_card`: Luhn, network, length, expiry, mock BIN table. Only a token and last four digits are stored |
| Demo account | R100 000 default (bank-configurable), choose R10 000 to R500 000 or reset. Quizzes add R10 000 each, once |
| Gamified learning | Quizzes, Scam spotter, growth calculator (Learn tab) |
| Health score, radar, two pros and two cons | `market.health`. Three pillars, always exactly two and two, always truthful for the underlying numbers |
| Thematic baskets | `market.BASKETS`, bought in equal parts |
| Guardrails and RAG assistant | `rag.py`. Advice-seeking questions pivot to education, answers come only from the library, out-of-library questions are refused |
| Configurable bank profiles | `content.BANK_PROFILES`, `fica.checklist/evaluate`. Bank A needs a 3-month proof of address, Bank B does not |
| Is this legit? | `tools.scam_check` against a mock FSCA register |
| TFSA and growth simulator | `tools.growth`, plain maths with fees, tax and inflation, cap spill-over |
| Gap checker | `compliance.py`: per sentence and whole-process rules, severity, confidence, strict citation from the library, needs-human-review flag |
| Cited legal Q&A | `rag.legal_answer`. Cites Act and section, or refuses |
| Regulation change monitor | `services.upsert_doc` flags affected runs and public answers, and `rerun` shows what changed |
| Workspace separation | Server enforces roles on every route. Hash routes `#/investor`, `#/analyst`, `#/admin` |
| Admin dashboard | Users, bank rules (validated JSON), glossary, legal library with file upload, common questions, audit |
| Audit log | `audit.py`. AI queries, refusals, citations, analyst decisions, security events, hash-chained with a verify check |

## 5e. Version 5.1 changes

- **Address suggestions:** when a lookup is rate-limited the dropdown now shows the built-in South African list instead of going blank (`geo.py`, with a regression test in `tests/test_core.py`).
- **Stale-copy protection:** static files now send `Cache-Control: no-cache` and API replies `no-store` (`cachepolicy.py`), so the browser can no longer keep old JavaScript from a previous run. The footer shows `Build 5.1.0`; if the page and server builds differ, the page reloads once. `run.sh` / `run.bat` stop with a message if port 8000 is already used by an older copy.
- **Audit note:** all items in the v5 brief were re-checked against the code. The face match is computed in the browser and the server trusts the reported distance (`attested_by: client`); use the hosted KYC integration for production.

## 5d. Version 5 changes (see `docs/TESTING.md` for step-by-step tests)

- **Sign-in:** the button always resets and a clear inline error is shown on a wrong PIN; DNS checks run only when a new account is created (2 second limit, off by default); requests slower than 0.75 s are logged to the Terminal as `[slow]`; Windows launcher added.
- **Address lookup:** Geoapify (optional `IJA_GEOAPIFY_KEY`, free tier, no card) then Photon, then a built-in list of about 200 South African suburbs, main streets and four-digit postal codes (leading zeros kept, for example 0181). A certificate bundle (`certifi`) fixes the common "network error" on python.org installs of Python.
- **Face verification:** real on-device matching with face-api (128-number face embeddings and Euclidean distance). Only the result and file fingerprints reach the server. Camera problems are diagnosed with specific reasons and the photo upload fallback is always shown.
- **Proof of address:** pdf.js and Tesseract.js read the document in the browser (progress bar), and the server checks street, suburb, postal code, surname, PO Box and document age against the bank profile. A synthetic demo PDF or image can be downloaded.
- **Learning:** splash screen with a rotating tip, weekly quiz packs (ISO week rotation) with an archive, 10 micro-lessons, a 29-term glossary with Rand examples, and tap-or-hover definitions on underlined words across the investor app.
- **Help Centre:** searchable articles, an AI triage assistant with deep links, and tickets with reference numbers and a 24 hour service target, handled by analysts and admins.
- **Sessions:** list, sign out one or all other devices, inactivity timeout with a warning. A duress session cannot really sign anyone out.
- **Invest page:** same metric cards, portfolio chart and asset cards as the Simulator, with an unmistakable Live or Practice banner and in-app confirmation pop-ups instead of browser alerts.
- **Responsive design:** phone, tablet and desktop layouts, scrollable pill navigation, 44px touch targets, 16px inputs, scrollable tables, fluid modals and charts.

## 5c. Version 4 changes

- **Renamed** to Investor Journey Assistant everywhere users can see it (API title, page title, login hero, footer, run script). Internal names changed to match: environment variables now start with `IJA_`, the database is `data/ija.db`, and the demo logins end in `@demo.ija`.
- **Daily tip and inbox** instead of long lessons: one short tip a day on the dashboard, an Inbox sub-tab under Learn (read, unread, saved), 36 tips across basics, risk, costs, tax, safety, your rights and the app. Tips that cite the law are resolved against the legal library and are not delivered if the cited provision is retired. Quizzes never require reading anything first.
- **Stricter email rules and an email code step** for new accounts (codes are shown on screen in demo mode).
- **Real integrations that need no credit card:** Photon address suggestions through a server proxy, Nominatim address check, Didit Free KYC (hosted flow), Paystack card issuer lookup. All fall back to the mock when no key is set. Admin has a new Integrations tab showing what is live and what is simulated.
- **Research and production plan:** `docs/PRODUCTION_ARCHITECTURE.md`.

Settings added: `IJA_EMAIL_OTP`, `IJA_EMAIL_DNS`, `IJA_SMTP_HOST`, `IJA_SMTP_PORT`, `IJA_SMTP_USER`, `IJA_SMTP_PASSWORD`, `IJA_SMTP_FROM`, `IJA_CONTACT_EMAIL`, `IJA_PUBLIC_BASE_URL`, `IJA_GEO`, `IJA_DIDIT_API_KEY`, `IJA_DIDIT_WORKFLOW_ID`, `IJA_PAYSTACK_SECRET`.

To try Didit: create a free account at business.didit.me, create a KYC workflow, then run `IJA_DIDIT_API_KEY=... IJA_DIDIT_WORKFLOW_ID=... ./run.sh`. The Invest tab then sends new customers to Didit's hosted page and reads the result when they return.

## 5b. Advanced features (v3)

- **Strategic colour** (`styles.css`, `fx.js`): coloured confetti on quiz passes, badge unlocks and verification; gradient score rings (quiz result and AI Health Score, red-to-amber for weak, green-to-cyan for strong); sliders whose track and thumb shift hue as you drag and glow on hover. Reduced-motion settings switch the motion off.
- **Achievements** (`db.py` achievements table, `services.check_achievements`, dashboard): nine badges that unlock automatically and are logged in the audit trail. Diversifier needs at least R500 in each of 3 different sectors (demo or real account), Quiz Master needs every quiz passed, plus First Trade, Basket Builder, Scam Buster, Sharp Eye, Stress Tester, Verified Investor and Safe Hands. Locked badges show progress.
- **Test my portfolio** (`market.stress_test`, Simulator tab): six scenarios (High Inflation, Tech Boom, Market Recession, Commodity Boom, Weaker Rand, Interest Rate Cuts). Each holding gets a sector shock, adjusted for its volatility, debt, losses, dividend yield and growth, with a likely range and a plain-English reason per holding. With `ANTHROPIC_API_KEY` set, an LLM rewrites the explanation and the reply is discarded if it contains advice wording or changes the number of holdings.
- **Compliance framing for the scenario tester:** it is labelled an educational what-if, not a forecast. The shocks are illustrative sector sensitivities applied to sample data, not a trained model on real market history. A FAIS reviewer should confirm that wording before any real deployment. Every run is audited as `ai.scenario_test`.
- A technology company (Nexus Cloud Systems) and a Digital Future basket were added so the Tech Boom scenario and sector diversification are meaningful.

## 5a. Guide, regenerate and address lookup

- **Guide** (floating button on every investor page): tells the user what to do next in the app, with buttons that jump there. It never recommends investments, and advice-seeking questions pivot to education. Code: `backend/app/guide.py`.
- **Regenerate** on pros and cons: each press asks the AI again (when a key is set) using the same underlying numbers, and the reply is rejected if it is not exactly two pros and two cons or contains advice wording. Code: `llm.rewrite_insights`, `POST /api/inv/market/{symbol}/insights`.
- **Address suggestions** use OpenStreetMap Nominatim (no key, South Africa only, fine for demos). For production use Google Places Autocomplete: replace `attachAddress` in `frontend/js/investor.js` and add a billing-enabled key.
- **Verification failures** now show each failing check, why, and how to fix it. The form keeps what you entered.

## 5. Ideas added beyond the brief

- **Tamper-evident audit log** (hash chain) with a verification button.
- **Privacy by design**: biometric consent gate (POPIA s27), selfies are hashed and not stored, ID masked for analysts.
- **Fee preview** before every real order, driven by the bank profile.
- **Library-gated publishing**: nothing public goes live without a live citation.
- **Re-run diff** after a law change: new, resolved and citation-changed gaps.
- **Step-up authentication** for high-risk contexts, with limits by risk level.
- **Sentence-level hedging detection**: "may" and "where possible" lower confidence and force human review.
- Sample data is fictional companies, so nothing can be mistaken for a real quote.

## 6. Architecture

```
frontend/ (static ES modules)  ->  /api  ->  backend/app/
  app.js router, auth                         main.py       routes and role guards
  investor.js analyst.js admin.js             services.py   workflows (orders, FICA, gap runs)
                                              fica.py       ID, card, bank-rule engine
                                              rag.py        retrieval, guardrails
                                              compliance.py gap rules
                                              market.py     sample data, health score
                                              risk.py auth.py audit.py db.py
```

## 7. Demo script (10 minutes)

1. Sign in as the investor (already verified). Open the Guide and ask what to do next. Check the Tip of the day card and the Inbox. Take the Basics quiz (answers: B, B, A, B) to unlock demo cash. Try the Scam spotter and paste an offer into Is this legit.
2. Simulator: open a company, read the radar chart and pros and cons, place a practice order, buy a basket.
3. Assistant: ask "Should I buy Karoo Mining?" (pivot), then "How long are my documents kept?" (cited answer).
4. Create a second account with a new email, then Invest: start verification with the Demo guide. In Demo controls choose "Simulate an address mismatch" (Bank A) and see the soft failure, then upload documents for manual review.
5. Sign out, sign in as the analyst: approve the case in Review queue, then run the Gap checker on a sample process and record decisions.
6. As admin: switch the active bank to Bank B and note the changed checklist. Edit POPIA section 14 in the Legal library. Open Overview to see affected runs and answers. Open Audit log and run the chain check.
7. Duress: as the investor, sign in with 135790, then withdraw above R1 000. The UI says processing while the audit log shows a critical event.

## 8. Moving to production

- Replace the mock providers behind these seams: biometric match (`fica.match_face`, SmileID or AWS Rekognition with liveness), card existence (a zero-value authorisation through a payment processor), market data (`market.py`), FSCA register (`tools.scam_check`).
- Replace BM25 retrieval in `rag.py` with LangChain and a vector database (pgvector, Qdrant). The contract (`retrieve` returns passages with scores, answers must cite, refuse below a threshold) stays the same. `llm.py` already shows the grounded-answer pattern.
- Swap the lexicon in `market.sentiment` for FinBERT (`ProsusAI/finbert`).
- Replace the plain-language summaries in `content.LEGAL_DOCS` with the official gazetted text and have legal sign off, including the TFSA limits.
- Move SQLite to PostgreSQL, add TLS, a secrets manager, rate limiting at the edge, real session storage and device attestation, remove demo users and set `IJA_DEMO_MODE=0`.
- Commission a POPIA impact assessment and a penetration test. Confirm the Information Regulator position on automated decision making and biometrics.

## 9. What is real and what is mocked

Real: authentication with PBKDF2, lockout, sessions, role enforcement, ID number validation (format, date, Luhn), card validation, the bank-rule engine, trading and balances, the risk engine, duress handling, the gap checker rules, retrieval and refusal, regulation-change flagging, the audit chain.

Mocked: face matching (deterministic score, with demo overrides), card existence and issuer, market prices (smooth deterministic waves per company), news sentiment (word lexicon), the FSCA register, funding and withdrawal rails, and the legal texts (summaries). The gap checker is rules-based, so it will miss gaps that are phrased unusually. That is why every low-confidence finding is flagged for a person.

The frontend was written and syntax-checked but has not been exercised in a real browser by the author of this package, so expect to polish small UI issues during the first run.
