{ config, pkgs, ... }:
let
  domain = "grafana.alicek106.net";
  port = 3001;
  stateDir = "/var/lib/grafana";
in
{
  # 참고: admin 비밀번호는 /var/lib/grafana/admin-password 에 자동 생성되지만 사용하지는 않음.
  # 기본적으로 tailnet 내부에서 read only로 grafana를 인증 없이 open한다.
  services.grafana = {
    enable = true;
    settings = {
      server = {
        http_addr = "127.0.0.1";
        http_port = port;
        inherit domain;
        root_url = "http://${domain}/";
      };

      security = {
        admin_password = "$__file{${stateDir}/admin-password}";
        secret_key = "$__file{${stateDir}/secret-key}";
      };

      "auth.anonymous" = {
        enabled = true;
        org_role = "Viewer";
      };

      analytics = {
        reporting_enabled = false;
        check_for_updates = false;
      };
    };

    provision = {
      enable = true;
      datasources.settings = {
        apiVersion = 1;
        datasources = [
          {
            name = "Prometheus";
            type = "prometheus";
            uid = "prometheus";
            url = "http://${config.homelab.tailnetIP}:9090";
            isDefault = true;
            jsonData.timeInterval = "30s";
          }
          {
            name = "Loki";
            type = "loki";
            uid = "loki";
            url = "http://${config.homelab.tailnetIP}:3100";
          }
        ];
      };

      dashboards.settings = {
        apiVersion = 1;
        providers = [
          {
            name = "homelab";
            options.path = ./dashboards;
          }
        ];
      };
    };
  };

  # 랜덤으로 admin password를 one-shot으로 생성하는 service
  systemd.services.grafana-secrets = {
    description = "Generate Grafana admin password and secret key";
    before = [ "grafana.service" ];
    requiredBy = [ "grafana.service" ];
    path = [ pkgs.openssl ];
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
      User = "grafana";
      Group = "grafana";
      StateDirectory = "grafana";
      UMask = "0077";
    };
    script = ''
      for f in admin-password secret-key; do
        if [ ! -s ${stateDir}/$f ]; then
          openssl rand -hex 32 > ${stateDir}/$f
        fi
      done
    '';
  };

  # tailnet IP로만 listen한다.
  services.nginx.virtualHosts.${domain} = {
    listen = [{ addr = config.homelab.tailnetIP; port = 80; }];
    locations."/" = {
      proxyPass = "http://127.0.0.1:${toString port}";
      proxyWebsockets = true; # Grafana Live
    };
  };
}
