{ modulesPath, ... }:
{
  imports = [ "${modulesPath}/installer/cd-dvd/installation-cd-minimal.nix" ];

  services.openssh = {
    enable = true;
    settings.PermitRootLogin = "prohibit-password";
  };

  users.users.root.openssh.authorizedKeys.keys = import ../common/nixos/ssh-keys.nix;

  # usb 부팅 후 필요하다면 도구 추가하면 됨
  environment.systemPackages = [ ];

  networking.hostName = "nixos-installer";
}
