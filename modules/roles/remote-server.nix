{
  flake.modules.nixos.remote-server = {
    users.users.curtis.linger = true;
    nix.optimise = {
      automatic = true;
      dates = [ "Tue 03:00" ];
    };
  };
}
