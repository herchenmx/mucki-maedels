#!/bin/bash
# Flutter (Android + iOS) environment setup. Idempotent: safe to run on every container build.

# --- Issue tracking: every problem is collected and printed in a summary at the end ---
ISSUES=()
warn() { echo "⚠️  $*"; ISSUES+=("$*"); }
print_summary() {
  echo
  echo "=============== SETUP SUMMARY ==============="
  if [ "${#ISSUES[@]}" -eq 0 ]; then
    echo "✅ No issues."
  else
    echo "❌ ${#ISSUES[@]} issue(s):"
    for issue in "${ISSUES[@]}"; do echo "  • $issue"; done
  fi
  [ -n "$SECRET_WORD" ] && echo "🔑 Secret word in CLAUDE.md: $SECRET_WORD  (Claude should repeat this at session start)"
  echo "============================================="
}
trap print_summary EXIT

export BOT=true CI=true   # keeps flutter/dart quiet and non-interactive

# --- Tool check ---
for t in java git curl unzip gh; do
  command -v "$t" > /dev/null 2>&1 || warn "$t not found — parts of the setup/build will fail."
done

# --- Android SDK (Flutter's Gradle build needs it; skipped if already installed) ---
SDK=/opt/android-sdk
if [ ! -x "$SDK/cmdline-tools/latest/bin/sdkmanager" ]; then
  mkdir -p "$SDK/cmdline-tools"
  if ! curl -fsSL https://dl.google.com/android/repository/commandlinetools-linux-11076708_latest.zip -o /tmp/cmdline-tools.zip; then
    warn "Android cmdline-tools download failed — Android SDK not installed."
  elif ! unzip -q -o /tmp/cmdline-tools.zip -d "$SDK/cmdline-tools"; then
    warn "Android cmdline-tools unzip failed — Android SDK not installed."
  else
    rm -rf "$SDK/cmdline-tools/latest"
    mv "$SDK/cmdline-tools/cmdline-tools" "$SDK/cmdline-tools/latest" \
      || warn "Could not move cmdline-tools into place."
  fi
  rm -f /tmp/cmdline-tools.zip
fi
if [ -x "$SDK/cmdline-tools/latest/bin/sdkmanager" ]; then
  export PATH="$PATH:$SDK/cmdline-tools/latest/bin"
  yes | sdkmanager --licenses > /dev/null 2>&1 || warn "sdkmanager --licenses failed."
  sdkmanager "platform-tools" "platforms;android-35" "platforms;android-36" "build-tools;35.0.0" > /dev/null 2>&1 \
    || warn "sdkmanager failed to install platform-tools/platforms/build-tools."
fi
export ANDROID_HOME=$SDK ANDROID_SDK_ROOT=$SDK

# --- Flutter SDK (stable channel; CI uses the same channel) ---
FLUTTER_DIR=/opt/flutter
if [ ! -x "$FLUTTER_DIR/bin/flutter" ]; then
  git clone --depth 1 -b stable https://github.com/flutter/flutter.git "$FLUTTER_DIR" \
    || warn "Flutter SDK clone failed — nothing Flutter-related will work."
fi
if [ -x "$FLUTTER_DIR/bin/flutter" ]; then
  # Symlinks make flutter/dart available in every shell without touching PATH files.
  ln -sf "$FLUTTER_DIR/bin/flutter" /usr/local/bin/flutter
  ln -sf "$FLUTTER_DIR/bin/dart" /usr/local/bin/dart
  export PATH="$FLUTTER_DIR/bin:$PATH"
  flutter config --no-analytics > /dev/null 2>&1
  flutter config --android-sdk "$SDK" > /dev/null 2>&1
  yes | flutter doctor --android-licenses > /dev/null 2>&1 || warn "flutter doctor --android-licenses failed."
  flutter precache --android > /dev/null 2>&1 || warn "flutter precache --android failed (Android builds will download engine artifacts on first use)."
  echo "Flutter ready: $(flutter --version 2>/dev/null | head -1)"
else
  warn "flutter binary missing after install attempt."
fi

