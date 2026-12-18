# Reset Linux roots at boot and keep development state on disk

A clean root exposes missing persistence declarations, but the office server has exhausted temporary inodes during parallel builds. We keep home directories and system state on disk, isolate heavy jobs on a separate filesystem and reset only the root. The ThinkPad retains previous Btrfs roots for recovery, while the servers use bounded tmpfs roots.
