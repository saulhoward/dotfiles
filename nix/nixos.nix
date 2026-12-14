# NixOS module: these dotfiles for named users on a headless Linux box.
#
#   imports = [ inputs.dotfiles.nixosModules.default ];
#   dotfiles.users.saul.profile = "server";
#   dotfiles.users.agent.profile = "agent";
#
# Each user gets zsh as their shell, the tools in packages.nix for their
# profile, and links in ~ to the config (what stow does on a Mac). The links
# point into /etc/dotfiles, so they stay put across deploys and a deploy
# updates the config. Packages come from the host's nixpkgs, not this flake's;
# the host must allow the unfree claude-code (nixpkgs.config.allowUnfreePredicate).
#
# Linked: zsh, vim, nvim (plugins download on first start), and for "server"
# direnv. Not linked: ghostty, zed, codex, pi, obsidian (desktop apps, or
# Saul's own agent settings). ~/.config/zsh/local.zsh is left free for
# machine-specific config, except for "agent" (below).
{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.dotfiles;
  sets = import ./packages.nix pkgs;

  # Only the config that gets linked, not the whole repo.
  src = lib.fileset.toSource {
    root = ../.;
    fileset = lib.fileset.unions [
      ../zsh
      ../vim
      ../nvim
      ../direnv
    ];
  };

  # Agents run shell commands without a terminal to answer prompts, so
  # `rm -i` and friends would refuse every rm, cp and mv that overwrites.
  agentLocal = pkgs.writeText "local.zsh" ''
    # From the dotfiles NixOS module (profile "agent"). Sourced last.
    unalias cp mv rm 2>/dev/null
  '';

  userRules =
    name: u:
    let
      user = config.users.users.${name};
      h = user.home;
      dir = path: "d ${h}/${path} 0755 ${name} ${user.group} -";
      link = path: target: "L+ ${h}/${path} - - - - ${target}";
      # each entry of a repo directory linked into a real directory in ~,
      # so local files (local.zsh) can sit beside them
      linkEach =
        repoDir: homeDir:
        [ (dir homeDir) ]
        ++ map (f: link "${homeDir}/${f}" "/etc/dotfiles/${repoDir}/${f}") (
          lib.attrNames (builtins.readDir (../. + "/${repoDir}"))
        );
    in
    [
      (dir ".config")
      (dir ".vim")
      (link ".zshenv" "/etc/dotfiles/zsh/.zshenv")
      (link ".vimrc" "/etc/dotfiles/vim/.vimrc")
      (link ".vim/prose.vimrc" "/etc/dotfiles/vim/.vim/prose.vimrc")
    ]
    ++ linkEach "zsh/.config/zsh" ".config/zsh"
    ++ linkEach "nvim/.config/nvim" ".config/nvim"
    ++ lib.optionals (u.profile == "server") (linkEach "direnv/.config/direnv" ".config/direnv")
    ++ lib.optional (u.profile == "agent") (link ".config/zsh/local.zsh" "${agentLocal}");
in
{
  options.dotfiles.users = lib.mkOption {
    default = { };
    description = "Users who get the dotfiles, by user name. The users must exist.";
    type = lib.types.attrsOf (
      lib.types.submodule {
        options = {
          profile = lib.mkOption {
            type = lib.types.enum [
              "server"
              "agent"
            ];
            default = "server";
            description = ''
              server: a person's account. zsh, vim, nvim, direnv; tools for a shell
              on a headless box, with language servers and toolchains for coding
              (packages.nix `server`).
              agent: a coding agent's account. zsh, vim, nvim; only the tools the
              config needs (packages.nix `base`); no interactive `rm -i` aliases.
              Add more with extraPackages.
            '';
          };
          extraPackages = lib.mkOption {
            type = lib.types.listOf lib.types.package;
            default = [ ];
            description = "More packages for this user.";
          };
        };
      }
    );
  };

  config = lib.mkIf (cfg.users != { }) {
    programs.zsh = {
      enable = true;
      # .zshrc runs compinit (cached) and sets the prompt; skip NixOS's versions
      enableGlobalCompInit = false;
      promptInit = "";
    };

    environment.etc.dotfiles.source = src;
    # NixOS links only some of share/ into profiles; plugins.zsh and direnvrc look here
    environment.pathsToLink = [
      "/share/zsh-autosuggestions"
      "/share/zsh-syntax-highlighting"
      "/share/nix-direnv"
    ];

    users.users = lib.mapAttrs (_: u: {
      shell = pkgs.zsh;
      packages = (if u.profile == "agent" then sets.base else sets.server) ++ u.extraPackages;
    }) cfg.users;

    systemd.tmpfiles.rules = lib.concatLists (lib.mapAttrsToList userRules cfg.users);
  };
}
