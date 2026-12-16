#!/usr/bin/env bash
# Suite isolata per SPEC-038 RF-4 e RF-5 (T-038-03):
# - WORKTREE_SYMLINKS e WORKTREE_SYMLINKS_<repo> sicuri in cmd_worktree (prima di post-worktree.sh)
# - task.sh install-hooks --append idempotente su core.hooksPath esistente (es. .githooks)
# - Verifica guidata dei rami per-repo in cmd_claim / cmd_worktree (incluso avviso hotfix senza BRANCH_RELEASE_<repo>)
set -euo pipefail

HERE="$(cd "$(dirname "$0")/.." && pwd -P)"
T="$(cd "$(mktemp -d "${TMPDIR:-/tmp}/test-worktree-symlinks-and-hooks.XXXXXXXX")" && pwd -P)"
trap 'rm -rf "$T"' EXIT

RESULTS="$T/results.log"
: > "$RESULTS"
ok() { echo "OK" >> "$RESULTS"; echo "  ok   $*"; }
fail() { echo "FAIL" >> "$RESULTS"; echo "  FAIL $*"; }
assert_eq() {
  local label="$1" got="$2" exp="$3"
  if [ "$got" = "$exp" ]; then ok "$label"
  else fail "$label (atteso='$exp', ottenuto='$got')"; fi
}
assert_contains() {
  local label="$1" hay="$2" needle="$3"
  if printf '%s' "$hay" | grep -qF -- "$needle"; then ok "$label"
  else fail "$label (manca '$needle' in:\n$hay)"; fi
}
assert_not_contains() {
  local label="$1" hay="$2" needle="$3"
  if printf '%s' "$hay" | grep -qF -- "$needle"; then fail "$label (trovato inaspettatamente '$needle')"
  else ok "$label"; fi
}

export GIT_TERMINAL_PROMPT=0

mkrepo() {
  git init -q "$1"
  git -C "$1" symbolic-ref HEAD refs/heads/develop
  git -C "$1" config user.name "Test"
  git -C "$1" config user.email "test@example.invalid"
  git -C "$1" config commit.gpgsign false
  git -C "$1" commit -qm init --allow-empty
}

add_fm_line() {
  local file="$1" line="$2"
  awk -v line="$line" '/^---$/{if (++n==2) print line} {print}' "$file" > "$T/fm.md"
  mv "$T/fm.md" "$file"
}

echo "WORKTREE_SYMLINKS, check rami guidato e install-hooks --append (SPEC-038 RF-4/RF-5)"

# 0. Sintassi e allineamento scaffold
if bash -n "$HERE/tools/task.sh"; then
  ok "bash -n tools/task.sh"
else
  fail "bash -n tools/task.sh"
fi
if cmp -s "$HERE/tools/task.sh" "$HERE/scaffold/common/tools/task.sh"; then
  ok "tools/task.sh e scaffold/common/tools/task.sh identici"
else
  fail "tools/task.sh diverge da scaffold/common/tools/task.sh"
fi

