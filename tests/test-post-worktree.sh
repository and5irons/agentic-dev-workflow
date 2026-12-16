#!/usr/bin/env bash
# T-017-04: hook locale facoltativo tools/hooks.local/post-worktree.sh dopo task.sh worktree.
set -euo pipefail

HERE="$(cd "$(dirname "$0")/.." && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

cmp "$HERE/tools/task.sh" "$HERE/scaffold/common/tools/task.sh"

P="$TMP/progetto"
git init -q "$P"
git -C "$P" symbolic-ref HEAD refs/heads/develop
cd "$P"
git config user.name prova
git config user.email prova@example.invalid
git config commit.gpgsign false
bash "$HERE/install.sh" --local --agentic --ci none --spec-engine legacy "$P" >/dev/null 2>&1
printf '\nORCHESTRATOR_ID=org@fixture\nHUMAN_ID=andrea@fixture\n' >> .taskflow
sed -i.bak 's/^MAX_WORKERS=.*/MAX_WORKERS=3/' .taskflow && rm -f .taskflow.bak
printf 'base\n' > app.txt
git add -A
git commit -qm init

worker() { TASKFLOW_ME=worker@fixture bash tools/task.sh "$@"; }
human() { TASKFLOW_ME=andrea@fixture bash tools/task.sh "$@"; }

worker new-spec "Hook" >/dev/null
for title in Uno Due Tre; do worker new-task SPEC-000 "$title" >/dev/null; done
git add specs tasks
git commit -qm spec
human freeze SPEC-000 >/dev/null
for id in T-000-01 T-000-02 T-000-03; do worker claim "$id" >/dev/null; done

fail() { echo "FAIL: $*" >&2; exit 1; }

# 1. Senza hook la worktree nasce come prima.
worker worktree T-000-01 "$TMP/wt1" >"$TMP/out1" 2>&1 || { cat "$TMP/out1" >&2; fail "worktree senza hook"; }
[ -d "$TMP/wt1" ] || fail "worktree senza hook non creata"
! grep -Fq 'post-worktree' "$TMP/out1" || fail "messaggio dell'hook senza hook"

# 2. L'hook riceve clone principale, worktree e id del task. Resta fuori da Git.
mkdir -p tools/hooks.local
cat > tools/hooks.local/post-worktree.sh <<'HOOK'
#!/usr/bin/env bash
printf '%s\n%s\n%s\n' "$1" "$2" "$TASKFLOW_TASK_ID" > "$2/hook.out"
printf 'sdk.dir=/opt/sdk\n' > "$2/local.properties"
HOOK
chmod +x tools/hooks.local/post-worktree.sh
printf 'tools/hooks.local/\n' >> .git/info/exclude
worker worktree T-000-02 "$TMP/wt2" >"$TMP/out2" 2>&1 || { cat "$TMP/out2" >&2; fail "worktree con hook"; }
main="$(cd "$P" && pwd -P)"
[ "$(sed -n 1p "$TMP/wt2/hook.out")" = "$main" ] || fail "primo argomento: $(sed -n 1p "$TMP/wt2/hook.out") invece di $main"
[ "$(cd "$(sed -n 2p "$TMP/wt2/hook.out")" && pwd -P)" = "$(cd "$TMP/wt2" && pwd -P)" ] || fail "secondo argomento non è la worktree"
[ "$(sed -n 3p "$TMP/wt2/hook.out")" = T-000-02 ] || fail "TASKFLOW_TASK_ID errato"
grep -Fxq 'sdk.dir=/opt/sdk' "$TMP/wt2/local.properties" || fail "file locale non preparato"

# 3. Un hook che fallisce fa fallire worktree con un messaggio che lo nomina.
printf '#!/usr/bin/env bash\nexit 7\n' > tools/hooks.local/post-worktree.sh
if worker worktree T-000-03 "$TMP/wt3" >"$TMP/out3" 2>&1; then fail "worktree doveva fallire con l'hook in errore"; fi
grep -Fq 'Hook post-worktree fallito (exit 7)' "$TMP/out3" || { cat "$TMP/out3" >&2; fail "messaggio dell'hook fallito"; }
grep -Fq 'tools/hooks.local/post-worktree.sh' "$TMP/out3" || fail "il messaggio non indica l'hook"

# 4. Un hook non eseguibile viene saltato con un avviso.
chmod -x tools/hooks.local/post-worktree.sh
git -C "$P" worktree remove --force "$TMP/wt3"
worker worktree T-000-03 "$TMP/wt3" >"$TMP/out4" 2>&1 || { cat "$TMP/out4" >&2; fail "worktree con hook non eseguibile"; }
grep -Fq 'non eseguibile' "$TMP/out4" || fail "avviso hook non eseguibile assente"

bash tools/task.sh check >/dev/null || fail "check"
echo "test-post-worktree: ok"
