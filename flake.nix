{
  description = "alicek106 nixos server configurations";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.05";
    nixpkgs-unstable.url = "github:NixOS/nixpkgs/nixos-unstable";

    disko = {
      url = "github:nix-community/disko";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    home-manager = {
      url = "github:nix-community/home-manager/release-26.05";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    agenix = {
      url = "github:ryantm/agenix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Minecraft server packages (vanilla/Fabric/Paper, all versions) + a NixOS module
    # that manages mods and config files declaratively. Used by nixos-desktop only.
    nix-minecraft = {
      url = "github:Infinidoge/nix-minecraft";
      inputs.nixpkgs.follows = "nixpkgs";
    };

  };

  outputs = { self, nixpkgs, nixpkgs-unstable, disko, home-manager, agenix, nix-minecraft }:
    let
      system = "x86_64-linux";

      channelsOverlay = final: prev: {
        unstable = import nixpkgs-unstable {
          system = prev.stdenv.hostPlatform.system;
          config.allowUnfree = true;
        };
      };

      tailscaleIPs = {
        alicek106-m4 = "100.64.0.1"; # not used here, not nix managed
        nixos-alicek106 = "100.64.0.2"; # N100 server, nixos-server
        devsisters-linux = "100.64.0.3"; # not used, not nix managed
        nixos-desktop = "100.64.0.4"; # desktop server, proxmos
      };

      mkServer = name: extraModules: nixpkgs.lib.nixosSystem {
        inherit system;
        specialArgs = { inherit tailscaleIPs; };
        modules = [
          disko.nixosModules.disko
          agenix.nixosModules.default
          home-manager.nixosModules.home-manager
          # 아래의 nixpkgs 라는 키워드는 output의 args로 들어온 nixpkgs와는 관련이 없는, nix에서 자체적으로 정한 키워드임.
          { nixpkgs.overlays = [ channelsOverlay ]; }
          # agenix CLI (시크릿 편집: agenix -e)
          { environment.systemPackages = [ agenix.packages.${system}.default ]; }
          ./common/nixos
          ./servers/${name}/configuration.nix
        ] ++ extraModules;
      };
    in
    {
      nixosConfigurations.nixos-server = mkServer "nixos-server" [ ];

      nixosConfigurations.nixos-desktop = mkServer "nixos-desktop" [
        # services.minecraft-servers module + pkgs.fabricServers.* packages
        nix-minecraft.nixosModules.minecraft-servers
        { nixpkgs.overlays = [ nix-minecraft.overlay ]; }
      ];

      nixosConfigurations.installer = nixpkgs.lib.nixosSystem {
        inherit system;
        modules = [ ./installer/installer.nix ];
      };

      packages.${system}.disko = disko.packages.${system}.disko;
    };
}
