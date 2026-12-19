import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

source = Path(__file__).resolve().parents[1]
disk = "/dev/disk/by-id/virtio-disposable"
ip = "192.0.2.15"
host = "office-server"
marker = "$y$j9T$synthetic$disposable"
revision = "a" * 40


def tool(*args, data=None):
    return subprocess.run(args, env=env, input=data, capture_output=True, check=True).stdout


def stub(name, script):
    path = bin_dir / name
    path.write_text(f"#!{bash}\nset -eu\n{script}\n")
    path.chmod(0o700)


def provision(stage, *extra, machine=host, reject=False, **settings):
    log.write_text("")
    args = [sys.executable, "scripts/provision.py", machine, stage, "--disk", disk]
    if machine != "thinkpad":
        args.extend(["--address", ip, "--installer", installer])
    result = subprocess.run(
        args + list(extra),
        check=False,
        env=env | settings,
        capture_output=True,
        input=f"{stage} {machine} {disk}\n".encode(),
    )
    events = log.read_text()
    assert marker.encode() not in result.stdout + result.stderr
    assert b"PRIVATE KEY" not in result.stdout + result.stderr
    assert b"AGE-SECRET-" not in result.stdout + result.stderr
    if bool(result.returncode) != reject:
        raise AssertionError((stage, result.returncode, events, result.stderr.decode()[:950]))
    if reject:
        assert "install,reboot" not in events and "nixos-install" not in events
    return result.stdout.decode(), events


