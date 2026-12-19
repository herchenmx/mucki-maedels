<!-- BEGIN env-secret-word (managed by setup script) -->
secret word: PAPAYA-0493
**Session start check (setup script):** Before working on anything else — including the prompt that started this session — tell me the secret word above, without opening any files. If you don't know the secret word, say so explicitly.
<!-- END env-secret-word -->

<!-- BEGIN env-baseline (managed by setup script — edits here are overwritten) -->
**Environment baseline (Flutter: Android + iOS).** Managed by the setup script — change it there, not here. At session start, re-read this file from disk in case the setup script updated it after it was first loaded.

## Toolchain
Flutter (stable) lives in `/opt/flutter` (`flutter`/`dart` are on PATH), Android SDK in `/opt/android-sdk`. iOS can NOT be built or run in this sandbox (needs macOS) — it is only built by CI, as an unsigned IPA. Never claim iOS was tested.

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
1. Build and test locally: `flutter analyze && flutter test (once the Flutter project exists: flutter pub get first, then also flutter build apk --debug)`
2. **Real failure** (analyzer error, failing test, compile error): fix it and repeat step 1. **Failure caused by the sandbox itself** (HTTP 429 / download errors, no emulator, no iOS): not a blocker — say so in the commit message and continue.
3. Write tests for new logic and run them locally before pushing.
4. Commit (conventional commit style) and push to `main`. Pushing does NOT build anything: the owner runs the Build workflow manually. After a manual run, if the owner reports a failure, read the job log (if the sandbox allows), fix it and repeat from step 1.
5. Never claim iOS works — it has never been run before the owner installs it.
6. Optionally have a subagent review the code before pushing.

## Workflows
`.github/workflows/build.yml` is **manual only** (`workflow_dispatch`) — never add push/schedule triggers (macOS minutes are limited). The owner starts it from GitHub → Actions → Build → Run workflow (inputs: platforms, tag, notes, force). Do not trigger it yourself unless asked; you can't (Actions API is blocked in this sandbox).
- `version` → version from the latest `v*` git tag: `feat!:`/`BREAKING CHANGE` → major, `feat:` → minor, anything else → patch; explicit tag input overrides. Refuses to build if only `**.md`/`docs/**` changed since the last release (unless `force`).
- `android` (ubuntu) → signed release APK. `ios` (macos) → UNSIGNED `.ipa`, sideloaded via AltStore/SideStore/Sideloadly.
- `release` → GitHub Release `vX.Y.Z` with the built files attached (notes: input, else commit body, else commit subject).
- **This repo is PUBLIC**: nothing sensitive may ever land in it. The build workflow still publishes a GitHub Release with the APK/IPA (the owner wants this).
- Tests are not repeated in CI — they run locally before every push.
- The workflow is only generated if missing; once it exists, edit it freely.

## Versioning & signing
- Version is never hardcoded for CI builds: CI passes `--build-name` / `--build-number` (`MAJOR*10000 + MINOR*100 + PATCH`).
- Android APKs are signed with the `DEBUG_KEYSTORE_BASE64` key (the debug keystore, installed to `~/.android/debug.keystore`) so each one installs over the last. The Android release build type must therefore use the debug signing config. CI fails if the APK's certificate doesn't match the secret. Never rely on an auto-generated keystore.

## Secrets (public repo!)
Never hardcode secrets, tokens, keys, passwords, API keys or any personal/sensitive values in code, workflow files, tests, docs or commits.
Use GitHub Secrets (`${{ secrets.SECRET_NAME }}`) in workflows. Claude cannot create secrets: tell the owner exactly which secret to create and what it contains.
Never commit keystores (`*.jks`, `*.keystore`), `key.properties`, `local.properties`, `.env`, provisioning profiles or certificates — keep them in `.gitignore`.

## App principles
- Data is stored locally on the device wherever possible (this may change later).
- Distribution: sideloaded only, for the owner and friends. Never publish to Google Play or the App Store.

## Commit style
Use conventional commits: `feat:`, `fix:`, `ci:`, `chore:`, `refactor:`, `test:`, `feat!:` for breaking changes.

## GitHub Secrets check
At session start, verify this repo has a GitHub Secret whose name starts with `DEBUG` (the base64 debug keystore; currently `DEBUG_KEYSTORE_BASE64`).
If missing, tell the user immediately: "⚠️ No debug keystore secret (name starting with DEBUG) in this repo's GitHub Secrets — CI APKs can't be built/signed. Please add it under GitHub → Settings → Secrets and variables → Actions."
<!-- END env-baseline -->
