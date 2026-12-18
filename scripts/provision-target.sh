#!/usr/bin/env bash
# Runs as root on the installer. The only stdout from keys/check is public.
set -euo pipefail
umask 077
action=$1 host=$2 disk=$3 root=$4
fail() { echo "$*" >&2; exit 1; }
[[ $(id -u) == 0 && $(uname -m) == x86_64 ]] || fail "Expected x86_64 root"
[[ $(lsblk -dnro TYPE "$disk") == disk ]] || fail "Not a whole disk"

if [[ $action == kexec ]]; then
    [[ $(cat /proc/sys/kernel/kexec_load_disabled) == 0 ]] || fail "Use the installer ISO"
    exit
fi

grep -Eq '^VARIANT_ID="?installer"?$' /etc/os-release || fail "Boot the NixOS installer"
stat /sys/firmware/efi >/dev/null || fail "Boot with UEFI"
for tool in age-keygen ssh-keygen sops; do
    command -v "$tool" >/dev/null || fail "Missing installer tool: $tool"
done

if [[ $action == format ]]; then
    lsblk -o NAME,SIZE,MODEL,SERIAL,FSTYPE,PARTLABEL,MOUNTPOINTS "$disk" >&2
    mounts=$(lsblk -nro MOUNTPOINTS "$disk")
    labels=$(lsblk -nro PARTLABEL "$disk")
    [[ -z $mounts && ! $labels =~ disk-(office-server|home-server|thinkpad)- ]] || fail "In use or already provisioned. Check resume"
    if [[ $host == office-server ]]; then
        types=$(lsblk -nro FSTYPE,PTTYPE "$disk" | tr -d '[:space:]')
        [[ -z $types ]] ||
            fail "Office requires a fresh blank virtual disk"
    fi
fi
if [[ $action == format || $action == resume ]]; then
    if findmnt -M "$root" >/dev/null; then fail "Already mounted. Check keys instead"; fi
    exit 0
fi

# Reject an incidental directory on the live system, foreign disks, and
# another Btrfs subvolume on the same device.
check_mount() {
    local path=$1 type=$2 expected=$3 fsroot=$4 source parents
    [[ $(realpath -e "$path") == "$path" ]] || fail "Unexpected path: $path"
    [[ $(findmnt -nr -M "$path" -o FSTYPE,FSROOT) == "$type $fsroot" ]] ||
        fail "Wrong mount: $path"
    source=$(findmnt -nr -M "$path" --nofsroot -o SOURCE)
    expected=$(realpath -e "$expected")
    [[ -n $expected && $(realpath -e "$source") == "$expected" ]] || fail "Wrong source: $path"
    parents=$(lsblk -snrpo NAME,TYPE "$source" | awk '$2 == "disk" {print $1}')
    [[ -n $parents && $parents == "$(realpath -e "$disk")" ]] || fail "Wrong disk: $path"
}
label=/dev/disk/by-partlabel/disk-$host
check_mount "$root/boot" vfat "$label-ESP" /
if [[ $host == thinkpad ]]; then
    check_mount "$root" btrfs /dev/thinkpad/system /root
    check_mount "$root/nix" btrfs /dev/thinkpad/system /nix
    check_mount "$root/persist" btrfs /dev/thinkpad/system /persist
else
    [[ $(findmnt -nr -M "$root" -o FSTYPE) == tmpfs ]] || fail "Wrong root"
    check_mount "$root/nix" ext4 "$label-nix" /
    check_mount "$root/persist" ext4 "$label-persist" /
fi

ssh=$root/persist/etc/ssh/ssh_host_ed25519_key
age=$root/persist/var/lib/sops-nix/key.txt
for key in "$ssh" "$age"; do
    [[ $(realpath -m "$key") == "$key" && ! -L $key ]] || fail "Unexpected key path"
    if [[ $action == keys && ! -e $key ]]; then
        dir=$(dirname "$key")
        mkdir -p "$dir"
        # Link a complete private file without replacing a concurrent writer.
        tmp=$(mktemp -d "$dir/.enroll.XXXXXXXX")
        trap 'rm -rf "$tmp"' EXIT
        if [[ $key == "$ssh" ]]; then
            ssh-keygen -q -t ed25519 -N '' -C '' -f "$tmp/key"
        else
            age-keygen -pq -o "$tmp/key" 2>/dev/null
        fi
        ln -T "$tmp/key" "$key"
        rm -rf "$tmp"
        trap - EXIT
    fi
    [[ -s $key && -f $key && $(stat -c %u:%a "$key") == 0:600 ]] ||
        fail "Missing or unsafe persistent key: $key"
done

case "$action" in
    keys|check)
        public=$(ssh-keygen -y -P '' -f "$ssh")
        recipient=$(age-keygen -y "$age")
        [[ $public == "ssh-ed25519 "* && $recipient =~ ^age1pq1[a-z0-9]+$ ]] ||
            fail "Expected Ed25519 and hybrid age"
        ssh-keygen -lf - -E sha256 <<<"$public" | awk '{print $2}'
        echo "$recipient"
        ;;
    password|decrypt)
        # No fallback to the installer's identities, no plaintext on stdout.
        decrypt() {
            env -i PATH="$PATH" HOME=/var/empty SOPS_AGE_KEY_FILE="$age" \
                sops decrypt --input-type yaml --output-type json "$@" 2>/dev/null
        }
        if [[ $action == password ]]; then
            hash=$(decrypt --extract '["curtis-password-hash"]') || fail "Password decryption failed"
            [[ $hash =~ ^\$(y|6|2[aby])\$.+\$.+ ]] || fail "Expected a password hash"
        else
            decrypt >/dev/null || fail "Decryption failed"
        fi
        ;;
    *) fail "Unknown installer action" ;;
esac
