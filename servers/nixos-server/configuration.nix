{ pkgs, ... }:
{
  imports = [
    ./hardware-configuration.nix
    ./disk-config.nix
    ./secrets.nix
    ./network.nix
    ./services/aliced.nix
    ./services/gitea.nix
    ./services/headscale.nix
    ./services/backup.nix
    ./services/ddns.nix
    ./services/net-watchdog.nix
    ./monitoring
    ./services/blog.nix
    ./services/demo.nix
    ./services/builds.nix
  ];

  networking.hostName = "nixos-alicek106";
  homelab.username = "alicek106";

  # ipv4 forward 활성화 및 이 노드를 exit node로 등록
  services.tailscale.useRoutingFeatures = "server";
  services.tailscale.extraSetFlags = [ "--advertise-exit-node" ];

  virtualisation.docker.enable = true;
  hardware.cpu.intel.updateMicrocode = true;

  environment.systemPackages = with pkgs; [
    awscli2
    tcpdump
    traceroute
    iproute2
    python3
  ];

  system.stateVersion = "26.05";
}
