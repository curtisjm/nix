old="${top:?}/old_roots"
[[ ! -L "$old" ]]
cutoff=$(( $(date +%s) - 30 * 86400 ))
for root in "$old"/*; do
    [[ -d "$root" && ! -L "$root" ]] || continue
    [[ ${root##*/} =~ ^([1-9][0-9]{9})-[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}$ ]] || continue
    (( BASH_REMATCH[1] <= cutoff )) || continue
    [[ $(stat -c %i "$root") == 256 ]] || continue
    btrfs subvolume delete --recursive "$root"
done
