# Our Quest — self-hosted LibreTranslate (Route C)
# Base: official LibreTranslate image (AGPL-3.0, free/open source).
# Pinned to v1.11.0 — the exact version proven locally on Dec 19, 2026
# (see ../REPORT.md). Docker Hub also offers v1.11.0-cuda; we want the
# plain CPU one.
#
# 3-LANGUAGE BUILD (Matthew's decision, Dec 19 2026): English + Spanish +
# French ONLY. The nine-language build measured 1.26 GB of RAM in use —
# far past the Render Free tier's 512 MB. The en/es/fr ladder measured
# 123 MB idle -> 335 MB (es) -> 400 MB (fr), which fits under 512 MB.
# See ADDENDUM.md in this folder for exactly what changed.
FROM libretranslate/libretranslate:v1.11.0

# Only English + Spanish + French.
ENV LT_LOAD_ONLY=en,es,fr \
    LT_UPDATE_MODELS=false \
    LT_THREADS=1 \
    LT_HOST=0.0.0.0

# Bake the Argos models for those languages INTO the image.
# The filter below selects exactly 4 packages: en->es, es->en, en->fr,
# fr->en (~552 MB total, vs ~2.2 GB for the nine-language set).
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
langs = 'en,es,fr'.split(','); \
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
CMD ["sh", "-c", "LT=$(command -v libretranslate || echo /app/venv/bin/libretranslate); exec \"$LT\" --host 0.0.0.0 --port ${PORT:-5000} --load-only en,es,fr --threads 1"]