# --- Decode debug keystore from environment variable ---
if [ -n "$DEBUG_KEYSTORE_BASE64" ]; then
  mkdir -p ~/.android
  if printf '%s' "$DEBUG_KEYSTORE_BASE64" | base64 -d > ~/.android/debug.keystore; then
    echo "Debug keystore installed at ~/.android/debug.keystore"
  else
    warn "Could not decode DEBUG_KEYSTORE_BASE64 — keystore not installed."
  fi
else
  warn "DEBUG_KEYSTORE_BASE64 not set in environment — skipping keystore install."
fi

# --- Repo steps ---
REPO_DIR=$(find . -maxdepth 2 -mindepth 2 -name .git -printf '%h\n' 2>/dev/null | head -1)
[ -z "$REPO_DIR" ] && [ -d .git ] && REPO_DIR=.
if [ -z "$REPO_DIR" ]; then
  warn "No git repo found — skipped all repo steps (workflows, CLAUDE.md)."
  exit 0
fi
cd "$REPO_DIR" || exit 0

# Always start on main
if git checkout main; then
  git pull origin main || warn "git pull origin main failed (no git credentials during setup?) — local main may be behind origin."
else
  warn "git checkout main failed — setup is NOT running on main."
fi

COMMITS_MADE=0

# Detect repo visibility
REPO_SLUG=$(git remote get-url origin 2>/dev/null | sed 's|.*github.com[:/]\(.*\)\.git|\1|;s|.*github.com[:/]\(.*\)|\1|')
VIS_KNOWN="yes"
if ! IS_PRIVATE=$(gh api "repos/$REPO_SLUG" --jq '.private' 2>/dev/null); then
  IS_PRIVATE="true"; VIS_KNOWN="no"
  warn "Could not detect repo visibility via gh — assuming private. (This repo is meant to be PUBLIC: never commit secrets.)"
fi

# --- Secret-file hygiene: make sure nothing sensitive can be committed by accident ---
if [ -f pubspec.yaml ]; then
  for pat in 'android/local.properties' 'android/key.properties' 'x.jks' 'x.keystore' '.env'; do
    git check-ignore -q "$pat" || warn "'$pat' is NOT git-ignored — add it to .gitignore."
  done
fi
TRACKED_SECRETS=$(git ls-files | grep -E '\.(jks|keystore|p12|p8|mobileprovision)$|(^|/)(key|keystore)\.properties$|(^|/)\.env$|google-services\.json$|GoogleService-Info\.plist$')
[ -n "$TRACKED_SECRETS" ] && warn "Sensitive-looking file(s) are tracked in git: $(echo $TRACKED_SECRETS)"

# --- Check that a debug keystore is set as a GitHub Secret in this repo ---
KEYSTORE_SECRET_NAME=""
if SECRET_LIST=$(gh api --paginate "repos/$REPO_SLUG/actions/secrets" --jq '.secrets[].name' 2>/dev/null); then
  KEYSTORE_SECRET_NAME=$(echo "$SECRET_LIST" | grep -E '^DEBUG' | grep -i keystore | head -1)
  [ -z "$KEYSTORE_SECRET_NAME" ] && KEYSTORE_SECRET_NAME=$(echo "$SECRET_LIST" | grep -E '^DEBUG' | head -1)
  if [ -n "$KEYSTORE_SECRET_NAME" ]; then
    echo "✅ Debug keystore secret found in $REPO_SLUG: $KEYSTORE_SECRET_NAME"
  else
    warn "No GitHub Secret starting with DEBUG found in $REPO_SLUG."
    echo "    👉 Add your base64 debug keystore under: GitHub → $REPO_SLUG → Settings → Secrets and variables → Actions (e.g. DEBUG_KEYSTORE_BASE64)."
  fi
else
  warn "Could not list secrets for $REPO_SLUG (gh not authenticated / blocked) — can't verify the debug keystore secret. Check manually."
fi
KEYSTORE_SECRET_NAME=${KEYSTORE_SECRET_NAME:-DEBUG_KEYSTORE_BASE64}

