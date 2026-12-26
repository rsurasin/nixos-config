{
  description = "Rahul's NixOS config";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-26.11";
    nixpkgs-unstable.url = "github:nixos/nixpkgs/nixos-unstable";
    home-manager = {
      url = "github:nix-community/home-manager/release-26.11";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nixos-hardware.url = "github:NixOS/nixos-hardware/master";
    hyprland = {
      url = "github:hyprwm/Hyprland";
      inputs.nixpkgs.follows = "nixpkgs-unstable";
    };
    neovim-nightly = {
      url = "github:nix-community/neovim-nightly-overlay";
      inputs.nixpkgs.follows = "nixpkgs-unstable";
    };
    claude-code.url = "github:sadjow/claude-code-nix";
    claude-statusline = {
      url = "github:rsurasin/claude-statusline";
      flake = false; # Only the source is used; built in nixos/pkgs/claude-statusline.nix
    };
    # WORKAROUND: agy-statusline is a SHA-256 git repo, which Nix can't fetch
    # yet: `github:` rejects its 64-character commit hashes ("wrong length for
    # hash algorithm 'sha1'") and `git+https:` fails with "mismatched
    # algorithms: client sha1; server sha256". GitHub's archive tarball for a
    # pinned commit works, so bump it by changing the hash in the URL and
    # running `nix flake update agy-statusline`. Switch back to
    # `github:rsurasin/agy-statusline` once Nix supports SHA-256 repos.
    agy-statusline = {
      url = "https://github.com/rsurasin/agy-statusline/archive/8283a1c6902987002ead34a549c0cec643e4df1f09908b96f5465936e2a25849.tar.gz";
      flake = false; # Only the source is used; built in nixos/pkgs/agy-statusline.nix
    };
    # agy plugin; bump with `nix flake update agentic-loop-toolkit`
    agentic-loop-toolkit = {
      url = "github:rsurasin/agentic-loop-toolkit";
      flake = false; # Only the source is used; linked in nixos/pkgs/antigravity.nix
    };
    antigravity = {
      url = "github:Hy4ri/antigravity-flake";
      inputs.nixpkgs.follows = "nixpkgs-unstable";
    };
    # WSL support
    # WSL-specific nixpkgs (26.11)
    nixpkgs-wsl.url = "github:nixos/nixpkgs/nixos-26.11";
    home-manager-wsl = {
      url = "github:nix-community/home-manager/release-26.11";
      inputs.nixpkgs.follows = "nixpkgs-wsl";
    };
    nixos-wsl = {
      url = "github:nix-community/NixOS-WSL";
      inputs.nixpkgs.follows = "nixpkgs-wsl";
    };
  };

  outputs =
    {
      self,
      nixpkgs,
      nixpkgs-wsl,
      nixpkgs-unstable,
      nixos-hardware,
      home-manager,
      home-manager-wsl,
      nixos-wsl,
      hyprland,
      neovim-nightly,
      claude-code,
      ...
    }@inputs:
    let
      user = "rahul";
      system = "x86_64-linux"; # Which OS to use

      pkgs = import nixpkgs {
        inherit system;
        config = {
          allowUnfree = true;
        };
      };
      pkgs-unstable = import nixpkgs-unstable {
        inherit system;
        config = {
          allowUnfree = true;
        };
        # waybar requires experimental features for wlr/workspaces
        overlays = [
          (self: super: {
            waybar = super.waybar.overrideAttrs (oldAttrs: {
              mesonFlags = oldAttrs.mesonFlags ++ [ "-Dexperimental=true" ];
            });
          })
        ];
      };

      # Package sets for WSL
      pkgs-wsl = import nixpkgs-wsl {
        inherit system;
        config = {
          allowUnfree = true;
          android_sdk.accept_license = true; # androidenv platform-tools (adb) in wsl-home.nix
        };
      };
      pkgs-unstable-wsl = import nixpkgs-unstable {
        inherit system;
        config = {
          allowUnfree = true;
        };
      };

      lib = nixpkgs.lib;
      lib-wsl = nixpkgs-wsl.lib;

    in
    {
      nixosConfigurations = {
        # Framework laptop with NixOS (26.11)
        framework = lib.nixosSystem {
          inherit system;
          specialArgs = {
            # Pass flake vars to external config files
            inherit user;
            inherit pkgs-unstable;
            inherit inputs;
          };
          modules = [
            ./nixos/configuration.nix
            ./hosts/framework/12th-gen-intel/hardware-configuration.nix
            inputs.nixos-hardware.nixosModules.framework-12th-gen-intel

            home-manager.nixosModules.home-manager
            {
              home-manager.backupFileExtension = "backup";
              home-manager.useGlobalPkgs = true;
              home-manager.useUserPackages = true;
              home-manager.extraSpecialArgs = {
                # Pass flake vars
                inherit user;
                inherit pkgs-unstable;
                inherit inputs;
              };
              home-manager.users.${user} = {
                imports = [ ./nixos ];
              };
            }
          ];
        };

        # WSL configuration for NixOS
        wsl = lib-wsl.nixosSystem {
          inherit system;
          pkgs = pkgs-wsl;
          specialArgs = {
            # Pass flake vars to external config files
            inherit user;
            inherit inputs;
            pkgs-unstable = pkgs-unstable-wsl;
          };
          modules = [
            nixos-wsl.nixosModules.default
            ./nixos/wsl/wsl-configuration.nix

            home-manager-wsl.nixosModules.home-manager
            {
              home-manager.backupFileExtension = "backup";
              home-manager.useGlobalPkgs = true;
              home-manager.useUserPackages = true;
              home-manager.extraSpecialArgs = {
                # Pass flake vars
                inherit user;
                inherit inputs;
                pkgs-unstable = pkgs-unstable-wsl;
              };
              home-manager.users.${user} = {
                imports = [ ./nixos/wsl/wsl-home.nix ];
              };
            }
          ];
        };
      };
    };
}
