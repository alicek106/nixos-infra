# NixOS Server Configuration — alicek106

## Hosts

Two machines, both managed from this one repo/flake:

- **`nixos-server`** — the home server. Intel CPU (KVM). Disk: NVMe (`/dev/nvme0n1`). Runs the public
  services (headscale/gitea/blog/backup/...).
- **`nixos-desktop`** — a repurposed desktop. AMD Ryzen 5 2400G. Disk: SATA SSD (`/dev/sda`). No
  services yet, just the base system + shared home-manager user env.

Both: GPT + btrfs (zstd compression, subvolumes: root/nix/home/var), systemd-boot + EFI.

## Nix layout

Where a file goes:

- Used by one machine only → `servers/<host>/`
- Applied to every machine → `common/` (system settings in `common/nixos/`, user environment in
  `common/home/`)
- Cloud resources outside the machines (Cloudflare, Route53) → `terraform/`

```
<repo root>                        # github: alicek106/nixos-infra
├── flake.nix                      # entry point (nixpkgs 26.05 + disko + home-manager)
│                                  #   outputs: nixosConfigurations.nixos-server / .nixos-desktop / .installer (ISO)
│                                  #   tailscaleIPs map lives here, passed down via specialArgs
├── flake.lock
├── common/                        # applied to every host
│   ├── nixos/                           # shared NixOS modules (default.nix imports all of them)
│   │   ├── base.nix                     # boot/locale/nix/gc/zram + base packages
│   │   ├── user.nix                     # homelab.username → login user + home-manager
│   │   ├── openssh.nix                  # sshd settings, opens port 22
│   │   ├── ssh-keys.nix                 # authorized keys (hosts + installer)
│   │   ├── tailscale-client.nix         # tailscale client, homelab.tailnetIP (looked up by hostName)
│   │   ├── tailscale-backup.nix         # tailscale state → S3
│   │   ├── shared-secrets.nix           # agenix secrets both hosts need (nixos-credential/slack-webhook)
│   │   ├── slack-alert.nix              # slack-alert@ unit for failed services
│   │   ├── block-sctp.nix               # blocks the sctp kernel module (nginx2root privesc mitigation)
│   │   ├── monitoring-agent.nix         # Alloy on every host: metrics + journald → Prometheus/Loki on the server
│   │   └── alloy/host.alloy             # the Alloy config itself
│   ├── home/                            # shared home-manager profile (shell/tools/git/neovim/claude-code)
│   │   └── profile.nix                  # parameterized: { username, homeDirectory } → module
│   └── lib/
│       └── mk-s3-backup-pair.nix        # { bucket, cred } → factory for S3 backup/restore unit pairs
├── secrets/                       # shared agenix store (both hosts are recipients)
│   ├── secrets.nix                      # agenix recipient list (do not read/edit via Claude)
│   └── *.age
├── servers/                       # per-host configs
│   ├── nixos-server/                    # the server-only config (flake output: .#nixos-server)
│   │   ├── configuration.nix            # networking.hostName = "nixos-alicek106" (legacy name, kept)
│   │   ├── hardware-configuration.nix   # auto-generated (do not edit)
│   │   ├── disk-config.nix              # disko disk partitioning
│   │   ├── secrets.nix                  # server-only secrets (aliced-env/slack-webhook/cloudflared-token)
│   │   ├── network.nix                  # static LAN IP (no DHCP) — router must reserve it (see README)
│   │   ├── services/                    # server-only services (headscale/gitea/blog/backup/...)
│   │   └── monitoring/                  # Prometheus, Loki, Grafana (+dashboards/), nginx metrics & JSON logs
│   └── nixos-desktop/                   # the desktop-only config (flake output: .#nixos-desktop)
│       ├── configuration.nix
│       ├── hardware-configuration.nix   # auto-generated (do not edit)
│       ├── disk-config.nix
│       ├── secrets.nix                  # desktop-only secrets (jenkins/ios-build)
│       ├── services/                    # desktop-only services (jenkins/k3s/libvirt/minecraft/...)
│       └── vms/                         # libvirt domain XML files
├── apply                          # ./apply [target] — detects host by tailscale0 IP, runs nixos-rebuild switch
├── installer/                     # custom ISO for headless remote install (flake output: .#installer)
│   └── installer.nix                    # installer with sshd + macbook key baked in
└── terraform/                     # Cloudflare/Route53 resources (run with tofu, not used by nix)
```

## Key commands

### Apply configuration
```bash
# rebuild from the flake in the current directory (run this ON the host being rebuilt;
# use #nixos-server or #nixos-desktop to match the machine you're on)
sudo nixos-rebuild switch --flake /home/alicek106/nixos-server#nixos-server

# test before applying (apply temporarily, no reboot needed)
sudo nixos-rebuild test --flake /home/alicek106/nixos-server#nixos-server

# dry-run (preview the changes)
sudo nixos-rebuild dry-activate --flake /home/alicek106/nixos-server#nixos-server
```

### Search packages and options
```bash
# search packages
nix search nixpkgs <package-name>

# list installed packages
nix-env -q

# search options (local)
nixos-option <option.path>
```

### Garbage collection
```bash
# delete generations older than 30 days
sudo nix-collect-garbage --delete-older-than 30d
```

### Update the flake
```bash
# update inputs (nixpkgs, etc.)
nix flake update
```

## NixOS working rules

