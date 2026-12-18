# Enroll SOPS recipients

[The public rules](../.sops.yaml) mark missing recipients with `UNENROLLED`. Replace a marker only with the verified public hybrid age recipient for that machine or the offline recovery key. Keep the YAML anchors in place. The scanner blocks a file until all recipients for that file have enrolled.

| File under `secrets/` | Machines with access |
| --- | --- |
| `shared.yaml` | All four |
| `work.yaml` | Both laptops and office-server |
| `personal.yaml` | Both laptops and home-server |
| `hosts/<host>.yaml` | Only that host |

Every file also includes the recovery recipient. Keep the private identity in a private password manager vault. Make sure you can recover the vault if you lose all four machines. Never install the recovery identity as a machine key. The YubiKey requires a separate compatibility check before enrollment.

## Replace a machine

1. Verify the replacement machine's public recipient at its console. Update the corresponding entry in the rules.
2. Use an authorized identity to run `sops updatekeys secrets/<file>.yaml` for each affected file. Check the proposed recipient changes before accepting. Use the recovery identity for a host file if the old identity is unavailable.
3. Stage the rules and updated ciphertext together. In `nix develop`, run `python3 scripts/scan-credentials.py staged`. It checks every staged secret, including unchanged files affected by the new rules.
4. Confirm the intended machine can decrypt the file without displaying the contents. For example, use `sops decrypt secrets/work.yaml >/dev/null` in an environment with only that machine's identity available. Confirm recovery separately.

The public scan checks the listed recipients and hybrid encryption format. Only a decryption test confirms the intended private key works. If a private key was compromised, rotate the exposed credentials. Rewrapping leaves older ciphertext accessible in Git history.

## Edit an existing encrypted file

Run `secrets edit work` from the fleet checkout. Substitute `shared`, `personal` or `hosts/<name>` for another file. The checkout’s recipient rules must match the activated generation. Use the enrollment procedure above when the rules change.

The default command requires an enrolled YubiKey and a single plugin identity reference at `~/.config/sops/age/yubikey.txt`. Missing or declined authentication ends the edit. To use the local machine’s identity instead, run `secrets edit work --host` and authenticate with sudo. Only decryption runs as root. For another machine’s host file, run the fallback on that machine.

Neovim opens as Curtis with user configuration, swap, backups and persistent history disabled. Save and exit to re-encrypt. Use `:cq` to cancel, including after writing the buffer. If the ciphertext or rules changed during the edit, reopen the latest version. Review and stage only encrypted output.

The editor writes plaintext into a private temporary directory under `/dev/shm` on Linux and `/tmp` on macOS. Normal exit and handled cancellations remove it. A crash or forced termination can leave a file behind. On macOS the temporary directory can be disk-backed.

## Verify the YubiKey before enrollment

Leave the token out of the public rules until both laptops pass a disposable edit and recovery test. Confirm that the plugin can access the device, including PC/SC on Linux. Check for an unused PIV slot and review the [plugin’s hybrid storage guidance](https://github.com/str4d/age-plugin-yubikey#hybrid-key-storage). Use PIN policy `once` and touch policy `always`. Touch authorizes the PIV operation. The PIN protects the separately stored ML-KEM seed.

Test rejection when touch is declined, successful editing, recipient updates and recovery with the separate key. Check that both systems still decrypt unattended with the token unplugged. The software test plugin in CI cannot confirm hardware behavior.

After verification, add the public hybrid recipient as `yubikey: &yubikey age1tagpq1…` alongside the other keys and append `*yubikey` after `*recovery` in every rule. Rewrap all seven files together. Keep the identity reference outside the repository.
