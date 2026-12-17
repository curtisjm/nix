set -euo pipefail
export HOME="$PWD/home" GIT_CONFIG_NOSYSTEM=1
export XDG_RUNTIME_DIR="$HOME/run" ROBOREV_DATA_DIR="$HOME/.roborev"
export ROBOREV_NO_AUTOSTART=1
umask 077
mkdir -p "$XDG_RUNTIME_DIR" "$ROBOREV_DATA_DIR" "$HOME/bin"
export PATH="$HOME/bin:$PATH"

grep -Fx 'daemon_managed = true' "$1"
grep -Fx 'server_addr = "127.0.0.1:7373"' "$1"
sed 's|^server_addr = .*|server_addr = "unix://"|' "$1" > "$ROBOREV_DATA_DIR/config.toml"

echo '{"schema_version":4,"summary":"No findings.","verdict":"pass","findings":[]}' > "$HOME/review"
echo 'web.enabled = false' >> "$ROBOREV_DATA_DIR/config.toml"
cat > "$HOME/bin/codex" <<'STUB'
#!/bin/sh
case "$*" in
  *--help*) echo --sandbox ;;
  *--json*) cat >/dev/null; jq -c '{type:"item.completed",item:{type:"agent_message",text:tojson}}' "$HOME/review" ;;
esac
STUB
cat > "$HOME/bin/claude" <<'STUB'
#!/bin/sh
jq -c '{type:"result",subtype:"success",result:tojson}' "$HOME/review"
STUB
chmod +x "$HOME"/bin/*

roborev daemon run > "$HOME/log" 2>&1 &
daemon=$!
cleanup() {
  status=$?
  kill "$daemon" 2>/dev/null || true
  wait "$daemon" || true
  if (( status != 0 )); then
    cat "$HOME/log"
  fi
}
trap cleanup EXIT
for _ in {1..100}; do
  [[ -S $XDG_RUNTIME_DIR/roborev/daemon.sock ]] && break
  sleep 0.1
done
test -S "$XDG_RUNTIME_DIR/roborev/daemon.sock"

git config --global user.name fixture
git config --global user.email fixture@example.invalid
commit() {
  echo "$1" >> file
  git add file
  git commit -qm "$1"
}
reject() {
  if roborev-enroll "$@" > "$HOME/output" 2>&1; then
    echo "Unexpected enrollment success"
    exit 1
  fi
  cat "$HOME/output"
}
review() {
  commit "$1"
  roborev-enroll --verify
  for _ in {1..100}; do
    jobs=$(roborev job list --json)
    if jq -e --arg sha "$(git rev-parse HEAD)" --arg agent "$2" --argjson count "$3" '
      length == $count and .[0].git_ref == $sha and .[0].agent == $agent and
      .[0].source == "post_commit" and .[0].status == "done"' <<<"$jobs" >/dev/null; then
      return
    fi
    sleep 0.1
  done
  echo "$jobs"
  exit 1
}

git init -q enrolled
git init -q other
cd enrolled
commit initial
printf '#!/bin/sh\necho ran >> "%s/pre-commit"\n' "$HOME" > .git/hooks/pre-commit
chmod +x .git/hooks/pre-commit
roborev-enroll
test ! -e .roborev.toml
reject --verify
roborev-enroll
review default codex 1
echo 'review_agent = "claude-code"' > .roborev.toml
roborev-enroll
review override claude-code 2
test "$(wc -l < "$HOME/pre-commit")" -eq 2

cd ../other
commit untouched
roborev job list --json | jq -e 'length == 0'
test ! -e .git/hooks/post-commit
printf '[broken\n' > "$HOME/broken"
GIT_CONFIG="$HOME/broken" reject
grep -F 'Cannot check core.hooksPath' "$HOME/output"
test ! -e .git/hooks/post-commit
for hook in post-commit post-rewrite pre-push; do
  ln -s missing ".git/hooks/$hook"
  reject
  test "$(readlink ".git/hooks/$hook")" = missing
  unlink ".git/hooks/$hook"
done

mkdir "$HOME/hooks"
printf '#!/bin/sh\necho ran >> "%s/managed"\n' "$HOME" > "$HOME/hooks/post-commit"
chmod +x "$HOME/hooks/post-commit"
cp "$HOME/hooks/post-commit" .git/hooks/post-commit
reject
cmp "$HOME/hooks/post-commit" .git/hooks/post-commit
test ! -e .git/hooks/pre-push
test ! -e .git/hooks/post-rewrite
unlink .git/hooks/post-commit

mv .git/hooks .git/saved-hooks
ln -s "$HOME/hooks" .git/hooks
reject
test ! -e "$HOME/hooks/pre-push"
unlink .git/hooks
mv .git/saved-hooks .git/hooks
git config --local core.hooksPath ""
reject
git config --local --unset core.hooksPath
git config --global core.hooksPath "$HOME/hooks"
reject
grep -F core.hooksPath "$HOME/output"
test "$(git config --get core.hooksPath)" = "$HOME/hooks"
commit managed
test "$(cat "$HOME/managed")" = ran
test ! -e .git/hooks/post-commit
roborev job list --json | jq -e 'length == 0'
roborev review --wait HEAD
roborev job list --json | jq -e 'length == 1 and .[0].status == "done" and .[0].agent == "codex"'
test ! -e .git/hooks/post-commit
git config --global --unset core.hooksPath
roborev-enroll
review independent codex 2
