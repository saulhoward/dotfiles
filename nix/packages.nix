# Command-line tools, in three sets. A Mac gets all of them (flake.nix,
# packages.default); a Linux server gets fewer (nixos.nix).
#   base:        what the zsh and nvim config need; enough for an agent VM
#   server:      base, plus what a person wants in a shell on a headless box
#   workstation: everything else: language servers, toolchains, desktop tools
pkgs:
with pkgs;
rec {
  base = [
    # shell
    tmux
    zsh-autosuggestions
    zsh-syntax-highlighting

    # editor
    neovim
    fd
    fzf # fzf-lua
    ripgrep # fzf-lua live grep

    # git
    gh
    python3 # git cleanup and gcleanup
    lsof # detect active build caches before cleanup

    # utils
    tree
  ]
  # so Ghostty works over ssh (macOS already knows xterm-ghostty)
  ++ lib.optional stdenv.hostPlatform.isLinux ghostty.terminfo;

  server = base ++ [
    direnv
    nix-direnv
    difftastic
    lazygit
    wget
  ];

  workstation = server ++ [
    stow

    # treesitter parsers are built on first nvim start (needs this and a C compiler)
    tree-sitter

    # language servers (enabled in nvim/init.lua)
    gopls
    pyright
    typescript-language-server
    zls

    mergiraf

    # ai
    pi-coding-agent

    # utils
    _1password-cli
    leaf-markdown-viewer

    # languages (per-project versions: `use flake` in .envrc)
    go
    nodejs
    uv
    zig
  ]
  # GNU coreutils as g-prefixed commands (gls etc.), leaving macOS's BSD ones alone
  ++ lib.optional stdenv.hostPlatform.isDarwin coreutils-prefixed;
}
