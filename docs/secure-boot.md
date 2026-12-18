# ThinkPad Secure Boot

Builds need no signing material. Installing a boot generation requires the EFI system partition (ESP), encrypted persistent storage and an existing signing pair. The installer never generates keys or enrolls firmware. Both servers retain their existing boot loader.

## Prepare offline recovery first

Keep a trusted rescue USB, a tested independent LUKS passphrase, a copy of these instructions and a known good system revision offline. Confirm you can access firmware setup, boot the USB and unlock the volume before enabling enforcement. Record the existing firmware trust settings, vendor requirements and public certificate fingerprints. Stop if you cannot recover the vendor trust configuration.

## Set up signing once

1. From the trusted installer, confirm the target ESP is mounted at `/mnt/boot` and the encrypted Btrfs persist subvolume at `/mnt/persist`. Verify both with `findmnt -M` and trace the backing device with `lsblk -f`. Stop on a mismatch.
2. Create `/mnt/persist/var/lib/sbctl` as root with mode `0700`. Bind-mount it at the target's `/mnt/var/lib/sbctl` before installing. On subsequent boots impermanence supplies this mount. Never copy private keys into the root subvolume, checkout, store or ESP.
3. Restore the existing bundle if one exists. Only for a fresh, empty bundle, run `sbctl create-keys` as root in an installer environment where `/var/lib/sbctl` is a bind mount of that same persistent directory. Verify the mount and source first. A bind at `/mnt/var/lib/sbctl` alone does not change the installer's own `/var/lib/sbctl`.
4. Back up the complete directory, including GUID, PK, KEK and db, to encrypted offline media. Preserve root ownership and permissions. Record the db certificate fingerprint separately with `openssl x509 -in /var/lib/sbctl/keys/db/db.pem -noout -fingerprint -sha256` as root. Test restoring to isolated encrypted storage.
5. Install with enforcement off. Boot the signed generation, confirm the persistent bind with `findmnt -M /var/lib/sbctl`, then rebuild a second generation. Run `sudo sbctl verify` and check both generation entries under `EFI/Linux`, the default fallback loader and systemd-boot. The separate kernel payload may appear unsigned in [Lanzaboote's verification output](https://nix-community.github.io/lanzaboote/getting-started/prepare-your-system.html). Stop on any unsigned loader or generation entry. Test both entries before enrollment.

## Enroll at the console

Follow the [ThinkPad enrollment procedure](https://nix-community.github.io/lanzaboote/getting-started/enable-secure-boot.html) for the installed firmware. Use **Reset to Setup Mode** and preserve the dbx revocation database. Never clear all Secure Boot keys. Check setup mode with `sudo sbctl status`. Review required option ROM and vendor certificates before enrollment. The upstream example uses `sudo sbctl enroll-keys --microsoft`. Confirm that trust choice and any additional vendor keys for this hardware first. Stop on warnings.

After reboot, confirm enforcement in user mode with `bootctl status`, verify dbx and boot the current and previous signed entries. After another root rotation, rebuild, verify the new signatures and boot the new entry. Repeat the signed rollback test. Keep the earlier working generation until recovery has been tested.

## Recover signing or boot

Try the previous signed entry first. If neither boots, use trusted rescue media and the independent passphrase. Temporarily disable enforcement in firmware only if needed for rescue. Recheck the ESP, encrypted mounts and bind as above. Do not format or reset the disk.

Restore the entire offline bundle to the persistent directory, preserving ownership and permissions. Confirm the saved fingerprint, root-only directory mode and root-owned db key mode `0400` or `0600`. Reinstall boot entries from a known good revision with the restored keys. Verify signatures before re-enabling enforcement.

If the keys cannot be recovered or may have been compromised, use a fresh bundle on encrypted storage. Back it up, re-sign the retained generations and verify them with the new certificate. Repeat the separate console enrollment, removing trust in compromised keys while preserving vendor requirements and dbx. Retest enforcement, both generations and the independent recovery path.
