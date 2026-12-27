{ config, lib, tailscaleIPs, ... }:
{
  options.homelab.tailnetIP = lib.mkOption {
    type = lib.types.str;
    default = tailscaleIPs.${config.networking.hostName};
    description = "fixed IP of this nisos server";
  };

  config = {
    services.tailscale.enable = true;

    # 아직 IP가 안떴어도 (즉 tailscale이 안붙었어도) 없는 IP로 바인딩하게 해주는 옵션임
    boot.kernel.sysctl."net.ipv4.ip_nonlocal_bind" = 1;
  };
}