### Adding a package
Add to `environment.systemPackages` in `servers/<host>/configuration.nix`, or in
`common/nixos/base.nix` if every host needs it:
```nix
environment.systemPackages = with pkgs; [ vim claude-code new-package ];
```

### Choosing a package version (channel separation)
The default is `nixpkgs` 26.05. **If you need a newer version**, use `pkgs.unstable.<name>`
(exposed by `channelsOverlay` in flake.nix). Make the source obvious wherever it is used:
```nix
home.packages = with pkgs; [
  ripgrep            # 26.05 (default)
  unstable.someTool  # from nixos-unstable
];
```
**If you need to pin a specific old version** (e.g. Go 1.24.2), add the commit that ships that
version to flake.nix as a named input (look up the exact commit with the nixos MCP `nix_versions`)
and expose it via `channelsOverlay` as `pkgs.<name>`. Do not inline-`import` a commit hash inside a
module. (A pinned commit is also recorded in flake.lock, so reproducibility is preserved.)

### Adding a service
When a service grows, split it into its own file under `servers/<host>/services/` and include it
via `imports` in that host's `configuration.nix`:
```nix
imports = [ ./hardware-configuration.nix ./services/nginx.nix ];
```

### Opening firewall ports
```nix
networking.firewall.allowedTCPPorts = [ 22 80 443 ];
```

## Useful URLs
- NixOS option search: https://search.nixos.org/options
- nixpkgs package search: https://search.nixos.org/packages
- NixOS wiki: https://wiki.nixos.org

## Design principles (mandatory)
- **Guarantee reproducibility**: installing NixOS on a new machine using only the files in this
  repo **must produce an identical environment**. Manage all configuration declaratively (in nix).
- **Non-reproducible items go in the README**: if something genuinely cannot be reproduced or is
  not nix-like (manual auth, client-side requirements, etc.), document it in `README.md`. Do not
  hide it as a stopgap inside a nix file.
- **Reinstall procedure also in the README**: keep the instructions for building/installing the
  server from scratch based on this repo (partition → install → post-install manual steps) in
  `README.md`, and update them whenever the related config changes.
- **Best practice + simplicity**: follow NixOS/nix best practices for directory layout and nix
  config as much as possible, but avoid unnecessary complexity. Write it so that someone new to nix
  can read it and follow along without much trouble.
- **Proactively propose workflow improvements**: when you spot repetitive manual work or an
  inefficient workflow, judge whether it is worth turning into a new skill/hook/module/command and
  proactively propose it to the user.

While working, the `nix-change-review` skill (reproducibility/convention/documentation checklist) is
auto-referenced, and there are hooks for auto-formatting after `.nix` edits (nixpkgs-fmt) and for
reproducibility-smell detection on stop (declared in `common/home/claude-code.nix`).

## Working & communication principles (mandatory)
- **Assume the user can also be wrong**: do not uncritically accept the user's opinions, claims, or
  instructions. Always verify against evidence, and if something is factually off or there is a
  better approach, **clearly push back / offer an alternative instead of agreeing just to agree**.
  (Always leave open the possibility that the user is wrong.)
- **Summarize before and after work**: **before starting and after finishing** a task, always
  briefly summarize **what / how / why** you did.
- **Prioritize readability over compression when writing prose**: this applies to code comments,
  README/docs, and chat explanations alike. Do NOT cram several ideas into one dense sentence.
  Prefer short sentences, one idea each. When there are multiple points, break them into separate
  sentences or bullets. It is fine to use more words if it makes the meaning clearer — clarity for
  the reader matters more than being terse. A comment the reader has to decode twice is a failure,
  even if it is technically complete.
- **When building something new, ask the user about the decisions**: this applies to new
  services, new modules, and new systems (e.g. the monitoring stack). Before and while building,
  ask the user as many decision questions as the work really has. Do not quietly pick a default.
  - Examples of decisions to ask about: which component or tool to use, ports and domains,
    retention periods, what to collect, where files go, and what to leave out for now.
  - For each question, give the options, their trade-offs, and your recommendation.
  - Group related questions and ask them together, so the user is not interrupted one at a time.
  - Small, mechanical details that follow directly from an earlier decision do not need a question.

## Important cautions
- Never edit `hardware-configuration.nix` by hand (auto-generated by nixos-generate-config).
- Never change `system.stateVersion` (pinned to the version at first install).
- Always git commit after applying config (keep a rollback reference point).
- Never write secrets (API keys, passwords) in plaintext in nix files → use sops-nix or agenix.
- **When running build-type commands like `nix build` / `nixos-rebuild`, you MUST clearly and
  strongly tell the user "I'm building nix now" before running it.** (Make it clear this is a
  time/resource-consuming operation.)

## Currently open ports
- 22: SSH (ed25519 key auth only, root login disabled)
- 80/443 (TCP): nginx — headscale control plane (443 TLS) + HTTP→HTTPS redirect (80). (`servers/nixos-server/services/headscale.nix`)
- 3478/41641 (UDP): Tailscale STUN (3478) · WireGuard direct connection (41641). The router must also
  forward this UDP for direct P2P (falls back to DERP relay if not forwarded).
- gitea (3000) · aliced (8080) bind only to the tailnet IP (100.64.0.2) → not opened in the firewall (zero external exposure).
- Prometheus (9090) · Loki (3100) also bind only to the tailnet IP, so both hosts' Alloy can push to them.
  Grafana is 127.0.0.1:3001 behind nginx at http://grafana.alicek106.net (tailnet IP :80, tailscale network only).
