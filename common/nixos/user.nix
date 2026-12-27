{ config, lib, pkgs, ... }:
let
  inherit (config.homelab) username;
  homeDirectory = "/home/${username}";
in
{
  options.homelab.username = lib.mkOption {
    type = lib.types.str;
    description = "main login user of this host";
  };

  config = {
    users.users.${username} = {
      isNormalUser = true;
      extraGroups = [ "wheel" ];
      shell = pkgs.zsh;
      openssh.authorizedKeys.keys = import ./ssh-keys.nix;
    };

    programs.zsh.enable = true;
    security.sudo.wheelNeedsPassword = false;

    programs.git = {
      enable = true;
      config.safe.directory = [ "${homeDirectory}/nixos-server" ];
    };

    home-manager = {
      useGlobalPkgs = true;
      useUserPackages = true;
      # home directory (e.g. ~/.claude/settings.json) 에 파일이 이미 있으면 백업하고 작업한다.
      backupFileExtension = "hm-bak";
      users.${username} = import ../home/profile.nix { inherit username homeDirectory; };
    };
  };
}
