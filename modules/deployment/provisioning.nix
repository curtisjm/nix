{
  perSystem = { pkgs, ... }: {
    # Upstream appends --ssh-option after its defaults. OpenSSH keeps the
    # first value, including for NIX_SSHOPTS during remote builds and copies.
    packages.provision-installer = pkgs.nixos-anywhere.overrideAttrs {
      version = "1.14.0-d4613c2";
      src = pkgs.fetchFromGitHub {
        owner = "nix-community";
        repo = "nixos-anywhere";
        rev = "d4613c2d04de3d3e0208f8dc1fcbdd0b655b3d4a";
        hash = "sha256-gT0IUHEPXhXqK5M9vVhPyWyGTZBcbqvSqCPDJ0CNzbU=";
      };
      postPatch = ''
        substituteInPlace src/nixos-anywhere.sh \
          --replace-fail '"-o" "UserKnownHostsFile=/dev/null" "-o" "StrictHostKeyChecking=no"' \
            '"-F" "/dev/null" "-o" "UserKnownHostsFile=''${FLEET_KNOWN_HOSTS:?}" "-o" "GlobalKnownHostsFile=/dev/null" "-o" "StrictHostKeyChecking=yes" "-o" "BatchMode=yes"'
      '';
    };
  };
}
