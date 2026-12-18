# Enroll SOPS recipients

[The public rules](../.sops.yaml) start with each recipient marked `UNENROLLED`. Replace a marker only with the verified public hybrid age recipient for that machine or the offline recovery key. Keep the YAML anchors in place. The scanner blocks a file until all recipients for that file have enrolled.

| File under `secrets/` | Machines with access |
| --- | --- |
| `shared.yaml` | All four |
| `work.yaml` | Both laptops and office-server |
| `personal.yaml` | Both laptops and home-server |
| `hosts/<host>.yaml` | Only that host |

Every file also includes the offline recovery recipient. Keep the private recovery identity off the fleet. The YubiKey requires a separate compatibility check before enrollment.

## Replace a machine

1. Verify the replacement machine's public recipient at its console. Update the corresponding entry in the rules.
2. Use an authorized identity to run `sops updatekeys secrets/<file>.yaml` for each affected file. Check the proposed recipient changes before accepting. Use offline recovery for a host file if the old identity is unavailable.
3. Stage the rules and updated ciphertext together. In `nix develop`, run `python3 scripts/scan-credentials.py staged`. It checks every staged secret, including unchanged files affected by the new rules.
4. Confirm the intended machine can decrypt the file without displaying the contents. For example, use `sops decrypt secrets/work.yaml >/dev/null` in an environment with only that machine's identity available. Confirm recovery separately.

The public scan checks the listed recipients and hybrid encryption format. Only a decryption test confirms the intended private key works. If a private key was compromised, rotate the exposed credentials. Rewrapping leaves older ciphertext accessible in Git history.
