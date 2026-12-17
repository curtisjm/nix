retire_current_root() {
    local stamp
    [[ ! -L "$top/root" ]]
    btrfs subvolume show "$top/root" >/dev/null
    if [[ ! -e "$top/root.next" ]]; then
        btrfs subvolume create "$top/root.next"
    fi
    [[ ! -L "$top/root.next" ]]
    btrfs subvolume show "$top/root.next" >/dev/null
    stamp="$(date +%s)-$(cat /proc/sys/kernel/random/uuid)"
    mv -T "$top/root" "$old/$stamp"
}

promote_staged_root() {
    [[ ! -L "$top/root.next" ]]
    btrfs subvolume show "$top/root.next" >/dev/null
    mv -T "$top/root.next" "$top/root"
}

old="${top:?}/old_roots"
[[ ! -L "$old" ]]
if [[ ! -d "$old" ]]; then mkdir -m 0700 "$old"; fi
if [[ -e "$top/root" ]]; then retire_current_root; fi
promote_staged_root
