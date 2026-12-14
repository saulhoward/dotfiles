# Command-line tools for every machine, installed as one package into the nix profile.
# The tools themselves are listed in packages.nix.
#   first time:  nix profile add ~/dotfiles/nix
#   update all:  nix flake update --flake ~/dotfiles/nix && nix profile upgrade --all
#   add a tool:  add it to packages.nix, then `nix profile upgrade --all`
{
  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";

  outputs = { nixpkgs, ... }:
    let
      systems = [ "aarch64-darwin" "x86_64-darwin" "aarch64-linux" "x86_64-linux" ];
      # unfree packages must be allowed by name
      unfree = [ "1password-cli" "claude-code" ];
      forAll = f: nixpkgs.lib.genAttrs systems (system: f (import nixpkgs {
        inherit system;
        config.allowUnfreePredicate = pkg: builtins.elem (nixpkgs.lib.getName pkg) unfree;
      }));
    in {
      packages = forAll (pkgs: let sets = import ./packages.nix pkgs; in {
        # everything, for a Mac (or a Linux desktop)
        default = pkgs.buildEnv { name = "dotfiles-tools"; paths = sets.workstation; };
        # for a Linux box without NixOS: `nix profile add ~/dotfiles/nix#server`
        server = pkgs.buildEnv { name = "dotfiles-server-tools"; paths = sets.server; };
      });

      # NixOS: tools and config for named users on a headless box. See nixos.nix.
      nixosModules.default = import ./nixos.nix;
    };
}
