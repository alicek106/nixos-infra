{ ... }:
{
  networking.useDHCP = false;
  networking.interfaces.enp3s0.ipv4.addresses = [
    { address = "192.168.0.150"; prefixLength = 16; }
  ];
  networking.defaultGateway = { address = "192.168.0.1"; interface = "enp3s0"; };
  networking.nameservers = [ "1.1.1.1" "8.8.8.8" ];
}
