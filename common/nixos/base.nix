{ lib, pkgs, ... }:
{
  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;

  time.timeZone = "Asia/Seoul";
  i18n.defaultLocale = "en_US.UTF-8";

  networking.useDHCP = lib.mkDefault true;

  # DHCP 데몬이 다음 nic들에 대해 관리하지 않도록 만든다.
  networking.dhcpcd.denyInterfaces = [ "veth*" "docker*" "br-*" "podman*" "cni*" "flannel*" ];

  # DHCP 실패 시 169.254 link local로 fallback 하지 않는 설정. DHCP를 계속 시도함.
  networking.dhcpcd.extraConfig = "noipv4ll";

  nix.settings.experimental-features = [ "nix-command" "flakes" ];
  nix.settings.auto-optimise-store = true;
  nix.gc = {
    automatic = true;
    dates = "weekly";
    options = "--delete-older-than 30d";
  };

  hardware.enableRedistributableFirmware = true;
  nixpkgs.config.allowUnfree = true;
  zramSwap.enable = true;

  environment.systemPackages = with pkgs; [
    vim
    jq
  ];
}
