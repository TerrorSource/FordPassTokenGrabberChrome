#!/usr/bin/env bash
# ============================================================================
# commit-git.sh — zet de FordPass Token Grabber (Chrome-extensie) op GitHub
#
# Deze map is zelf de git-repo. Dit script commit en pusht de map, met een
# harde veiligheidscheck zodat er NOOIT credentials, tokens of rommel
# (.DS_Store, node_modules, *.pem/*.key, .env, .claude) meegaan.
#
# Gebruik:
#   ./commit-git.sh                    commit + push met standaard bericht
#   ./commit-git.sh "eigen bericht"    commit + push met eigen bericht
#   ./commit-git.sh -r                 push én maak een GitHub-release (vX.Y+1)
#                                      (vereist de gh CLI)
#
# Repo:  https://github.com/TerrorSource/FordPassTokenGrabberChrome
# Deploy: laad de map v2.0 als "unpacked extension" in Chrome
#         (chrome://extensions → Developer mode → Load unpacked), of
#         publiceer via de Chrome Web Store.
# ============================================================================
set -euo pipefail

# Draait in de map waar dit script staat (= de repo-root)
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
cd "$SCRIPT_DIR"

# ── Argumenten ──────────────────────────────────────────────────────────────
COMMIT_MSG=""
MAKE_RELEASE=0
for arg in "$@"; do
  case "$arg" in
    -r|--release) MAKE_RELEASE=1 ;;
    *)            COMMIT_MSG="$arg" ;;
  esac
done

# ── 1. Is dit een git-repo? ─────────────────────────────────────────────────
if [ ! -d .git ]; then
  echo "❌ Geen git-repo hier. Initialiseer eerst met:  git init && git branch -M main" >&2
  exit 1
fi

# ── 2. Zorg dat .gitignore de basis-uitsluitingen bevat ─────────────────────
IGNORE_ENTRIES=(".DS_Store" "node_modules/" "*.pem" "*.key" "*.p8" ".env" ".env.*" ".claude/" "*.log")
touch .gitignore
for entry in "${IGNORE_ENTRIES[@]}"; do
  if ! grep -qxF "$entry" .gitignore 2>/dev/null; then
    echo "$entry" >> .gitignore
    echo "🔒 Toegevoegd aan .gitignore: $entry"
  fi
done

# ── 3. Verwijder eerder per ongeluk getrackte rommel uit de index ───────────
for junk in .DS_Store; do
  if git ls-files --error-unmatch "$junk" >/dev/null 2>&1; then
    git rm -q --cached "$junk"
    echo "🧹 Uit git verwijderd (blijft lokaal staan): $junk"
  fi
done

echo "📂 Repo:  $SCRIPT_DIR"
echo ""

# ── 4. Alles stagen ─────────────────────────────────────────────────────────
git add -A

# ── 5. HARDE veiligheidscheck op wat er gecommit zou worden ─────────────────
LEAK=$(git diff --cached --name-only --diff-filter=d | grep -iE \
  '(^|/)\.DS_Store$|\.pem$|\.key$|\.p8$|(^|/)\.env|(^|/)\.claude/|node_modules/|(^|/)secrets?\.|token.*\.(txt|json)$|\.crx$|\.pem$' \
  || true)
if [ -n "$LEAK" ]; then
  echo "⛔ GESTOPT — deze bestanden horen NIET in de repo en zouden nu gecommit worden:" >&2
  echo "$LEAK" | sed 's/^/     /' >&2
  echo "   Controleer je .gitignore. Er is NIETS gecommit of gepusht." >&2
  exit 1
fi

# ── 6. Commit ───────────────────────────────────────────────────────────────
if git diff --cached --quiet; then
  echo "✓ Geen nieuwe wijzigingen om te committen."
else
  MSG="${COMMIT_MSG:-update $(date '+%Y-%m-%d %H:%M')}"
  echo "→ Committen: \"$MSG\""
  git commit -q -m "$MSG"
fi

# ── 7. Push (altijd — ook als er niks nieuws was, om achterstand in te lopen) ─
if ! git remote get-url origin >/dev/null 2>&1; then
  echo ""
  echo "⚠️  Nog geen 'origin' remote ingesteld. Voeg 'm eenmalig toe en push:" >&2
  echo "     git remote add origin git@github.com:TerrorSource/FordPassTokenGrabberChrome.git" >&2
  echo "     git push -u origin main" >&2
  exit 1
fi

BRANCH="$(git rev-parse --abbrev-ref HEAD)"
echo "→ Pushen naar origin/$BRANCH..."
git push -u origin "$BRANCH"
echo "✅ origin/$BRANCH is bijgewerkt."

# ── 8. Optioneel: GitHub-release met automatische versie (vX.Y → vX.Y+1) ─────
if [ "$MAKE_RELEASE" -eq 1 ]; then
  if ! command -v gh >/dev/null 2>&1; then
    echo "⚠️  gh CLI niet gevonden — release overgeslagen. (brew install gh && gh auth login)"
    exit 0
  fi
  # Laatste tag in de vorm vMAJOR.MINOR (bv. v2.0) → bump de MINOR
  LAST=$(git tag -l 'v*' | grep -E '^v[0-9]+\.[0-9]+$' | sort -t. -k1.2,1n -k2,2n | tail -1 || true)
  if [ -n "$LAST" ]; then
    MAJOR="${LAST#v}"; MAJOR="${MAJOR%%.*}"
    MINOR="${LAST##*.}"
    NEXT="v${MAJOR}.$(( MINOR + 1 ))"
  else
    NEXT="v2.1"
  fi
  echo "→ Release $NEXT aanmaken..."
  gh release create "$NEXT" --title "FordPass Token Grabber $NEXT" --generate-notes
  echo "✅ Release $NEXT aangemaakt."
fi

echo ""
echo "🖥  Daarna in Chrome:  chrome://extensions → Load unpacked → map v2.0"
