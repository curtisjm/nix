# Activate Home Manager with each system

A remote server needs its user tools and system services to change together. We integrate Home Manager into NixOS and nix-darwin so a system rollback also restores managed user files. We expose the same activation package as a separate build target for faster feedback.
