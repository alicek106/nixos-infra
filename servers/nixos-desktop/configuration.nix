{ ... }:
{
  imports = [
    ./hardware-configuration.nix
    ./disk-config.nix
    ./secrets.nix
    ./services/vm-network.nix
    ./services/libvirt.nix
    ./services/vms.nix
    ./services/vfio.nix
    ./services/minecraft.nix
    ./services/k3s.nix
    ./services/jenkins
  ];

  networking.hostName = "nixos-desktop";
  homelab.username = "desktop";

  hardware.cpu.amd.updateMicrocode = true;

  system.stateVersion = "26.05";
}
