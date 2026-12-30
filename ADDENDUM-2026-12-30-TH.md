# ADDENDUM — 2-language build (en + th), Dec 30 2026

Matthew's final decision (Dec 30, 2026, ~13:33 EST, live call):
*"Thailand it is."* Thai is the ONE added language. This addendum
records exactly what changed from the Dec 19 en/es/fr build
(ADDENDUM.md).

## 1. What changed

- **Dockerfile**
  - `LT_LOAD_ONLY`: `en,es,fr` → **`en,th`** (ENV line and the CMD's
    `--load-only` flag).
  - Model-bake step: the language list in the Python snippet is now
    `'en,th'`. The existing filter (both codes in the list) now
    selects exactly **2 Argos packages** — en→th and th→en — down
    from 4 packages in the es/fr build.
  - Header comments updated to the Dec 30 decision and measurements.
  - Unchanged: base image `libretranslate/libretranslate:v1.11.0`,
    `LT_THREADS=1`, `LT_UPDATE_MODELS=false`, `$PORT` binding, and
    the three Dec 19 deploy FIXes (venv python for the bake step,
    cleared ENTRYPOINT, no `--update-models` flag in CMD).
- **render.yaml**
  - `LT_LOAD_ONLY` env var: → **`en,th`**. Header comment updated.
  - Unchanged: service name **`our-quest-translator`**, runtime
    docker, **plan: free**, the other two env vars.

## 2. Why it fits (measured, Dec 30 2026 — not re-measured for this swap)

Same ladder method as Dec 19 / the fit tests (LibreTranslate 1.11.0,
single process, `--threads 1`, lazy load, RSS after each first use):

| Step | Cumulative RSS |
|---|---|
| Server idle | 126 MB |
| en→th | 307 MB |
| th→en (both directions warmed) | **407 MB** |

407 MB is under the 461 MB fit bar (512 MB cap minus 10% reserve)
with 105 MB to spare under the raw cap. The pairs Matthew considered
first did not fit: en,id,de measured 748 MB both directions and
en,id,th 565 MB — any TWO added languages overflow the free box.
Indonesian alone also fit (409 MB) but Thai is the one he picked.
Spanish and French come out with this build.

## 3. Site side (handled separately, not in this repo)

The language picker in `assets/oq-inline-lang.js` (Neocities) is
edited in the same swap: Thai added, Spanish and French removed from
the selectable list (all other entries untouched). A profile with es
or fr saved falls back to English — the file validates the saved code
against the picker list at boot (`n(s)||(s="en")`) and in its setter.
Free-text translation to es/fr after this deploy returns a server
error, which the app already renders as its graceful "Translation
isn't connected yet" fallback.

## 4. Post-deploy verification

1. `GET https://our-quest-translator.onrender.com/languages` → exactly
   **en** and **th**, nothing else.
2. `POST /translate` en→th: "The mall is open and everybody is
   welcome here." → real Thai (measured locally Dec 30:
   "ห้างเปิดต้อนรับทุกคนที่นี่." or close).
3. `POST /translate` th→en → real English back.
4. `POST /translate` en→es and en→fr → error (not loaded) — confirms
   Spanish and French are actually cut.
