{ ... }:
{
  imports = [
    ./base.nix
    ./user.nix
    ./openssh.nix
    ./tailscale-client.nix
    ./tailscale-backup.nix
    ./shared-secrets.nix
    ./slack-alert.nix
    ./block-sctp.nix
    ./monitoring-agent.nix
  ];
}
