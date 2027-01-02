{ tailscaleIPs, ... }:
{
  # 참고: alloy는 /etc/alloy에 있는 모든 *.alloy 파일을 설정으로서 load 한다.
  # e.g) host.alloy, nginx.alloy
  services.alloy.enable = true;
  environment.etc."alloy/host.alloy".source = ./alloy/host.alloy;
  systemd.services.alloy.environment.MONITORING_SERVER = tailscaleIPs.nixos-alicek106;
}
