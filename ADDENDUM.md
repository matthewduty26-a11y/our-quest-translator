# ADDENDUM — 3-language build (en + es + fr), Dec 19 2026

Matthew's decision after REPORT.md: **Free tier with Spanish + French
only.** This addendum records exactly what changed from the
nine-language package in REPORT.md §3. Nothing was created in Render
and nothing was uploaded — this is staging only.

## 1. deploy/Dockerfile — what changed

- `LT_LOAD_ONLY`: `en,es,fr,de,pt,ar,hi,zh,ja,ko` → **`en,es,fr`**
  (ENV line and the CMD's `--load-only` flag).
- Model-bake step: the language list in the Python snippet is now
  `'en,es,fr'`. The existing filter (both codes in the list) now selects
  exactly **4 Argos packages** — en→es (92 MB), es→en (302 MB),
  en→fr (79 MB), fr→en (79 MB) = **~552 MB baked**, down from 20
  packages / ~2.2 GB. Header/size comments updated to match.
- Unchanged: base image `libretranslate/libretranslate:v1.11.0`,
  `LT_THREADS=1`, `LT_UPDATE_MODELS=false`, `$PORT` binding, service
  behaviour otherwise.
- **Why it fits:** the measured memory ladder from REPORT.md §2 —
  123 MB idle → 335 MB after es → **400 MB after fr** — stays under
  the Free tier's 512 MB. (The third language, de, was the one that
  crossed the line at 574 MB; it is no longer loaded.)

## 2. deploy/render.yaml — what changed

- `LT_LOAD_ONLY` env var: → **`en,es,fr`**. Header comment notes the
  3-language build and the memory fit.
- Unchanged: service name **`our-quest-translator`**, runtime docker,
  **plan: free**, the other two env vars.

## 3. Git steps for the parent (repo this folder)

Suggested repo name: **`our-quest-translator`**. The repo root is this
`deploy/` folder (Dockerfile, render.yaml, ADDENDUM.md; REPORT.md can
ride along or stay in the workspace — Render only reads Dockerfile +
render.yaml).

```bash
cd ~/workspace/translator-selfhost-2026-12-19/deploy
git init
git add Dockerfile render.yaml ADDENDUM.md
git commit -m "Our Quest translator — LibreTranslate en/es/fr, Render Free"
git branch -M main
git remote add origin git@github.com:<account>/our-quest-translator.git
git push -u origin main
```

Then in the Render dashboard: New → Blueprint (reads render.yaml) or
New → Web Service → connect the repo. Confirm before creating:
**Runtime = Docker · Plan = Free · Name = our-quest-translator**.
Expected address: `https://our-quest-translator.onrender.com` —
confirm in the dashboard; if it differs, swap the one string named in
§4 below. First build is much shorter than the nine-language one
(~552 MB of models instead of ~2.2 GB), but still allow it time.

## 4. Staged app change — RE-CUT against the new engine home

The earlier `staged/index.html` is **VOID** — do not use it. The S1
speed split moved the translate engine out of index.html into an
external file, so the change was re-cut there:

- **Base:** `~/workspace/speed-pass-2026-12-19/upload-entry-s1js/assets/oq-inline-lang.js`
  — sha256 `8289c4ee8c6b3886b027198f875286ee90ea7acd0e02b61e2178f2be82bdc693`, 116,397 bytes.
- **Staged:** `~/workspace/translator-selfhost-2026-12-19/staged/oq-inline-lang.js`
  — sha256 `288156810be172ed559bbb48df4c52d4a7499368927f5aedca64b9a6a4ea9619`, 116,660 bytes (+263).
- **Diff (complete — 6 lines):** 4 lines added above the engine (a
  3-line comment + the constant
  `var OQ_TRANSLATE_URL = 'https://our-quest-translator.onrender.com/translate';`)
  and 1 line changed — the engine's fetch now uses `OQ_TRANSLATE_URL`
  instead of the literal `https://libretranslate.com/translate`.
  Nothing else differs; `node --check` passes; no occurrence of the
  old endpoint remains.
- **Untouched, verified in the staged file:** the `oqTrKeyV1` override
  slot (a stored key still adds `api_key` to the request body) and the
  graceful-failure message ("🌐 Translation isn't connected yet —
  showing the original words."). If the created service's real URL
  differs from the planned hostname, swap the one `OQ_TRANSLATE_URL`
  string before uploading.
- **Honest consequence of the 3-language build:** the app still offers
  its nine languages, and the built-in dictionary still covers the
  app's own strings in all nine. But free-text translation (posts and
  messages) will only succeed for **Spanish and French** targets —
  the server loads no other models, so other languages fall back to
  the graceful "isn't connected yet" message. That is the trade
  Matthew picked for $0.
