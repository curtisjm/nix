fail() {
  echo "$*" >&2
  exit 1
}

if (( $# > 1 )) || [[ $# == 1 && $1 != --verify ]]; then
  fail "Usage: roborev-enroll [--verify]"
fi

root=$(git rev-parse --show-toplevel)
cd "$root" || exit
if git config --get core.hooksPath >/dev/null; then
  fail "core.hooksPath is set. Automatic enrollment remains off. If supported, have the manager run 'roborev post-commit' once for this repository."
else
  status=$?
  [[ $status == 1 ]] || fail "Cannot check core.hooksPath (git exited $status). No hooks changed."
fi

common=$(git rev-parse --path-format=absolute --git-common-dir)
hooks=$common/hooks
hook=$(git rev-parse --path-format=absolute --git-path hooks/post-commit)
[[ ! -L $hooks && $hook == "$hooks/post-commit" ]] || fail "Refusing redirected hooks at $hook."

installed() {
  # shellcheck disable=SC2016 # Match the literal variable in the upstream script.
  [[ -f $hook && -x $hook && ! -L $hook ]] && grep -Fxq '"$ROBOREV" post-commit' "$hook"
}

if [[ ${1-} == --verify ]]; then
  installed || fail "No executable Roborev hook at $hook."
  head=$(git rev-parse --verify HEAD)
  roborev job list --json --all-branches | jq -er --arg head "$head" '
    map(select(.git_ref == $head and .source == "post_commit")) |
    if length != 1 then error("Expected one automatic review for HEAD, found \(length)")
    elif (.[0].status | IN("queued", "running", "done")) then
      "One automatic review for \($head) with \(.[0].agent) (\(.[0].status))."
    else error("Automatic review for HEAD is \(.[0].status)") end'
  exit
fi

if ! installed; then
  # init also installs companion hooks and can append to existing shell scripts.
  for name in post-commit post-rewrite pre-push; do
    path=$hooks/$name
    [[ ! -e $path && ! -L $path ]] || fail "Existing hook at $path. No hooks changed. Use 'roborev post-commit' once from your hook manager."
  done
  args=()
  if [[ $ROBOREV_MANAGED == true ]]; then
    args+=(--no-daemon)
  fi
  # Upstream prints "Ready" before a review has been queued.
  roborev init "${args[@]}" | grep -v '^Ready!'
  installed || fail "Expected an executable Roborev hook at $hook."
fi
echo "Hook present. Run 'roborev-enroll --verify' after the next eligible commit to confirm enrollment."