with tempfile.TemporaryDirectory() as tmp:
    root = Path(tmp)
    os.chdir(root)
    bin_dir = root / "bin"
    bin_dir.mkdir()
    log = root / "events"
    bash = shutil.which("bash")
    env = {
        "HOME": tmp,
        "TMPDIR": tmp,
        "PATH": str(bin_dir),
        "DISK": disk,
        "IP": ip,
        "REV": revision,
        "REAL_BASH": bash,
    }
    for name in [
        "age",
        "age-inspect",
        "age-keygen",
        "sops",
        "ssh-keygen",
        "awk",
        "dirname",
        "env",
        "ln",
        "mkdir",
        "mktemp",
        "rm",
        "tr",
    ]:
        (bin_dir / name).symlink_to(shutil.which(name))
    shutil.copy(source / "flake.lock", "flake.lock")
    Path("scripts").mkdir()
    for name in ("scan-credentials.py", "provision.py", "provision-target.sh"):
        shutil.copy(source / "scripts" / name, Path("scripts") / name)

    stub(
        "git",
        r"""
case "$1" in
    status) echo "${DIRTY:-}" ;;
    rev-parse) echo "$REV" ;;
    ls-tree)
        [[ $3 == "$REV" ]]
        for file in .sops.yaml secrets/*.yaml secrets/hosts/*.yaml; do
            if [[ -f $file ]]; then printf '100644 blob %s\t%s\0' "$file" "$file"; fi
        done ;;
    cat-file) while IFS= read -r line; do echo "$line"; done <"$3" ;;
    *) exit 1 ;;
esac
""",
    )
    stub(
        "nix",
        r"""
if [[ $1 == --extra-experimental-features ]]; then
    [[ $3 == shell && $4 == github:NixOS/nixpkgs/*#age && $5 == *#sops && $6 == -c ]]
    shift 6
    exec "$@"
fi
[[ $* == *"?rev=$REV#"* ]]
case "$1" in
    eval)
        if [[ $* == *openssh.enable ]]; then echo "${ENABLED:-true}"
        elif [[ $* == *.nix.settings.substituters ]]; then echo "https://cache.example.org https://cache.nixos.org"
        elif [[ $* == *.nix.settings.trusted-public-keys ]]; then echo "key1 key2"
        elif [[ ${MISSING:-} ]]; then exit 1
        else echo "$DISK"; fi ;;
    run)
        [[ $3 == *'#provision-installer' && -s $FLEET_KNOWN_HOSTS ]]
        echo "$*" >>events ;;
    build)
        [[ $* == *'.system.build.mountScript' ]] && echo "$PATH/mount-only" || exit 1 ;;
    *) exit 1 ;;
esac
""",
    )
    stub("mount-only", "echo mount-only >>events")
    stub(
        "nixos-install",
        r"""
[[ $1 == --option && $2 == extra-substituters && $3 == "https://cache.example.org https://cache.nixos.org" ]]
[[ $4 == --option && $5 == extra-trusted-public-keys && $6 == "key1 key2" ]]
[[ $* == *"?rev=$REV#thinkpad" ]]
echo nixos-install >>events
""",
    )
    tool("ssh-keygen", "-q", "-t", "ed25519", "-N", "", "-C", "", "-f", "installer")
    installer = tool("ssh-keygen", "-lf", "installer.pub").decode().split()[1]
    stub(
        "ssh-keyscan",
        r"""
echo scan >>events
[[ " $* " == *" -q "* ]] || echo "# $IP:22 SSH-2.0-OpenSSH"
read -r algo pub <installer.pub
echo "$IP $algo $pub"
""",
    )
    stub(
        "ssh",
        r"""
[[ $* == *"StrictHostKeyChecking=yes"* && $* == *"UserKnownHostsFile=$FLEET_KNOWN_HOSTS"* ]]
[[ $* == *"root@$IP"* && -s $FLEET_KNOWN_HOSTS ]]
echo ssh >>events
exec "$REAL_BASH" -c "${!#}"
""",
    )
    stub(
        "bash",
        r"""
[[ $# == 7 && $7 == /mnt && $6 == "$DISK" ]]
export HOST=$5
exec "$REAL_BASH" -c "$2" "$3" "$4" "$5" "$6" "$HOME/mnt"
""",
    )
    stub("id", "echo 0")
    stub("uname", "echo x86_64")
    stub("grep", "[[ $3 == /etc/os-release && ! ${NOT_INSTALLER:-} ]]")
    stub("cat", "[[ $1 == /proc/sys/kernel/kexec_load_disabled ]]; echo 0")
    stub("stat", "if [[ $1 == -c ]]; then echo 0:600; fi")
    stub("realpath", 'echo "$2"')
    stub(
        "lsblk",
        r"""
case "$2" in
    TYPE) echo disk ;;
    NAME,TYPE) echo "${PARENT:-$DISK} disk" ;;
    PARTLABEL) echo "${LABEL:-}" ;;
    FSTYPE,PTTYPE) echo "${USED:-}" ;;
esac
""",
    )
    stub(
        "findmnt",
        r"""
if [[ $1 == -M ]]; then [[ ${MOUNTED:-} ]]; exit; fi
mount=${3#"$HOME/mnt"}
[[ $mount != /persist || ! ${UNMOUNTED:-} ]] || exit 1
if [[ ${!#} == SOURCE ]]; then
    if [[ $mount == /boot ]]; then echo "/dev/disk/by-partlabel/disk-$HOST-ESP"
    elif [[ $HOST == thinkpad ]]; then echo /dev/thinkpad/system
    else echo "/dev/disk/by-partlabel/disk-$HOST-${mount#/}"; fi
elif [[ $mount == /boot ]]; then echo "vfat /"
elif [[ $HOST == thinkpad ]]; then echo "btrfs ${mount:-/root}"
elif [[ ! $mount ]]; then echo tmpfs
else echo "ext4 /"; fi
""",
    )

    assert not provision("format", MISSING="1", reject=True)[1]
    assert not provision("format", "--disk", disk + "2", reject=True)[1]
    assert not provision("format", "--address", "100.64.0.1", reject=True)[1]
    assert provision("format", "--installer", "wrong", reject=True)[1] == "scan\n"
    assert not provision("kexec", reject=True)[1]
    assert "--phases" not in provision("format", MOUNTED="1", reject=True)[1]
    assert "--phases kexec" in provision("kexec", machine="home-server")[1]
    for setting in ({"NOT_INSTALLER": "1"}, {"USED": "ext4"}, {"LABEL": f"disk-{host}-ESP"}):
        assert "--phases" not in provision("format", reject=True, **setting)[1]

    out, events = provision("format")
    assert "--phases disko --disko-mode disko" in events and "kexec" not in events
    ssh_key = Path("mnt/persist/etc/ssh/ssh_host_ed25519_key")
    age_key = Path("mnt/persist/var/lib/sops-nix/key.txt")
    ssh = tool("ssh-keygen", "-lf", ssh_key).decode().split()[1]
    age = tool("age-keygen", "-y", age_key).decode().strip()
    assert f"{ssh}\n{age}\n" in out and age.startswith("age1pq1")
    for parent in ("etc", "var", "var/lib"):
        assert (Path("mnt/persist") / parent).stat().st_mode & 0o777 == 0o755
    assert not provision("resume", reject=True)[1]
    console = ["--ssh", ssh, "--age", age]
    original = ssh_key.read_bytes(), age_key.read_bytes()
    assert out.endswith(provision("keys")[0])
    assert "mount-only" in provision("resume", *console, machine="thinkpad")[1]
    age_key.rename("interrupted")
    events = provision("resume", *console, reject=True)[1]
    assert "--phases disko --disko-mode mount" in events and "--disko-mode disko" not in events
    assert not age_key.exists()
    Path("interrupted").rename(age_key)
    provision("resume", *console)
    provision("verify", *console)
    provision("install", reject=True)
    provision("install", *console, reject=True)
    provision("install", *console, UNMOUNTED="1", reject=True)
    provision("install", *console, PARENT="/dev/wrong", reject=True)
    provision("install", *console, "--ssh", installer, reject=True)
    provision("install", *console, "--age", "wrong", reject=True)
    assert original == (ssh_key.read_bytes(), age_key.read_bytes())

    policy = Path(".sops.yaml")
    template = (source / policy).read_text()
    template = re.sub(r"(?m)^  yubikey:.*\n|, \*yubikey", "", template)
    keys = {
        name: tool("age-keygen", "-y", data=tool("age-keygen", "-pq")).decode().strip()
        for name in ("thinkpad", "mbp", "home-server", "recovery", host)
    }

    def enroll(machine):
        policy.write_text(
            re.sub(
                r"(?m)(: &([\w-]+) ).*$",
                lambda m: m[1] + (age if m[2] == machine else keys[m[2]]),
                template,
            )
        )

    def encrypt(path, key, *recipients):
        options = ["--age", ",".join(recipients)] if recipients else []
        path.write_bytes(
            tool(
                "sops",
                "encrypt",
                "--filename-override",
                path,
                *options,
                data=json.dumps({key: marker}).encode(),
            )
        )

    Path("secrets/hosts").mkdir(parents=True)
    password = Path(f"secrets/hosts/{host}.yaml")
    field = "curtis-password-hash"
    enroll("thinkpad")
    encrypt(password, field)
    provision("install", *console, reject=True)
    enroll(host)
    provision("install", *console, reject=True)
    encrypt(password, "missing")
    provision("install", *console, reject=True)
    encrypt(password, field)
    work = Path("secrets/work.yaml")
    encrypt(work, "work", keys["recovery"])
    provision("install", *console, reject=True)

    def reject_relabeled_recipient():
        encrypt(work, "work", keys["mbp"], keys["thinkpad"], keys["home-server"], keys["recovery"])
        work.write_text(work.read_text().replace(keys["home-server"], age))
        provision("install", *console, reject=True)

    reject_relabeled_recipient()
    encrypt(work, "work")
    provision("install", *console, ENABLED="false", reject=True)
    provision("install", *console, DIRTY="M file", reject=True)
    events = provision("install", *console)[1]
    assert "--phases install,reboot" in events and "disko" not in events
    work.unlink()
    password.unlink()
    enroll("thinkpad")
    encrypt(Path("secrets/hosts/thinkpad.yaml"), field)
    assert provision("install", *console, machine="thinkpad")[1] == "nixos-install\n"
    print("Synthetic provisioning stages passed")
