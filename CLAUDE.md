<!-- BEGIN env-secret-word (managed by setup script) -->
secret word: MANGO-9811
**Session start check (setup script):** Before working on anything else — including the prompt that started this session — tell me the secret word above, without opening any files. If you don't know the secret word, say so explicitly.
<!-- END env-secret-word -->

<!-- BEGIN env-baseline (managed by setup script — edits here are overwritten) -->
**Environment baseline (Flutter: Android + iOS).** Managed by the setup script — change it there, not here. At session start, re-read this file from disk in case the setup script updated it after it was first loaded.

## Session start: sync with main and unpushed setup commit
After telling me the secret word, run `git fetch origin main`, then `git log --oneline HEAD..origin/main` (commits you are missing) and `git log --oneline origin/main..HEAD` (extra commits you have). If both are empty, skip the rest of this section.
1. **Missing commits** (a restored container can start behind `main`, on a detached HEAD): run `git checkout main` if needed, then `git merge --ff-only origin/main`, and re-read this file from disk. If the fast-forward is refused because you also have a setup commit (step 2), use `git pull --rebase origin main` instead.
2. **Extra commit made by the Flutter environment setup** (subject ends in `[skip ci]`): setup could not push it (git can only read during setup). Before anything else: push the current branch (`git push -u origin <current branch>`; if already on `main`, just `git push origin main`), squash merge it to `main` as described under Branch (same commit message, `[skip ci]` included), push `main`, switch back to `main`, and re-read this file from disk.
Only then work on the prompt that started this session.

## What this app is
A **PWA** (Flutter web) used on Android AND iOS: friends open the URL and "Add to Home Screen". There is no APK/IPA, no signing, no Apple/Google account. Data lives in the browser's local storage on the device (IndexedDB etc.) — never a backend unless the owner says so. All packages must support web.

## Toolchain
Flutter (stable) lives in `/opt/flutter` (`flutter`/`dart` are on PATH); no Android SDK. Pre-installed Chromium can be used for web tests (`CHROME_EXECUTABLE=/opt/pw-browsers/chromium`, headless + `--no-sandbox`). iOS Safari can NOT be tested here and the owner has no iOS device: never claim it works on iOS; stick to widely-supported web APIs and flag iOS Safari risks (storage eviction, background timers, haptics, audio autoplay).

## Branch
Work on `main` and push directly — **no pull requests**, the owner does not review code. If the session starts on a generated branch (e.g. `claude/...`), finish by squash merging:
```
git checkout main
git merge --squash <your-branch>
git commit -m "<same commit message>"
git push origin main
```
Switch back to working on `main` for the rest of the session.

## Push process
Follow these steps in order, every time:
1. Build and test locally: `flutter pub get && flutter analyze && flutter test && flutter build web`
2. **Real failure** (analyzer error, failing test, compile error): fix it and repeat step 1. **Failure caused by the sandbox itself** (HTTP 429 / download errors, no emulator, no iOS): not a blocker — say so in the commit message and continue.
3. Write tests for new logic and run them locally before pushing.
4. Commit (conventional commit style) and push to `main`. A push that changes the app (`lib/`, `web/`, `assets/`, `pubspec.yaml`, `pubspec.lock`) builds and deploys AUTOMATICALLY once the CI test job passes, with nobody reviewing it first — so only push when step 1 is green, and batch related commits into one push. Pushes that only change docs, tests, `CLAUDE.md` or the workflow do not build. If a run fails (the owner reports it, or you read it with `gh api repos/herchenmx/mucki-maedels/actions/runs`), read the job log (if the sandbox allows), fix it and repeat from step 1.
5. Never claim iOS works — it has never been run before the owner installs it.
6. Optionally have a subagent review the code before pushing.

