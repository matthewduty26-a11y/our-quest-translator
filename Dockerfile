# Our Quest — self-hosted LibreTranslate (Route C)
# Base: official LibreTranslate image (AGPL-3.0, free/open source).
# Pinned to v1.11.0 — the exact version proven locally on Dec 19, 2026
# (see ../REPORT.md). Docker Hub also offers v1.11.0-cuda; we want the
# plain CPU one.
#
# 2-LANGUAGE BUILD (Matthew's decision, Dec 30 2026): English + Thai
# ONLY. This replaces the Dec 19 en/es/fr build. The Dec 30 measured
# ladder for en,th (LibreTranslate 1.11.0, --threads 1): 126 MB idle ->
# 307 MB after en->th -> 407 MB fully warmed both directions, which
# fits the Render Free tier's 512 MB. Spanish and French are cut;
# Indonesian and German were measured but not chosen (any pair of
# added languages overflows the box; Thai is the one Matthew picked).
# See ADDENDUM-2026-12-30-TH.md in this repo for the swap record.
FROM libretranslate/libretranslate:v1.11.0

# Only English + Thai.
ENV LT_LOAD_ONLY=en,th \
    LT_UPDATE_MODELS=false \
    LT_THREADS=1 \
    LT_HOST=0.0.0.0

# Bake the Argos models for those languages INTO the image.
# The filter below selects exactly 2 packages: en->th, th->en.
# Why bake: Render Free services have an ephemeral filesystem — anything
# downloaded at runtime is lost on every spin-down, and a cold start
# would re-download the models before answering. Baked in, the models
# are part of the image and are there the moment it boots.
# Runs as the app's own user so the packages land in that user's
# argos-translate folder, where the server looks for them.
# FIX (Dec 19, first Render deploy failed in 27s): the image keeps
# argostranslate inside its own virtualenv, so plain `python3` cannot
# import it (ModuleNotFoundError). The step below finds the venv that
# actually owns the argostranslate package and uses ITS python.
USER libretranslate
RUN set -e; \
    ARGOS_DIR=$(find / -type d -name argostranslate -path '*site-packages*' 2>/dev/null | head -1); \
    if [ -z "$ARGOS_DIR" ]; then echo 'argostranslate package not found in image' >&2; exit 1; fi; \
    VENV=$(echo "$ARGOS_DIR" | sed 's|/lib/python[^/]*/site-packages/.*||'); \
    echo "using venv: $VENV"; \
    "$VENV/bin/python" -c "\
import argostranslate.package as p; \
langs = 'en,th'.split(','); \
p.update_package_index(); \
pkgs = [x for x in p.get_available_packages() if x.from_code in langs and x.to_code in langs]; \
print('installing', len(pkgs), 'model packages'); \
[x.install() for x in pkgs]"

# Render injects $PORT (default 10000); LibreTranslate must bind it.
# Same venv caveat as above: prefer the venv's libretranslate binary.
# FIX 2 (Dec 19, second Render deploy failed at startup): the base image
# sets its own ENTRYPOINT (the libretranslate launcher), so the CMD array
# below was passed to libretranslate as ARGUMENTS ("unrecognized
# arguments: sh -c ...") and the server never started. Clearing the
# inherited entrypoint lets the shell CMD run as the container command.
ENTRYPOINT []
# FIX 3 (Dec 19, third deploy): the shell now runs and libretranslate
# starts, but "--update-models false" killed it — that option is an
# on/off flag that takes NO value, so "false" was read as an
# unrecognized argument. The LT_UPDATE_MODELS=false ENV above already
# carries the setting; the flag is simply dropped from the start line.
CMD ["sh", "-c", "LT=$(command -v libretranslate || echo /app/venv/bin/libretranslate); exec \"$LT\" --host 0.0.0.0 --port ${PORT:-5000} --load-only en,th --threads 1"]
