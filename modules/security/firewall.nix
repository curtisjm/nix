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
          allowedTCPPorts = lib.optional config.services.openssh.enable 22;
        };
      }
      // lib.optionalAttrs config.virtualisation.libvirtd.enable {
        # Guests on libvirt's default NAT bridge need DNS and DHCP.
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
          message = "Allow inbound ports only for tailnet SSH and the libvirt guest bridge.";
        }
      ];
    };
}
