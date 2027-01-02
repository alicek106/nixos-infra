{ config, pkgs, ... }:
let
  iface = config.networking.defaultGateway.interface;
  gateway = config.networking.defaultGateway.address;
in
{
  # network watchdog systemd 서비스
  # 1분마다 라우터 (default gateway) 로 ping을 보내보고, 3번 연속으로 실패하면 NIC을 리셋한다. 10번 실패하면 재부팅.
  # 케이블 링크가 살아있고 (carrier = 1), uptime이 30분 이상일 때만 재부팅을 시도한다.
  systemd.services.net-watchdog = {
    description = "Reset the NIC or reboot when the LAN gateway is unreachable";
    wantedBy = [ "multi-user.target" ];
    after = [ "network-online.target" ];
    wants = [ "network-online.target" ];
    path = with pkgs; [ iputils iproute2 coreutils systemd ];
    serviceConfig.Restart = "always";
    script = ''
      fails=0
      while true; do
        sleep 60

        if ping -c 1 -W 5 ${gateway} > /dev/null; then
          if [ "$fails" -gt 0 ]; then
            echo "gateway reachable again after $fails failed checks"
          fi
          fails=0
          continue
        fi

        fails=$((fails + 1))
        echo "gateway ${gateway} unreachable ($fails in a row)"

        if [ "$fails" -eq 3 ]; then
          echo "resetting ${iface}"
          ip link set ${iface} down
          sleep 2
          ip link set ${iface} up
          # Taking the link down removes the routes on it, so re-apply them.
          # This unit sets both the static address and the default route.
          systemctl restart network-addresses-${iface}.service
        fi

        if [ "$fails" -ge 10 ]; then
          carrier=$(cat /sys/class/net/${iface}/carrier 2>/dev/null || echo 0)
          uptime_s=$(cut -d. -f1 /proc/uptime)
          if [ "$carrier" = 1 ] && [ "$uptime_s" -ge 1800 ]; then
            echo "still unreachable after the NIC reset, rebooting"
            systemctl reboot
          else
            echo "not rebooting (carrier=$carrier, uptime=''${uptime_s}s)"
          fi
        fi
      done
    '';
  };
}
