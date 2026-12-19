# Tension Board Logbook Sync

Minimal daily sync from the Tension Board (via [BoardLib](https://github.com/lemeryfertitta/BoardLib)) straight into `tension.csv` in a **public** GitHub repository using GitHub Actions.

## Why Public?

- **Unlimited free GitHub Actions minutes** for public repositories.
- **Direct raw CSV access without auth** (so tools like Muse can fetch it directly):

  ```
  https://raw.githubusercontent.com/<YOUR_GITHUB_USER>/tension-sync/main/tension.csv
  ```

- **Only 2 secrets needed:** `TENSION_USERNAME` and `TENSION_PASSWORD`, stored strictly in encrypted GitHub Actions Secrets (never committed or echoed).

> **Privacy note:** Because the repo is public, everything written to `tension.csv` is publicly visible — including the `comment` column on your logged climbs. If you prefer to keep your logbook private, you can switch the repo visibility to private later (or pass `--private` when creating it via `gh repo create`).

## Files

- `.github/workflows/daily-sync.yml`: Runs daily at `12:17 UTC` (`5:17 AM MST` / `6:17 AM MDT`) plus manual runs (`workflow_dispatch`). Caches `tension.sqlite3` with `actions/cache@v4`, exports `tension.csv`, and commits/pushes only when `tension.csv` changes using the built-in `GITHUB_TOKEN` (`permissions: contents: write`).
- `.gitignore`: Ignores `*.sqlite3`, `.env`, `__pycache__/`, and `.venv/` (does **not** ignore `tension.csv`).
- `setup.sh`: Safe setup script that validates `git` and `gh`, creates the public `tension-sync` repo, pushes these files, and uploads `TENSION_USERNAME` and `TENSION_PASSWORD` via `gh secret set`.

## Quick Setup

Unpack this archive into `~/Git/tension-sync`, then run:

```bash
cd ~/Git/tension-sync
bash setup.sh
```

`setup.sh` will prompt for your Tension Board username and hidden password, upload them directly to GitHub Secrets, unset the password variable from memory, and print your raw `tension.csv` URL.

## Trigger Your First Sync

```bash
gh workflow run daily-sync.yml
```

Once the first run finishes (~1–2 minutes; subsequent cached runs take ~30–60 seconds), `tension.csv` will appear in the repo root and at your raw GitHub URL.
