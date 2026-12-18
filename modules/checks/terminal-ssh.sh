set -euo pipefail
# Connect ssh to sshd over pipes. The sandbox account normally has /noshell.
: "${NIX_BUILD_TOP:?run inside the Nix check}"
printf 'tester:x:%s:%s::%s:/bin/sh\n' "$UID" "$(id -g)" "$HOME" > passwd
ssh-keygen -q -t ed25519 -N '' -f host
ssh-keygen -q -t ed25519 -N '' -f client
mv client.pub "$HOME/"
echo "terminal $(cat host.pub)" > known
cat >sshd_config <<CONF
HostKey $PWD/host
AuthorizedKeysFile $HOME/client.pub
PasswordAuthentication no
UsePAM no
LogLevel ERROR
SetEnv PATH=$PATH TMUX_TMPDIR=$TMUX_TMPDIR
CONF
sshCmd=(ssh -tt -F /dev/null -o BatchMode=yes -i "$PWD/client" -o "UserKnownHostsFile=$PWD/known"
  -o "ProxyCommand=env NSS_WRAPPER_PASSWD=$PWD/passwd NSS_WRAPPER_GROUP=/etc/group LD_PRELOAD=$nss $(command -v sshd) -i -f $PWD/sshd_config"
  tester@terminal)
mkfifo keys
exec 3<>keys
connect() {
  "${sshCmd[@]}" "$1" <keys > screen &
  connection=$!
  for i in {1..100}; do
    if [[ $(tmux display-message -pt remote '#{session_attached}') == 1 ]]; then return; fi
    kill -0 "$connection" || { cat screen; exit 1; }
    sleep .05
  done
  exit 1
}
connect 'tmux new-session -s remote "printf remote; exec sleep 60"'
pane=$(tmux display-message -pt remote '#{pane_pid}')
for i in {1..100}; do
  tmux capture-pane -pt remote | grep -qx remote && break
  sleep .05
done
# Ctrl+Space, enter copy mode, select the line with vi keys, then yank.
printf '\000[0v$y' >&3
for i in {1..100}; do [[ $(tmux show-buffer) == remote ]] && break; sleep .05; done
echo "Over SSH: $(tmux show-buffer)"
test "$(tmux show-buffer)" = remote
printf '\000d' >&3
wait "$connection"
connect 'tmux attach -t remote'
test "$(tmux display-message -pt remote '#{pane_pid}')" = "$pane"
echo "Reconnected to pane $pane"
printf '\000d' >&3
wait "$connection"
tmux kill-session -t remote
