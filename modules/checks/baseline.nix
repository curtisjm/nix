{ lib, ... }:
let
  passwordless = text: lib.hasInfix "NOPASSWD" text || lib.hasInfix "!authenticate" text;
in
{
  flake.modules.nixos.base =
    { config, ... }:
    let
      inherit (config) nix users;
      inherit (config.security) sudo;
      inherit (config.boot.kernel) sysctl;
      privileged = [
        "wheel"
      ]
      ++ lib.optional config.virtualisation.docker.enable "docker"
      ++ lib.optional config.virtualisation.libvirtd.enable "libvirtd";
    in
    {
      assertions = [
        {
          assertion =
            users.users.curtis.isNormalUser
            && users.users.curtis.uid != 0
            && users.users.curtis.group == "users"
            && lib.all (u: !(builtins.elem u.group privileged)) (builtins.attrValues users.users)
            && !(builtins.elem "curtis" users.groups.root.members)
            && lib.all (name: users.groups.${name}.members == [ "curtis" ]) privileged;
          message = "Reserve wheel and any enabled Docker or libvirt access for curtis.";
        }
        {
          assertion = sudo.enable && sudo.wheelNeedsPassword && !passwordless sudo.configFile;
          message = "Require interactive sudo for administration.";
        }
        {
          assertion =
            nix.enable
            && nix.settings.sandbox == true
            && nix.settings.trusted-users == [ "root" ]
            && (nix.settings.extra-trusted-users or [ ]) == [ ]
            && nix.extraOptions == "";
          message = "Use sandboxed builds and grant Nix daemon trust only to root through structured settings.";
        }
        {
          assertion = sysctl."kernel.dmesg_restrict" == 1 && sysctl."kernel.kptr_restrict" == 1;
          message = "Restrict kernel log and pointer access to privileged users.";
        }
      ];
    };

  flake.modules.darwin.base =
    { config, ... }:
    {
      assertions = [
        {
          assertion =
            !config.nix.enable
            && config.networking.applicationFirewall.enable == true
            && config.system.defaults.loginwindow.GuestEnabled == false
            && config.security.pam.services.sudo_local.touchIdAuth
            && !passwordless (lib.defaultTo "" config.security.sudo.extraConfig);
          message = "Keep the installer-managed Mac daemon, firewall, disabled guest login and interactive sudo.";
        }
      ];
    };
}