# =====================================================================
# 1. WORKTREE_SYMLINKS (mono-repo), sicurezza percorsi e ordine con post-worktree.sh
# =====================================================================
MONO="$T/mono"
mkrepo "$MONO"
(
  cd "$MONO"
  bash "$HERE/install.sh" --local --agentic --ci none --spec-engine legacy "$MONO" >/dev/null 2>&1
  printf '\nORCHESTRATOR_ID=org@fixture\nHUMAN_ID=andrea@fixture\n' >> .taskflow
  sed -i.bak 's/^MAX_WORKERS=.*/MAX_WORKERS=4/' .taskflow && rm -f .taskflow.bak
  cat >> .taskflow <<'CFG'
WORKTREE_SYMLINKS="local.properties nested/secrets.env localdir/ missing.file ../escape /etc/passwd tracked.txt"
CFG
  cat > .gitignore <<'EOF'
local.properties
nested/
localdir/
EOF
  printf 'tracked-v1\n' > tracked.txt
  git add -A
  git commit -qm "init mono"

  # File e directory locali non versionati nel checkout principale
  printf 'sdk.dir=/opt/android-sdk\n' > local.properties
  mkdir -p nested localdir
  printf 'SECRET=42\n' > nested/secrets.env
  printf 'cached\n' > localdir/item.txt

  # Hook post-worktree che verifica che il symlink esista gia prima dell'hook
  mkdir -p tools/hooks.local
  cat > tools/hooks.local/post-worktree.sh <<'HOOK'
#!/usr/bin/env bash
if [ -L "$2/local.properties" ]; then
  printf 'symlink-before-hook\n' > "$2/hook-saw-symlink.txt"
else
  printf 'missing-before-hook\n' > "$2/hook-saw-symlink.txt"
fi
HOOK
  chmod +x tools/hooks.local/post-worktree.sh
  printf 'tools/hooks.local/\n' >> .git/info/exclude

  export TASKFLOW_ME="andrea@fixture"
  bash tools/task.sh new-spec "Symlink mono" >/dev/null
  bash tools/task.sh new-task SPEC-000 "Task mono" >/dev/null
  git add specs tasks
  git commit -qm "spec mono"
  bash tools/task.sh freeze SPEC-000 >/dev/null
  TASKFLOW_ME="dev/worker@fixture" bash tools/task.sh claim T-000-01 >/dev/null

  out="$(TASKFLOW_ME="dev/worker@fixture" bash tools/task.sh worktree T-000-01 "$T/wt-mono" 2>&1)"
  printf '%s\n' "$out" > "$T/mono-wt.out"
)

mono_out="$(cat "$T/mono-wt.out")"
assert_contains "mono: log info symlink local.properties" "$mono_out" "Symlink worktree: local.properties"
assert_contains "mono: avviso percorso .." "$mono_out" "../escape"
assert_contains "mono: avviso percorso assoluto" "$mono_out" "/etc/passwd"
assert_contains "mono: avviso file gia esistente non sovrascritto" "$mono_out" "Symlink worktree saltato (esiste già): tracked.txt"

if [ -L "$T/wt-mono/local.properties" ] && [ "$(cat "$T/wt-mono/local.properties")" = "sdk.dir=/opt/android-sdk" ]; then
  ok "mono: local.properties symlinkato al checkout principale"
else
  fail "mono: local.properties non symlinkato correttamente"
fi
if [ -L "$T/wt-mono/nested/secrets.env" ] && [ "$(cat "$T/wt-mono/nested/secrets.env")" = "SECRET=42" ]; then
  ok "mono: nested/secrets.env creato con directory padre e symlink"
else
  fail "mono: nested/secrets.env non symlinkato correttamente"
fi
if [ -L "$T/wt-mono/localdir" ] && [ "$(cat "$T/wt-mono/localdir/item.txt")" = "cached" ]; then
  ok "mono: directory localdir/ symlinkata correttamente"
else
  fail "mono: directory localdir non symlinkata correttamente"
fi
if [ ! -e "$T/wt-mono/missing.file" ] && [ ! -L "$T/wt-mono/missing.file" ]; then
  ok "mono: sorgente assente (missing.file) saltata senza symlink rotto"
else
  fail "mono: creato symlink inatteso per missing.file"
fi
if [ ! -L "$T/wt-mono/tracked.txt" ] && [ "$(cat "$T/wt-mono/tracked.txt")" = "tracked-v1" ]; then
  ok "mono: file gia esistente tracked.txt non sovrascritto"
else
  fail "mono: tracked.txt e stato sovrascritto"
fi
assert_eq "mono: symlink creati prima di post-worktree.sh" "$(cat "$T/wt-mono/hook-saw-symlink.txt" 2>/dev/null || true)" "symlink-before-hook"

# =====================================================================
# 2. Multi-repo hub: WORKTREE_SYMLINKS_<repo> + fallback + check rami guidato hotfix
# =====================================================================
HUB_DIR="$T/hub-case"
mkdir -p "$HUB_DIR"
AND="$HUB_DIR/android"
IOS="$HUB_DIR/ios"
HUB="$HUB_DIR/hub"

