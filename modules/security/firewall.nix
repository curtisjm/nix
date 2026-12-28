{ lib, ... }:
{
  flake.modules.nixos.firewall =
    { config, ... }:
    let
      closed = {
        allowedTCPPorts = [ ];
        allowedUDPPorts = [ ];
        allowedTCPPortRanges = [ ];
        allowedUDPPortRanges = [ ];
      };
      interfaces = {
        tailscale0 = closed // {
          allowedTCPPorts =
            lib.optional config.services.openssh.enable 22
            ++ lib.optional (config.home-manager.users.curtis.programs.t3code.server.enable or false) 3773;
        };
      }
      // lib.optionalAttrs config.virtualisation.libvirtd.enable {
        virbr0 = closed // {
          allowedTCPPorts = [ 53 ];
          allowedUDPPorts = [
            53
            67
          ];
        };
      };
      fw = config.networking.firewall;
    in
    {
      networking.firewall = {
        enable = true;
        inherit interfaces;
      };
      assertions = [
        {
          assertion =
            fw.enable
            && fw.trustedInterfaces == [ "lo" ]
            && builtins.intersectAttrs closed fw == closed
            && fw.interfaces == interfaces;
          message = "Allow inbound ports only for tailnet SSH, tailnet T3 Code on servers and the libvirt guest bridge.";
        }
      ];
    };
}
