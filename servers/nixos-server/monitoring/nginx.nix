{ ... }:
{
  # 메트릭 수집 경로: nginx stub_status 페이지 -> nginx exporter (:9113) -> Alloy -> Prometheus.
  # 로그 수집 경로: access.log (JSON) -> Alloy -> Loki.

  # stub_status at http://localhost/nginx_status (only reachable from this machine).
  services.nginx.statusPage = true;

  # Alloy has no built-in nginx exporter, so run the standard one
  # and let Alloy scrape it.
  services.prometheus.exporters.nginx = {
    enable = true;
    listenAddress = "127.0.0.1";
    port = 9113;
  };

  services.nginx.appendHttpConfig = ''
    log_format json_combined escape=json
      '{"time":"$time_iso8601","vhost":"$server_name","host":"$host",'
      '"remote_addr":"$remote_addr","cf_ip":"$http_cf_connecting_ip",'
      '"method":"$request_method","uri":"$request_uri","protocol":"$server_protocol",'
      '"status":$status,"bytes":$body_bytes_sent,"request_time":$request_time,'
      '"referer":"$http_referer","user_agent":"$http_user_agent"}';
    access_log /var/log/nginx/access.log json_combined;
  '';

  environment.etc."alloy/nginx.alloy".source = ./alloy/nginx.alloy;

  # Alloy runs as a dynamic user. It needs the nginx group to read /var/log/nginx.
  systemd.services.alloy.serviceConfig.SupplementaryGroups = [ "nginx" ];
}
