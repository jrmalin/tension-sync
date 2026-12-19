#!/usr/bin/env bash
# Safe setup script for Tension Board -> GitHub CSV sync (public repo).
# Run with: bash setup.sh (wrapped in a function so errors won't close your terminal).

tension_sync_setup() {
  set -uo pipefail

  local REPO_NAME="${REPO_NAME:-tension-sync}"
  local VISIBILITY="${VISIBILITY:---public}"

  cleanup() {
    unset TENSION_PASSWORD 2>/dev/null || true
  }
  trap cleanup RETURN

  fail() {
    echo "ERROR: $*" >&2
    return 1
  }

  echo "=== Tension Board -> GitHub CSV Sync Setup ==="
  echo "Repo name:  ${REPO_NAME}"
  echo "Visibility: ${VISIBILITY#--}"
  echo ""
  echo "NOTE: With a public repo, tension.csv (including the 'comment' column)"
  echo "will be publicly visible. TENSION_USERNAME and TENSION_PASSWORD stay"
  echo "strictly in encrypted GitHub Secrets."
  echo ""

  for cmd in git gh; do
    if ! command -v "${cmd}" >/dev/null 2>&1; then
      fail "Required CLI '${cmd}' is not installed or not on PATH."
      return 1
    fi
  done

  if ! gh auth status >/dev/null 2>&1; then
    fail "GitHub CLI is not authenticated. Run 'gh auth login' first."
    return 1
  fi

  local GH_USER
  GH_USER="$(gh api user --jq '.login' 2>/dev/null || true)"
  if [[ -z "${GH_USER}" ]]; then
    fail "Could not determine GitHub username via 'gh api user'."
    return 1
  fi
  local FULL_REPO="${GH_USER}/${REPO_NAME}"

  # 1. Initialize git repo and commit files
  if [[ ! -d ".git" ]]; then
    echo "Initializing git repository..."
    git init -b main || { fail "git init failed."; return 1; }
  fi

  git add -A || { fail "git add failed."; return 1; }
  if ! git diff --cached --quiet; then
    git commit -m "Initial Tension Board CSV sync setup" \
      || { fail "git commit failed."; return 1; }
  else
    echo "No new changes to commit."
  fi

  # 2. Create public GitHub repo (or push if it already exists)
  if gh repo view "${FULL_REPO}" >/dev/null 2>&1; then
    echo "GitHub repository already exists: ${FULL_REPO}"
    if ! git remote get-url origin >/dev/null 2>&1; then
      git remote add origin "https://github.com/${FULL_REPO}.git" \
        || { fail "Failed to add git origin remote."; return 1; }
    fi
    git push -u origin main || { fail "git push failed."; return 1; }
  else
    echo "Creating GitHub repository (${VISIBILITY#--}): ${FULL_REPO}..."
    gh repo create "${FULL_REPO}" "${VISIBILITY}" --source=. --remote=origin --push \
      || { fail "Failed to create/push GitHub repo."; return 1; }
  fi

  # 3. Upload encrypted GitHub Secrets (TENSION_USERNAME & TENSION_PASSWORD only)
  echo ""
  local TENSION_USERNAME=""
  read -r -p "Tension Board username (leave blank to set later): " TENSION_USERNAME
  if [[ -n "${TENSION_USERNAME}" ]]; then
    printf '%s' "${TENSION_USERNAME}" | gh secret set TENSION_USERNAME --repo "${FULL_REPO}" \
      || { fail "Failed to set TENSION_USERNAME secret."; return 1; }

    local TENSION_PASSWORD=""
    read -r -s -p "Tension Board password (input hidden): " TENSION_PASSWORD
    echo ""
    if [[ -n "${TENSION_PASSWORD}" ]]; then
      printf '%s' "${TENSION_PASSWORD}" | gh secret set TENSION_PASSWORD --repo "${FULL_REPO}" \
        || { fail "Failed to set TENSION_PASSWORD secret."; return 1; }
      unset TENSION_PASSWORD
    else
      echo "Skipping TENSION_PASSWORD (empty input)."
    fi
  else
    echo "Skipping TENSION_USERNAME / TENSION_PASSWORD (set them later with 'gh secret set')."
  fi

  echo ""
  echo "=== Setup complete! ==="
  echo "Repo:        https://github.com/${FULL_REPO}"
  echo "Raw CSV URL: https://raw.githubusercontent.com/${FULL_REPO}/main/tension.csv"
  echo "Run your first sync with:"
  echo "  gh workflow run daily-sync.yml --repo ${FULL_REPO}"
}

tension_sync_setup "$@"
