#!/usr/bin/env bash
# ============================================================================
# commit-git.sh — zet de actuele AB-Manager in één keer op GitHub
#
# De AB-Manager-map is zelf de git-repo. Dit script commit en pusht de map,
# met een harde veiligheidscheck zodat er NOOIT credentials of klantdata
# (config/, *.pem, tokens, backups) meegaan — die zijn via .gitignore
# uitgesloten en worden hier nog eens extra geblokkeerd.
#
# Gebruik:
#   ./commit-git.sh                    commit + push met standaard bericht
#   ./commit-git.sh "eigen bericht"    commit + push met eigen bericht
#   ./commit-git.sh -r                 push én maak een GitHub-release (vN+1)
#                                      (vereist de gh CLI)
#
# Repo:   https://github.com/TerrorSource/AB-manager
# Server: git pull && docker compose up -d --build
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

# ── 2. Veiligheid: config/ MOET in .gitignore staan ─────────────────────────
if ! grep -qE '^[[:space:]]*config/' .gitignore 2>/dev/null; then
  echo "⛔ 'config/' staat niet in .gitignore — gestopt om te voorkomen dat credentials lekken." >&2
  exit 1
fi

echo "📂 Repo:  $SCRIPT_DIR"
echo ""

# ── 3. Alles stagen ─────────────────────────────────────────────────────────
git add -A

# ── 4. HARDE veiligheidscheck op wat er gecommit zou worden ─────────────────
LEAK=$(git diff --cached --name-only | grep -iE \
  '(^|/)config/|\.pem$|\.key$|\.p8$|(^|/)\.env|(^|/)users\.json|(^|/)settings\.json|(^|/)_Business|(^|/)_examples|(^|/)_md|(^|/)_oldversions|(^|/)\.claude/|node_modules/|ab-manager-backup_|tenant-export_' \
  || true)
if [ -n "$LEAK" ]; then
  echo "⛔ GESTOPT — deze bestanden horen NIET in de repo en zouden nu gecommit worden:" >&2
  echo "$LEAK" | sed 's/^/     /' >&2
  echo "   Controleer je .gitignore. Er is NIETS gecommit of gepusht." >&2
  exit 1
fi

# ── 5. Commit + push ────────────────────────────────────────────────────────
if git diff --cached --quiet; then
  echo "✓ Geen wijzigingen t.o.v. de laatste commit — niets te doen."
else
  MSG="${COMMIT_MSG:-update $(date '+%Y-%m-%d %H:%M')}"
  echo "→ Committen: \"$MSG\""
  git commit -q -m "$MSG"

  if ! git remote get-url origin >/dev/null 2>&1; then
    echo ""
    echo "⚠️  Nog geen 'origin' remote ingesteld. Voeg 'm eenmalig toe en push:" >&2
    echo "     git remote add origin git@github.com:<jouw-account>/ab-manager.git" >&2
    echo "     git push -u origin main" >&2
    exit 1
  fi

  BRANCH="$(git rev-parse --abbrev-ref HEAD)"
  echo "→ Pushen naar origin/$BRANCH…"
  git push origin "$BRANCH"
  echo "✅ Gepusht naar origin/$BRANCH."
fi

# ── 6. Optioneel: GitHub-release met automatische versie (vN+1) ─────────────
if [ "$MAKE_RELEASE" -eq 1 ]; then
  if ! command -v gh >/dev/null 2>&1; then
    echo "⚠️  gh CLI niet gevonden — release overgeslagen. (brew install gh && gh auth login)"
    exit 0
  fi
  LAST=$(git tag -l 'v*' | grep -E '^v[0-9]+$' | sed 's/^v//' | sort -n | tail -1 || true)
  NEXT="v$(( ${LAST:-0} + 1 ))"
  echo "→ Release $NEXT aanmaken…"
  gh release create "$NEXT" --title "AB-Manager $NEXT" --generate-notes
  echo "✅ Release $NEXT aangemaakt."
  echo "   (Wil je hierbij automatisch een Docker-image op ghcr.io bouwen? Dan is"
  echo "    een GitHub Actions-workflow nodig — laat het weten, dan zet ik die klaar.)"
fi

echo ""
echo "🖥  Daarna op je server:  git pull && docker compose up -d --build"
