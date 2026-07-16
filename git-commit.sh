#!/usr/bin/env bash
#
# git-commit.sh — stage, commit and push the FordPass Token Grabber repo.
#
# This script lives in the repository ROOT ("Chrome - FordPass Token Grabber/")
# and the git repository is rooted right here. Version folders (v2.0, v3.0, ...)
# live as subfolders inside this one repo.
#
# It auto-detects the highest vX.Y folder and mentions it in the default commit
# message.
#
# Usage (run from anywhere):
#   ./git-commit.sh                 # default message with the latest version
#   ./git-commit.sh "Your message"  # custom commit message
#
# On first run it initialises the repo here and, if REMOTE_URL is set below (or
# passed as the 2nd argument), adds the remote and pushes.

set -euo pipefail

# ---- Config ----------------------------------------------------------------
REMOTE_URL="${2:-git@github.com:TerrorSource/FordPassTokenGrabberChrome.git}"
BRANCH="main"
# ---------------------------------------------------------------------------

# Repository root = the folder this script lives in.
REPO_DIR="$(cd "$(dirname "$0")" && pwd)"
cd "$REPO_DIR"

# Detect the highest version folder (vMAJOR.MINOR), sorted naturally.
LATEST_VERSION="$(
  find . -maxdepth 1 -type d -name 'v[0-9]*' -exec basename {} \; \
    | sort -V \
    | tail -n 1
)"

if [ -n "$LATEST_VERSION" ]; then
  DEFAULT_MSG="Update FordPass Token Grabber ($LATEST_VERSION)"
else
  DEFAULT_MSG="Update FordPass Token Grabber"
fi
MSG="${1:-$DEFAULT_MSG}"

# Initialise repo on first run.
if [ ! -d .git ]; then
  echo "==> Initialising git repository in: $REPO_DIR"
  git init
  git branch -M "$BRANCH"
fi

# Add the remote if it doesn't exist yet.
if ! git remote get-url origin >/dev/null 2>&1; then
  echo "==> Adding remote origin: $REMOTE_URL"
  git remote add origin "$REMOTE_URL"
fi

echo "==> Repo root       : $REPO_DIR"
echo "==> Latest version  : ${LATEST_VERSION:-<none found>}"
echo "==> Staging changes"
git add -A

if git diff --cached --quiet; then
  echo "==> Nothing to commit, working tree clean"
else
  echo "==> Committing: $MSG"
  git commit -m "$MSG"
fi

echo "==> Pushing to origin/$BRANCH"
git push -u origin "$BRANCH"

echo "==> Done"
