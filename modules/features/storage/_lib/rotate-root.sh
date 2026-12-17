# Stage the replacement first. If power failed between renames, finish the
# pending rotation without retiring another root or guessing at missing data.
old="${top:?}/old_roots"
[[ ! -L "$old" ]]
if [[ ! -d "$old" ]]; then mkdir -m 0700 "$old"; fi
if [[ -e "$top/root" ]]; then
    [[ ! -L "$top/root" ]]
    btrfs subvolume show "$top/root" >/dev/null
    if [[ ! -e "$top/root.next" ]]; then
        btrfs subvolume create "$top/root.next"
    fi
    stamp="$(date +%s)-$(cat /proc/sys/kernel/random/uuid)"
    mv -T "$top/root" "$old/$stamp"
fi
[[ ! -L "$top/root.next" ]]
btrfs subvolume show "$top/root.next" >/dev/null
mv -T "$top/root.next" "$top/root"
