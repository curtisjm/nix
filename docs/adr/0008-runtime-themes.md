# Select a prebuilt theme at runtime

A palette change used to require rebuilding the system. Home Manager now installs all theme variants together, and one user-owned symlink selects the active files on each machine. Applications reload independently so one failed reload leaves the selection available for retry.