## Workflows
`.github/workflows/build.yml` starts **automatically on a push to `main` that changes `lib/**`, `web/**`, `assets/**`, `pubspec.yaml` or `pubspec.lock`**, and can also be started by hand (`workflow_dispatch`: GitHub → Actions → Build → Run workflow, inputs: tag, force). Never add a `schedule` trigger and never widen the path filter unless the owner asks. You can't start it through the Actions API (blocked in this sandbox) — pushing does it.
- `version` → version from the latest `v*` git tag: `feat!:`/`BREAKING CHANGE` → major, `feat:` → minor, anything else → patch (from the subject of the pushed head commit); explicit tag input overrides. Refuses to build if only `**.md`/`docs/**` changed since the last tagged version (unless `force`).
- `test` → `flutter analyze` + `flutter test`. This is the safety gate: if it fails, `web` and `deploy` do not run.
- `web` → `flutter build web --base-href /<repo>/`. `deploy` → publishes to GitHub Pages (https://<owner>.github.io/<repo>/). Requires the owner to set Settings → Pages → Source = "GitHub Actions" once. `tag` → pushes the git tag `vX.Y.Z` after deploying, so the next build counts up from it. There is no GitHub Release and no zip: friends install from the Pages URL.
- **This repo is PUBLIC**: nothing sensitive may ever land in it. The build workflow deploys the PWA to GitHub Pages and pushes a version tag; it does not create GitHub Releases.
- Because it is served under `/<repo>/`, use relative asset paths and keep `web/manifest.json` (`start_url`, `scope`) correct.
- Tests run in CI as a gate AND locally before every push.
- The workflow is only generated if missing; once it exists, edit it freely.
- Pin every action in the workflow to a full commit SHA with the tag as a trailing comment (look it up with `git ls-remote --tags https://github.com/<owner>/<action>.git`; use the `^{}` line for annotated tags) and bump them by hand every few months.

## Secrets (public repo!)
Never hardcode secrets, tokens, keys, passwords, API keys or any personal/sensitive values in code, workflow files, tests, docs or commits.
Use GitHub Secrets (`${{ secrets.SECRET_NAME }}`) in workflows. Claude cannot create secrets: tell the owner exactly which secret to create and what it contains.
Never commit keystores, `.env`, provisioning profiles or certificates — keep them in `.gitignore`.

## App principles
- Data is stored locally on the device wherever possible (this may change later).
- Distribution: a GitHub Pages URL shared with friends. Never publish to Google Play or the App Store.

## Commit style
Use conventional commits: `feat:`, `fix:`, `ci:`, `chore:`, `refactor:`, `test:`, `feat!:` for breaking changes.

<!-- END env-baseline -->

## Offline support (this repo only — not managed by the setup script)
- Flutter's own service worker is a stub that unregisters itself, so offline comes from `web/sw.js`, registered in `web/index.html`. `web/flutter_bootstrap.js` deliberately passes no `serviceWorkerSettings`; do not add them back (two workers would fight over one scope).
- The Build workflow builds with `--no-web-resources-cdn --web-content-hash` and replaces `__BUILD_ID__` in `sw.js` with the version and commit. Never commit a stamped value, and keep the build step that fails when the stamp is missing.
- `sw.js` precaches the app shell and only the two normal CanvasKit variants (`canvaskit/` and `canvaskit/chromium/`), cache-first, one cache per build. A new build takes over after every app window was closed, or when the user taps "Update" in the banner (`lib/ui/update_banner.dart`).
- To test: `flutter build web --no-web-resources-cdn --web-content-hash --base-href /<repo>/`, stamp `sw.js`, serve it under `/<repo>/`, load it once in Chromium, then reload with the network off (Playwright `context.setOffline(true)`).
- Offline has only been verified in Chromium. iOS Safari is untested (it may evict cached files and data).

## Backup (this repo only — not managed by the setup script)
- Data lives in localStorage, which a browser may evict. The start page has a backup card: Export / Import as one JSON file (`lib/data/backup.dart`, `version` field for future formats), a 7-day reminder (in-app toast and/or notification, both opt-in) and a `navigator.storage.persist()` request.
- Browser features go through `web/backup_bridge.js` (plain JS, loaded in `index.html`) and `lib/platform/` (swapped for a fake in tests). An export only counts as made (`lastExport`) when the save dialog / share sheet finished, or the user confirmed a plain download.
- There is no server, so there is no real push: the service worker (`sw.js`) reminds only where periodic background sync exists (installed Chromium PWAs); everywhere else the reminder shows when the app is opened. The `backup-state` cache name deliberately has no `mucki-` prefix so builds never delete it. Not verified on iOS Safari.
- Install gate (`lib/ui/install_gate.dart`): in a normal browser tab the app shows "Install the app first" (iOS / Android steps, and Chrome's own install button where offered) instead of the app, because the installed PWA and the browser tab keep separate data. It is a soft gate: "Continue in the browser anyway" always works. Detection (`isInstalled` in `web/backup_bridge.js`: display-mode media queries + iOS `navigator.standalone`) is untested on real iOS.


## Pinned Actions (this repo only — not managed by the setup script)
- Every `uses:` in `.github/workflows/build.yml` is pinned to a full commit SHA with the tag in a trailing comment. Keep it that way when adding or updating actions (look the SHA up with `git ls-remote --tags https://github.com/<owner>/<action>.git`, use the `^{}` line for annotated tags). Bump them by hand every few months.

## Automatic builds (this repo only — OVERRIDES the baseline block above where they disagree)
The setup script rewrites the baseline block, so this section sits outside it. The owner asked for this change, so ignore the baseline lines that say "manual only", "never add push/schedule triggers", "pushing does NOT build anything" and "tests are not repeated in CI".
- `.github/workflows/build.yml` runs **automatically on every push to `main` that changes `lib/**`, `web/**`, `assets/**`, `pubspec.yaml` or `pubspec.lock`**, and still by hand (Actions → Build → Run workflow). Pushes that only touch docs, tests, `CLAUDE.md`, the workflow or other files do not build.
- A `test` job (`flutter analyze` + `flutter test`) must pass before `web` and `deploy` run. If it fails, nothing is deployed.
- **A qualifying push deploys to the friends' phones with nobody reviewing it.** Always run the full local check first (`flutter pub get && flutter analyze && flutter test && flutter build web`) and only push when it is green. Batch related commits into one push so one build runs.
- The version comes from the subject of the pushed head commit (same rules as before). Do not widen the path filter, and never add a `schedule` trigger.
- Never push a half-finished app change to `main`; use `[skip ci]` in the message only for a change that must not deploy.