mkrepo "$AND"
(
  cd "$AND"
  printf 'local.properties\napp/google-services.json\nshared.env\n' > .gitignore
  git add .gitignore
  git commit -qm "android gitignore"
  git switch -qc release
  printf 'android-rel\n' > rel.txt
  git add rel.txt
  git commit -qm "android release"
  git switch -q develop
  # File locali non versionati in android
  printf 'sdk.dir=/opt/android\n' > local.properties
  mkdir -p app
  printf '{"project":"demo"}\n' > app/google-services.json
  printf 'SHARED=android\n' > shared.env
)

mkrepo "$IOS"
(
  cd "$IOS"
  printf 'shared.env\n' > .gitignore
  git add .gitignore
  git commit -qm "ios gitignore"
  git switch -qc hotfix-ios
  printf 'ios-hf\n' > hf.txt
  git add hf.txt
  git commit -qm "ios hotfix branch"
  git switch -q develop
  # File locale non versionato in ios (usa fallback WORKTREE_SYMLINKS)
  printf 'SHARED=ios\n' > shared.env
)

mkrepo "$HUB"
(
  cd "$HUB"
  export TASKFLOW_ME="dev/worker@mac"
  bash "$HERE/install.sh" --local --agentic --ci none --spec-engine legacy . >/dev/null
  sed -i.bak 's/^MAX_WORKERS=.*/MAX_WORKERS=5/' .taskflow && rm -f .taskflow.bak
  cat >> .taskflow <<'CFG'

REPOS="android=../android ios=../ios"
BASE_BRANCH_android=develop
FINISH_MODE_android=merge
BRANCH_DEV_android=develop
BRANCH_RELEASE_android=release
HOTFIX_MERGE_INTO_android="release, develop"
WORKTREE_SYMLINKS_android="local.properties app/google-services.json"

BASE_BRANCH_ios=develop
FINISH_MODE_ios=merge
BRANCH_DEV_ios=develop

WORKTREE_SYMLINKS="shared.env"
CFG
  git add -A
  git commit -qm "init hub"

  # Verifica che WORKTREE_SYMLINKS_<repo inesistente> venga segnalato da task.sh check
  cp .taskflow "$T/hub.taskflow.ok"
  printf '\nWORKTREE_SYMLINKS_ghost="foo"\n' >> .taskflow
  if bash tools/task.sh check > "$T/hub-ghost.out" 2>&1; then
    echo "UNEXPECTED_PASS" > "$T/hub-ghost.status"
  else
    echo "EXPECTED_FAIL" > "$T/hub-ghost.status"
  fi
  mv "$T/hub.taskflow.ok" .taskflow

  # Unica macro-specifica hotfix sull'hub con 3 task:
  # - T-000-01: android (ha BRANCH_RELEASE_android=release) -> nessun avviso
  # - T-000-02: ios (senza BRANCH_RELEASE_ios e senza base_branch:) -> avviso guidato
  # - T-000-03: ios (senza BRANCH_RELEASE_ios ma CON base_branch:/merge_into: espliciti) -> nessun avviso
  bash tools/task.sh new-spec "Hotfix un progetto multi-repo" --type hotfix >/dev/null
  bash tools/task.sh new-task SPEC-000 "Fix Android" >/dev/null
  bash tools/task.sh new-task SPEC-000 "Fix iOS senza release" >/dev/null
  bash tools/task.sh new-task SPEC-000 "Fix iOS con override" >/dev/null

  t_and=(tasks/SPEC-000/T-000-01-*.md)
  t_ios_warn=(tasks/SPEC-000/T-000-02-*.md)
  t_ios_ovr=(tasks/SPEC-000/T-000-03-*.md)
  add_fm_line "${t_and[0]}" 'repo: android'
  add_fm_line "${t_ios_warn[0]}" 'repo: ios'
  add_fm_line "${t_ios_ovr[0]}" 'repo: ios'
  add_fm_line "${t_ios_ovr[0]}" 'base_branch: hotfix-ios'
  add_fm_line "${t_ios_ovr[0]}" 'merge_into: hotfix-ios, develop'

  git add specs tasks
  git commit -qm "spec hotfix multi-repo"
  bash tools/task.sh check >/dev/null
  bash tools/task.sh freeze SPEC-000 >/dev/null

  bash tools/task.sh claim T-000-01 > "$T/claim-and.out" 2>&1
  bash tools/task.sh worktree T-000-01 "$T/wt-and" > "$T/wt-and.out" 2>&1

  bash tools/task.sh claim T-000-02 > "$T/claim-ios-warn.out" 2>&1
  bash tools/task.sh worktree T-000-02 "$T/wt-ios-warn" > "$T/wt-ios-warn.out" 2>&1

  bash tools/task.sh claim T-000-03 > "$T/claim-ios-ovr.out" 2>&1
  bash tools/task.sh worktree T-000-03 "$T/wt-ios-ovr" > "$T/wt-ios-ovr.out" 2>&1
)