# =====================================================================
# STEP 1 — GITHUB ACTIONS WORKFLOW (created only if missing, never overwritten)
#   One MANUAL workflow (workflow_dispatch only - Mac minutes are limited):
#     version  -> computes the version from the latest v* tag
#     android  -> signed release APK                   [ubuntu]
#     ios      -> UNSIGNED .ipa for sideloading        [macos]
#     release  -> GitHub Release vX.Y.Z with the APK/IPA attached (also creates the tag)
#   Tests are NOT repeated in CI: they run locally before every push.
#   Needs pubspec.yaml, so it is skipped until the Flutter project exists.
# =====================================================================
WF_DIR=".github/workflows"
WF_FILE="$WF_DIR/build.yml"
if [ ! -f pubspec.yaml ]; then
  echo "ℹ️  No pubspec.yaml yet — skipping CI workflow (it is created on the next setup run once the Flutter project exists)."
elif [ -f "$WF_FILE" ]; then
  echo "✅ Build workflow already exists: $WF_FILE (left untouched)"
else
  mkdir -p "$WF_DIR"
  echo "➕ Creating $WF_FILE"
  cat > "$WF_FILE" << 'WF'
# Generated by the Flutter environment setup script. Edit freely - it is never overwritten.
# MANUAL ONLY: run it from GitHub -> Actions -> Build -> Run workflow (keeps macOS minutes under control).
name: Build

on:
  workflow_dispatch:
    inputs:
      platforms:
        description: 'What to build'
        type: choice
        options: [both, android, ios]
        default: both
      tag:
        description: 'Explicit tag, e.g. v1.2.3 (overrides auto versioning)'
        required: false
        type: string
      notes:
        description: 'Release notes (default: the latest commit message)'
        required: false
        type: string
      force:
        description: 'Build even if only docs changed since the last release'
        type: boolean
        default: false

run-name: manually triggered (${{ inputs.platforms }})

concurrency:
  group: build
  cancel-in-progress: true

permissions:
  contents: write

