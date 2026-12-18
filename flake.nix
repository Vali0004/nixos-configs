{
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    nixpkgs-stable.url = "github:NixOS/nixpkgs/nixos-26.05";
    agenix.url = "github:ryantm/agenix";
    colmena = {
      url = "github:zhaofengli/colmena";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    comfyui-nix.url = "github:utensils/comfyui-nix";
    home-manager = {
      url = "github:nix-community/home-manager/master";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    hytale-launcher.url = "github:JPyke3/hytale-launcher-nix";
    nix-gaming.url = "github:fufexan/nix-gaming";
    nix-minecraft.url = "github:Infinidoge/nix-minecraft";
    nixos-mailserver.url = "gitlab:simple-nixos-mailserver/nixos-mailserver";
    llm-agents.url = "github:numtide/llm-agents.nix";
    pterodactyl-wings-nix.url = "github:BadCoder-Network/pterodactyl-wings-nix";
    skylanders-nfc-reader.url = "github:Vali0004/skylanders-nfc-reader";
    spicetify.url = "github:Gerg-L/spicetify-nix";
    minecraft-mapper.url = "github:Vali0004/minecraft-mapper/non-shit";
    zfs-utils = {
      url = "github:cleverca22/zfs-utils";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = inputs@{ self
    , nixpkgs
    , nixpkgs-stable
    , agenix
    , colmena
    , comfyui-nix
    , home-manager
    , hytale-launcher
    , minecraft-mapper
    , nix-gaming
    , nix-minecraft
    , nixos-mailserver
    , llm-agents
    , pterodactyl-wings-nix
    , skylanders-nfc-reader
    , spicetify
    , zfs-utils
  }: let
    system = "x86_64-linux";

    flakeOverlays = [
      (self: super: {
        agenix = agenix.outputs.packages.${system}.agenix;
        colmena = colmena.packages.${system}.colmena;
        hytale-launcher = hytale-launcher.outputs.packages.${system}.default;
        mailserver = nixos-mailserver.${system}.default;
        nixGaming = nix-gaming.outputs.packages.${system};
        skylanders-nfc-reader = skylanders-nfc-reader.packages.${system}.default;
        spicetifyThemes = spicetify.outputs.legacyPackages.${system}.themes;
        spicetifyExtensions = spicetify.outputs.legacyPackages.${system}.extensions;
        zfs-fragmentation = zfs-utils.packages.${system}.zfs-fragmentation;
        txg-watcher = zfs-utils.packages.${system}.txg-watcher;
        wings = pterodactyl-wings-nix.packages.${system}.pterodactyl-wings;
        comfy-ui = comfyui-nix.packages.${system}.default;
        comfy-ui-rocm = comfyui-nix.packages.${system}.rocm;
        cli-proxy-api = llm-agents.packages.${system}.cli-proxy-api;
        claude-code = llm-agents.packages.${system}.claude-code;
        codex = llm-agents.packages.${system}.codex;
        t3code = llm-agents.packages.${system}.t3code;
        t3code-desktop = llm-agents.packages.${system}.t3code-desktop;
        chatgpt = llm-agents.packages.${system}.chatgpt;
        minecraft-mapper = minecraft-mapper.packages.${system}.default;
      })
    ];

    overlays = [
      nix-minecraft.overlay
      (import overlays/customPackages.nix)
      (import overlays/existingPackages.nix)
      #(import overlays/intel-compute-next.nix)
    ] ++ flakeOverlays;

    pkgsOverlays = overlays ++ [
      (import overlays/zfsPackages.nix)
    ];

    pkgs = import nixpkgs {
      inherit system;
      overlays = pkgsOverlays;
    };

    pkgsStable = import nixpkgs-stable {
      inherit system overlays;
    };

    specialArgs = {
      # Cursed trick to get a proper lib override,
      # used for mkNamespace, mkPrometheusJob, and mkProxy
      lib = (import overlays/libOverlay.nix {
        lib = pkgs.lib;
        inherit pkgs;
      }).lib;
      inherit inputs overlays;
    };
  in {
    colmenaHive = colmena.lib.makeHive {
      defaults = {
        imports = [
          agenix.nixosModules.age
          modules/nix/remote-deploy.nix
          modules/zfs/zfs-patch.nix
          ./core.nix
        ];
      };
      meta = {
        inherit specialArgs;
        nixpkgs = pkgs;
        nodeNixpkgs = {
          nixos-router = pkgsStable;
        };
        # the router evaluates against nixos-stable, so it needs a lib built
        # from that same nixpkgs. mixing in the unstable lib recurses forever
        nodeSpecialArgs = {
          nixos-router = specialArgs // {
            lib = (import overlays/libOverlay.nix {
              lib = pkgsStable.lib;
              pkgs = pkgsStable;
            }).lib;
          };
        };
      };
      nixos-router = {
        deployment.targetHost = "10.0.0.1";
        imports = [
          machines/house/nixos-router/configuration.nix
        ];
      };
      compaq-8200-sff-shitbox = {
        deployment.targetHost = "10.0.0.205";
        imports = [
          agenix.nixosModules.age
          nix-gaming.nixosModules.pipewireLowLatency
          home-manager.nixosModules.home-manager
          machines/house/compaq-8200-sff-shitbox/configuration.nix
        ];
      };
      home-assistant = {
        deployment.targetHost = "10.0.0.2";
        imports = [
          machines/house/02-home-assistant-localnet/configuration.nix
        ];
      };
      testing-box = {
        deployment.targetHost = "10.0.0.3";
        imports = [
          machines/house/03-testing-box/configuration.nix
        ];
      };
      e6530 = {
        deployment.targetHost = "10.0.0.148";
        imports = [
          modules/networking/hosts.nix
          machines/personal/e6530/configuration.nix
        ];
      };
      rkl = {
        deployment.targetHost = "10.0.0.241";
        imports = [
          modules/networking/hosts.nix
          machines/personal/rkl/configuration.nix
        ];
      };
      shitzen-nixos = {
        deployment.targetHost = "10.0.0.4";
        imports = [
          nix-minecraft.nixosModules.minecraft-servers
          nixos-mailserver.nixosModule
          pterodactyl-wings-nix.nixosModules.pterodactyl-wings
          modules/networking/hosts.nix
          machines/nas/shitzen-nixos/configuration.nix
          modules/pterodactyl.nix
        ];
      };
      weezer-nas-mail-exitnode = {
        deployment.targetHost = "23.143.108.40";
        imports = [
          machines/cloud/02-weezer-nas-mail-exitnode/configuration.nix
        ];
      };
      nas-wg-exitnode = {
        deployment = {
          targetHost = "74.208.44.130";
          targetPort = 1594;
        };
        imports = [
          machines/cloud/01-nas-wg-exitnode/configuration.nix
        ];
      };
    };

    nixosConfigurations = {
      # Building a flake system:
      # nix build .#nixosConfigurations.<name>.config.system.build.toplevel
      nixos-amd = nixpkgs.lib.nixosSystem {
        inherit system specialArgs;
        modules = [
          ({ nixpkgs.overlays = flakeOverlays ++ [ llm-agents.overlays.shared-nixpkgs ]; })
          agenix.nixosModules.age
          home-manager.nixosModules.home-manager
          spicetify.nixosModules.default
          modules/networking/hosts.nix
          modules/programs/spicetify.nix
          modules/programs/steam.nix
          modules/imports.nix
          overlays/module.nix
          machines/personal/nixos-amd/configuration.nix
        ];
      };
      lenovo = nixpkgs.lib.nixosSystem {
        inherit system specialArgs;
        modules = [
          ({ nixpkgs.overlays = overlays; })
          agenix.nixosModules.age
          nix-gaming.nixosModules.pipewireLowLatency
          home-manager.nixosModules.home-manager
          spicetify.nixosModules.default
          overlays/module.nix
          modules/networking/hosts.nix
          modules/programs/spicetify.nix
          modules/programs/steam.nix
          modules/services/openssh.nix
          modules/imports.nix
          machines/personal/lenovo/configuration.nix
        ];
      };
      e6530 = nixpkgs.lib.nixosSystem {
        inherit system specialArgs;
        modules = [
          ({ nixpkgs.overlays = overlays; })
          agenix.nixosModules.age
          modules/nix/remote-deploy.nix
          ./core.nix
          modules/networking/hosts.nix
          machines/personal/e6530/configuration.nix
        ];
      };
      rkl = nixpkgs.lib.nixosSystem {
        inherit system specialArgs;
        modules = [
          ({ nixpkgs.overlays = overlays; })
          agenix.nixosModules.age
          modules/nix/remote-deploy.nix
          ./core.nix
          modules/networking/hosts.nix
          machines/personal/rkl/configuration.nix
        ];
      };
      shitzen-nixos = nixpkgs.lib.nixosSystem {
        inherit system specialArgs;
        modules = [
          ({ nixpkgs.overlays = overlays; })
          agenix.nixosModules.age
          nix-minecraft.nixosModules.minecraft-servers
          nixos-mailserver.nixosModule
          pterodactyl-wings-nix.nixosModules.pterodactyl-wings
          modules/pterodactyl.nix
          modules/nix/remote-deploy.nix
          modules/zfs/zfs-patch.nix
          ./core.nix
          modules/networking/hosts.nix
          machines/nas/shitzen-nixos/configuration.nix
        ];
      };
    };

    packages.${system} = {
      deployIso = (nixpkgs.lib.nixosSystem {
        inherit system;
        modules = [ iso/configuration.nix ];
      }).config.system.build.isoImage;
    };
  };
}