assert_eq "hub: WORKTREE_SYMLINKS_ghost rifiutato da check" "$(cat "$T/hub-ghost.status")" "EXPECTED_FAIL"
assert_contains "hub: messaggio WORKTREE_SYMLINKS_ghost" "$(cat "$T/hub-ghost.out")" "WORKTREE_SYMLINKS_ghost: repo 'ghost' non dichiarato in REPOS"

# Symlink per-repo su android
if [ -L "$T/wt-and/local.properties" ] && [ "$(cat "$T/wt-and/local.properties")" = "sdk.dir=/opt/android" ]; then
  ok "hub android: WORKTREE_SYMLINKS_android crea symlink local.properties"
else
  fail "hub android: local.properties mancante o non symlink"
fi
if [ -L "$T/wt-and/app/google-services.json" ] && grep -Fq '"demo"' "$T/wt-and/app/google-services.json"; then
  ok "hub android: WORKTREE_SYMLINKS_android crea symlink nidificato app/google-services.json"
else
  fail "hub android: app/google-services.json mancante o non symlink"
fi
if [ ! -e "$T/wt-and/shared.env" ] && [ ! -L "$T/wt-and/shared.env" ]; then
  ok "hub android: WORKTREE_SYMLINKS_android prevale sul fallback WORKTREE_SYMLINKS"
else
  fail "hub android: shared.env non doveva essere creato quando WORKTREE_SYMLINKS_android e definito"
fi

# Fallback WORKTREE_SYMLINKS su ios
if [ -L "$T/wt-ios-warn/shared.env" ] && [ "$(cat "$T/wt-ios-warn/shared.env")" = "SHARED=ios" ]; then
  ok "hub ios: fallback a WORKTREE_SYMLINKS crea symlink shared.env"
else
  fail "hub ios: shared.env mancante o non symlink"
fi

# Verifica guidata rami per-repo su android (BRANCH_RELEASE_android configurato)
claim_and="$(cat "$T/claim-and.out")"
wt_and="$(cat "$T/wt-and.out")"
assert_contains "hub android claim: rami risolti" "$claim_and" "repo=android: base=release -> merge_into=release,develop"
assert_not_contains "hub android claim: nessun avviso BRANCH_RELEASE_android" "$claim_and" "BRANCH_RELEASE_android non è configurato"
assert_contains "hub android worktree: rami risolti" "$wt_and" "repo=android: base=release -> merge_into=release,develop"
assert_not_contains "hub android worktree: nessun avviso BRANCH_RELEASE_android" "$wt_and" "BRANCH_RELEASE_android non è configurato"