jobs:
  version:
    runs-on: ubuntu-latest
    outputs:
      version: ${{ steps.v.outputs.version }}
      code: ${{ steps.v.outputs.code }}
    steps:
      - uses: actions/checkout@v4
        with:
          fetch-depth: 0
      - name: Refuse to build when only docs changed
        env:
          INPUT_TAG: ${{ inputs.tag }}
          FORCE: ${{ inputs.force }}
        run: |
          LAST=$(git tag --list 'v[0-9]*' --sort=-v:refname | head -1)
          if [ -n "$LAST" ] && [ "$FORCE" != "true" ] && [ -z "$INPUT_TAG" ]; then
            CHANGED=$(git diff --name-only "$LAST" HEAD | grep -vE '\.md$|^docs/' || true)
            if [ -z "$CHANGED" ]; then
              echo "::error::No code changes since $LAST - nothing to build (tick 'force' to override)"
              exit 1
            fi
          fi
      - name: Compute version
        id: v
        env:
          INPUT_TAG: ${{ inputs.tag }}
        run: |
          set -euo pipefail
          if [ -n "$INPUT_TAG" ]; then
            VERSION="${INPUT_TAG#v}"
          else
            LATEST=$(git tag --list 'v[0-9]*' --sort=-v:refname | head -1)
            LATEST=${LATEST:-v0.0.0}
            IFS=. read -r MAJ MIN PAT <<< "${LATEST#v}"
            PAT=${PAT%%[!0-9]*}
            SUBJECT=$(git log -1 --format=%s)
            BODY=$(git log -1 --format=%B)
            if echo "$SUBJECT" | grep -Eq '^[a-z]+(\([^)]*\))?!:' || echo "$BODY" | grep -q 'BREAKING CHANGE'; then
              MAJ=$((MAJ+1)); MIN=0; PAT=0
            elif echo "$SUBJECT" | grep -Eq '^feat(\([^)]*\))?:'; then
              MIN=$((MIN+1)); PAT=0
            else
              PAT=$((PAT+1))
            fi
            VERSION="$MAJ.$MIN.$PAT"
          fi
          if ! [[ "$VERSION" =~ ^([0-9]+)\.([0-9]+)\.([0-9]+)$ ]]; then
            echo "::error::Version '$VERSION' must look like MAJOR.MINOR.PATCH"
            exit 1
          fi
          # versionCode = MAJOR*10000 + MINOR*100 + PATCH (strictly increasing)
          CODE=$(( BASH_REMATCH[1] * 10000 + BASH_REMATCH[2] * 100 + BASH_REMATCH[3] ))
          echo "Version: $VERSION (build $CODE)"
          echo "version=$VERSION" >> "$GITHUB_OUTPUT"
          echo "code=$CODE" >> "$GITHUB_OUTPUT"

  android:
    needs: version
    if: ${{ inputs.platforms != 'ios' }}
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - uses: actions/setup-java@v4
        with:
          distribution: temurin
          java-version: '17'
      - uses: subosito/flutter-action@v2
        with:
          channel: stable
          cache: true
      - name: Install debug keystore
        env:
          KEYSTORE_B64: ${{ secrets.__KEYSTORE_SECRET__ }}
        run: |
          if [ -z "$KEYSTORE_B64" ]; then
            echo "::error::__KEYSTORE_SECRET__ secret is empty or missing - APKs would not be updatable"
            exit 1
          fi
          mkdir -p ~/.android
          printf '%s' "$KEYSTORE_B64" | base64 -d > ~/.android/debug.keystore
          keytool -list -keystore ~/.android/debug.keystore -storepass android -alias androiddebugkey
      - run: flutter pub get
      - name: Build release APK (signed with the debug keystore, for sideloading)
        run: flutter build apk --release --build-name=${{ needs.version.outputs.version }} --build-number=${{ needs.version.outputs.code }}
      - name: Verify APK is signed with the secret keystore
        run: |
          expected=$(keytool -list -keystore ~/.android/debug.keystore -storepass android -alias androiddebugkey \
            | grep -i 'SHA-256' | grep -oE '([0-9A-Fa-f]{2}:){31}[0-9A-Fa-f]{2}' | tr -d ':' | tr 'A-F' 'a-f')
          apksigner=$(ls -d "$ANDROID_SDK_ROOT"/build-tools/*/apksigner | sort -V | tail -1)
          actual=$("$apksigner" verify --print-certs build/app/outputs/flutter-apk/app-release.apk \
            | grep -i 'certificate SHA-256 digest' | head -1 | awk '{print $NF}' | tr 'A-F' 'a-f')
          echo "keystore cert SHA-256: $expected"
          echo "APK cert SHA-256:      $actual"
          if [ -z "$expected" ] || [ "$expected" != "$actual" ]; then
            echo "::error::APK is not signed with the __KEYSTORE_SECRET__ key"
            exit 1
          fi
      - name: Name the APK
        env:
          APP_NAME: ${{ github.event.repository.name }}
          VERSION: ${{ needs.version.outputs.version }}
        run: |
          mkdir -p dist
          cp build/app/outputs/flutter-apk/app-release.apk "dist/${APP_NAME}-v${VERSION}.apk"
      - uses: actions/upload-artifact@v4
        with:
          name: apk
          path: dist/*.apk
          if-no-files-found: error

  ios:
    needs: version
    if: ${{ inputs.platforms != 'android' }}
    runs-on: macos-latest
    steps:
      - uses: actions/checkout@v4
      - uses: subosito/flutter-action@v2
        with:
          channel: stable
          cache: true
      - run: flutter pub get
      - name: Build unsigned iOS app
        run: flutter build ios --release --no-codesign --build-name=${{ needs.version.outputs.version }} --build-number=${{ needs.version.outputs.code }}
      - name: Package unsigned IPA (re-signed on your device by AltStore/SideStore/Sideloadly)
        env:
          APP_NAME: ${{ github.event.repository.name }}
          VERSION: ${{ needs.version.outputs.version }}
        run: |
          mkdir -p dist/Payload
          cp -R build/ios/iphoneos/Runner.app dist/Payload/
          (cd dist && zip -qr "${APP_NAME}-v${VERSION}-unsigned.ipa" Payload && rm -rf Payload)
      - uses: actions/upload-artifact@v4
        with:
          name: ipa
          path: dist/*.ipa
          if-no-files-found: error

  release:
    needs: [version, android, ios]
    # Runs when every selected platform succeeded (a skipped platform is fine).
    if: ${{ !cancelled() && needs.version.result == 'success' && needs.android.result != 'failure' && needs.ios.result != 'failure' }}
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
        with:
          fetch-depth: 0
      - uses: actions/download-artifact@v4
        with:
          path: dist
          merge-multiple: true
      - name: Create GitHub Release
        env:
          GH_TOKEN: ${{ secrets.GITHUB_TOKEN }}
          VERSION: ${{ needs.version.outputs.version }}
          INPUT_NOTES: ${{ inputs.notes }}
        run: |
          BODY=$(git log -1 --format=%b)
          if [ -n "$INPUT_NOTES" ]; then
            printf '%s\n' "$INPUT_NOTES" > notes.md
          elif [ -n "$(echo "$BODY" | tr -d '[:space:]')" ]; then
            printf '%s\n' "$BODY" > notes.md
          else
            git log -1 --format=%s > notes.md
          fi
          ls -l dist
          gh release create "v${VERSION}" dist/* --target "$GITHUB_SHA" --title "v${VERSION}" --notes-file notes.md
WF
  sed -i "s/__KEYSTORE_SECRET__/$KEYSTORE_SECRET_NAME/g" "$WF_FILE"
  git add -A "$WF_DIR"
  # [skip ci]: a setup commit must not cause a spurious build/version bump.
  if git commit -q -m "ci: add manual Flutter build/release workflow (generated by Flutter environment setup) [skip ci]"; then
    COMMITS_MADE=$((COMMITS_MADE + 1))
  else
    warn "Failed to commit workflow."
  fi
fi

# =====================================================================
# STEP 2 — CLAUDE.md baseline (managed block) + secret word
# =====================================================================
if [ -f pubspec.yaml ]; then
  LOCAL_CMD="flutter pub get && flutter analyze && flutter test && flutter build apk --debug"
else
  LOCAL_CMD="flutter analyze && flutter test (once the Flutter project exists: flutter pub get first, then also flutter build apk --debug)"
fi
if [ "$IS_PRIVATE" = "true" ] && [ "$VIS_KNOWN" = "yes" ]; then
  PRIVACY_RULE="This repo is private."
else
  PRIVACY_RULE="**This repo is PUBLIC**: nothing sensitive may ever land in it. The build workflow still publishes a GitHub Release with the APK/IPA (the owner wants this)."
fi

BASELINE_BEGIN='<!-- BEGIN env-baseline (managed by setup script — edits here are overwritten) -->'
BASELINE_END='<!-- END env-baseline -->'
BLOCK_FILE=$(mktemp)
{
echo "$BASELINE_BEGIN"
cat << 'EOF'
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
1. Build and test locally: `__LOCAL_CMD__`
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
- __PRIVACY_RULE__
- Tests are not repeated in CI — they run locally before every push.
- The workflow is only generated if missing; once it exists, edit it freely.

## Versioning & signing
- Version is never hardcoded for CI builds: CI passes `--build-name` / `--build-number` (`MAJOR*10000 + MINOR*100 + PATCH`).
- Android APKs are signed with the `__KEYSTORE_SECRET__` key (the debug keystore, installed to `~/.android/debug.keystore`) so each one installs over the last. The Android release build type must therefore use the debug signing config. CI fails if the APK's certificate doesn't match the secret. Never rely on an auto-generated keystore.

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
At session start, verify this repo has a GitHub Secret whose name starts with `DEBUG` (the base64 debug keystore; currently `__KEYSTORE_SECRET__`).
If missing, tell the user immediately: "⚠️ No debug keystore secret (name starting with DEBUG) in this repo's GitHub Secrets — CI APKs can't be built/signed. Please add it under GitHub → Settings → Secrets and variables → Actions."
EOF
echo "$BASELINE_END"
} | sed -e "s|__LOCAL_CMD__|${LOCAL_CMD//&/\\&}|g" -e "s|__REPO_SLUG__|$REPO_SLUG|g" \
        -e "s|__KEYSTORE_SECRET__|$KEYSTORE_SECRET_NAME|g" -e "s|__PRIVACY_RULE__|${PRIVACY_RULE//&/\\&}|g" > "$BLOCK_FILE"

# --- Apply the block (never touches anything outside the markers) ---
NEW_FILE=$(mktemp)
APPLY="yes"
BEGIN_LN=$(grep -nF 'BEGIN env-baseline' CLAUDE.md 2>/dev/null | head -1 | cut -d: -f1)
END_LN=$(grep -nF 'END env-baseline' CLAUDE.md 2>/dev/null | head -1 | cut -d: -f1)
if [ ! -f CLAUDE.md ]; then
  cp "$BLOCK_FILE" "$NEW_FILE"; ACTION="created"
elif [ -n "$BEGIN_LN" ] && [ -n "$END_LN" ] && [ "$BEGIN_LN" -lt "$END_LN" ]; then
  awk -v blockfile="$BLOCK_FILE" '
    BEGIN { while ((getline line < blockfile) > 0) blk = blk line "\n" }
    index($0, "BEGIN env-baseline") { printf "%s", blk; skip = 1; next }
    index($0, "END env-baseline")   { skip = 0; next }
    !skip { print }
  ' CLAUDE.md > "$NEW_FILE"
  ACTION="updated"
elif [ -n "$BEGIN_LN$END_LN" ]; then
  APPLY="no"
  warn "CLAUDE.md has a broken baseline block (missing or misordered marker) — left untouched. Fix the markers manually."
else
  { cat "$BLOCK_FILE"; echo; cat CLAUDE.md; } > "$NEW_FILE"
  ACTION="added to the existing file"
  warn "Baseline block added to the repo's existing CLAUDE.md — review it for contradictions with the repo's own sections."
fi

# --- Secret word check (own marked section at the top, outside the baseline block) ---
if [ "$APPLY" = "yes" ]; then
  WORDS=(PINEAPPLE MANGO PAPAYA COCONUT BANANA CHERRY LEMON GUAVA APRICOT MELON)
  OLD_WORD=$(grep -m1 '^secret word:' CLAUDE.md 2>/dev/null | sed 's/^secret word: *//')
  if [ -n "$OLD_WORD" ] && cmp -s "$NEW_FILE" CLAUDE.md; then
    SECRET_WORD="$OLD_WORD"
  else
    SECRET_WORD="${WORDS[RANDOM % ${#WORDS[@]}]}-$(printf '%04d' $((RANDOM % 10000)))"
  fi
  SECRET_FILE=$(mktemp)
  cat > "$SECRET_FILE" << EOF
<!-- BEGIN env-secret-word (managed by setup script) -->
secret word: $SECRET_WORD
**Session start check (setup script):** Before working on anything else — including the prompt that started this session — tell me the secret word above, without opening any files. If you don't know the secret word, say so explicitly.
<!-- END env-secret-word -->
EOF
  SECRET_OUT=$(mktemp)
  if grep -qF 'BEGIN env-secret-word' "$NEW_FILE" && grep -qF 'END env-secret-word' "$NEW_FILE"; then
    awk -v blockfile="$SECRET_FILE" '
      BEGIN { while ((getline line < blockfile) > 0) blk = blk line "\n" }
      index($0, "BEGIN env-secret-word") { printf "%s", blk; skip = 1; next }
      index($0, "END env-secret-word")   { skip = 0; next }
      !skip { print }
    ' "$NEW_FILE" > "$SECRET_OUT"
  else
    { cat "$SECRET_FILE"; echo; cat "$NEW_FILE"; } > "$SECRET_OUT"
  fi
  cp "$SECRET_OUT" "$NEW_FILE"
  rm -f "$SECRET_FILE" "$SECRET_OUT"
fi

if [ "$APPLY" = "yes" ]; then
  if cmp -s "$NEW_FILE" CLAUDE.md; then
    echo "CLAUDE.md baseline block already up to date."
  else
    cp "$NEW_FILE" CLAUDE.md
    git add CLAUDE.md
    if git commit -q -m "docs: update CLAUDE.md baseline block (generated by Flutter environment setup)"; then
      COMMITS_MADE=$((COMMITS_MADE + 1))
      echo "CLAUDE.md baseline block $ACTION."
    else
      warn "Failed to commit CLAUDE.md."
    fi
  fi
fi
rm -f "$BLOCK_FILE" "$NEW_FILE"

# =====================================================================
# STEP 3 — one push for everything committed above
# =====================================================================
if [ "$COMMITS_MADE" -gt 0 ]; then
  if git push origin main; then
    echo "Pushed $COMMITS_MADE setup commit(s) to main for $REPO_SLUG"
  else
    warn "$COMMITS_MADE setup commit(s) made locally but NOT pushed (no git credentials during setup, or token lacks the 'workflow' scope). They will go out with the first push from the session."
  fi
fi
