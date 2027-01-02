{ ... }:
{
  # 참고: alloy는 메트릭, 로그를 중앙 loki/prom으로 remote write 한다.
  imports = [
    ./prometheus.nix
    ./loki.nix
    ./grafana.nix
    ./nginx.nix
  ];
}