# Verifica guidata rami per-repo su ios senza BRANCH_RELEASE_ios (avviso guidato)
claim_ios_warn="$(cat "$T/claim-ios-warn.out")"
wt_ios_warn="$(cat "$T/wt-ios-warn.out")"
assert_contains "hub ios claim: rami risolti" "$claim_ios_warn" "repo=ios: base=develop -> merge_into=develop"
assert_contains "hub ios claim: avviso BRANCH_RELEASE_ios" "$claim_ios_warn" "BRANCH_RELEASE_ios"
assert_contains "hub ios claim: guida base_branch/merge_into" "$claim_ios_warn" "base_branch:"
assert_contains "hub ios worktree: rami risolti" "$wt_ios_warn" "repo=ios: base=develop -> merge_into=develop"
assert_contains "hub ios worktree: avviso BRANCH_RELEASE_ios" "$wt_ios_warn" "BRANCH_RELEASE_ios"
assert_contains "hub ios worktree: guida merge_into" "$wt_ios_warn" "merge_into:"

# Verifica guidata rami per-repo su ios con override esplicito base_branch/merge_into sul task (nessun avviso)
claim_ios_ovr="$(cat "$T/claim-ios-ovr.out")"
wt_ios_ovr="$(cat "$T/wt-ios-ovr.out")"
assert_contains "hub ios override claim: rami risolti" "$claim_ios_ovr" "repo=ios: base=hotfix-ios -> merge_into=hotfix-ios,develop"
assert_not_contains "hub ios override claim: nessun avviso" "$claim_ios_ovr" "BRANCH_RELEASE_ios non è configurato"
assert_contains "hub ios override worktree: rami risolti" "$wt_ios_ovr" "repo=ios: base=hotfix-ios -> merge_into=hotfix-ios,develop"
assert_not_contains "hub ios override worktree: nessun avviso" "$wt_ios_ovr" "BRANCH_RELEASE_ios non è configurato"

# =====================================================================
# 3. task.sh install-hooks --append (su .githooks esistente, idempotente, eseguibile)
# =====================================================================
HK="$T/hooks-repo"
mkrepo "$HK"
(
  cd "$HK"
  bash "$HERE/install.sh" --local --ci none "$HK" >/dev/null 2>&1
  git add -A
  git commit -qm "init hooks repo"

  mkdir -p .githooks
  # File pre-commit esistente intenzionalmente senza newline finale
  printf '#!/usr/bin/env bash\necho "custom-hook-ran" >> "%s/hook-trace.log"' "$T" > .githooks/pre-commit
  chmod -x .githooks/pre-commit
  git config core.hooksPath .githooks

  # 3a. Senza --append: non sovrascrive e suggerisce sia --append sia --force
  bash tools/task.sh install-hooks > "$T/hk-warn.out" 2>&1

  # 3b. Con --append: accoda la riga, rende eseguibile, conserva core.hooksPath=.githooks
  bash tools/task.sh install-hooks --append > "$T/hk-append1.out" 2>&1
  # 3c. Seconda invocazione --append: idempotente (nessuna duplicazione)
  bash tools/task.sh install-hooks --append > "$T/hk-append2.out" 2>&1
  git config --get core.hooksPath > "$T/hk-path-after-append.out"
  cp .githooks/pre-commit "$T/pre-commit-after-append"

  # 3d. Verifica esecuzione reale di entrambi gli hook via git commit
  printf 'ok\n' > hello.txt
  git add hello.txt
  git commit -qm "test combined pre-commit"

  # 3e. Verifica che il pre-commit accodato blocchi una spec non valida
  mkdir -p specs
  cat > specs/SPEC-999-rotta.md <<'SPEC'
---
id: SPEC-999
title: Rotta
status: stato-invalido
---
SPEC
  git add specs/SPEC-999-rotta.md
  if git commit -qm "should fail" > "$T/hk-blocked.out" 2>&1; then
    echo "UNEXPECTED_COMMIT" > "$T/hk-blocked.status"
  else
    echo "BLOCKED_OK" > "$T/hk-blocked.status"
  fi
  git reset -q HEAD specs/SPEC-999-rotta.md
  rm -f specs/SPEC-999-rotta.md

  # 3f. --append su directory hook esistente ma senza pre-commit: lo crea con shebang + riga
  rm -f .githooks/pre-commit
  bash tools/task.sh install-hooks --append > "$T/hk-new.out" 2>&1

  # 3g. --append su percorso assoluto in core.hooksPath
  mkdir -p "$T/abs-hooks"
  git config core.hooksPath "$T/abs-hooks"
  bash tools/task.sh install-hooks --append > "$T/hk-abs.out" 2>&1

  # 3h. --append e --force insieme: rifiutato
  if bash tools/task.sh install-hooks --append --force > "$T/hk-both.out" 2>&1; then
    echo "UNEXPECTED_PASS" > "$T/hk-both.status"
  else
    echo "REJECTED_OK" > "$T/hk-both.status"
  fi

  # 3i. --append su directory inesistente: errore chiaro
  git config core.hooksPath .missing-hooks
  if bash tools/task.sh install-hooks --append > "$T/hk-missing.out" 2>&1; then
    echo "UNEXPECTED_PASS" > "$T/hk-missing.status"
  else
    echo "REJECTED_OK" > "$T/hk-missing.status"
  fi
)

