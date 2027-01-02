{ config, ... }:
{
  # alloy로부터 remote write만 받으므로 prometheus가 직접 scrape 하는 것은 없음.
  services.prometheus = {
    enable = true;
    listenAddress = config.homelab.tailnetIP;
    port = 9090;
    retentionTime = "30d";
    extraFlags = [ "--web.enable-remote-write-receiver" ];

    # alloy scrape 주기와 맞춰서 사용한다. grafana가 rate() 함수의 windows 로 사용하기 때문.
    globalConfig.scrape_interval = "30s";
  };
}