assert_contains "install-hooks senza flag: suggerisce --append" "$(cat "$T/hk-warn.out")" "install-hooks --append"
assert_contains "install-hooks senza flag: suggerisce --force" "$(cat "$T/hk-warn.out")" "install-hooks --force"
assert_contains "install-hooks --append #1: messaggio ok" "$(cat "$T/hk-append1.out")" "Hook accodato a .githooks/pre-commit"
assert_contains "install-hooks --append #2: messaggio idempotente" "$(cat "$T/hk-append2.out")" "Hook già collegato in .githooks/pre-commit"

assert_eq "install-hooks --append: core.hooksPath rimane .githooks" \
  "$(cat "$T/hk-path-after-append.out")" ".githooks"
assert_contains "install-hooks --append: contenuto pre-commit originale preservato" \
  "$(cat "$T/pre-commit-after-append")" "custom-hook-ran"
assert_eq "install-hooks --append: idempotente (1 riga tools/hooks/pre-commit)" \
  "$(grep -Fc 'bash tools/hooks/pre-commit || exit $?' "$T/pre-commit-after-append")" "1"
if [ -x "$HK/.githooks/pre-commit" ] && [ -x "$HK/tools/hooks/pre-commit" ]; then
  ok "install-hooks --append: pre-commit e tools/hooks/pre-commit eseguibili"
else
  fail "install-hooks --append: permessi eseguibili mancanti"
fi
assert_eq "install-hooks --append (file nuovo): inizia con shebang" \
  "$(head -n 1 "$HK/.githooks/pre-commit")" "#!/usr/bin/env bash"
assert_eq "install-hooks --append (file nuovo): contiene 1 riga tools/hooks/pre-commit" \
  "$(grep -Fc 'bash tools/hooks/pre-commit || exit $?' "$HK/.githooks/pre-commit")" "1"
assert_contains "install-hooks --append: hook originale eseguito al commit" \
  "$(cat "$T/hook-trace.log" 2>/dev/null || true)" "custom-hook-ran"
assert_eq "install-hooks --append: pre-commit accodato blocca spec invalida" \
  "$(cat "$T/hk-blocked.status")" "BLOCKED_OK"
if [ -x "$T/abs-hooks/pre-commit" ] && grep -Fq 'bash tools/hooks/pre-commit || exit $?' "$T/abs-hooks/pre-commit"; then
  ok "install-hooks --append: supporta core.hooksPath assoluto"
else
  fail "install-hooks --append: fallito su core.hooksPath assoluto"
fi
assert_eq "install-hooks --append --force: rifiutato" "$(cat "$T/hk-both.status")" "REJECTED_OK"
assert_eq "install-hooks --append su dir assente: rifiutato" "$(cat "$T/hk-missing.status")" "REJECTED_OK"

# Riepilogo
pass_n="$(grep -c '^OK$' "$RESULTS" || true)"
fail_n="$(grep -c '^FAIL$' "$RESULTS" || true)"
echo "Riepilogo: $pass_n ok, $fail_n falliti"
[ "$fail_n" = 0 ] || exit 1
