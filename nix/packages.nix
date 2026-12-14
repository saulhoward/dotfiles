# Command-line tools, in four sets. A Mac gets all of them (flake.nix,
# packages.default); a Linux server gets fewer (nixos.nix).
#   base:        what the zsh and nvim config need; enough for an agent VM
#   dev:         language servers, treesitter, toolchains
#   server:      base + dev, plus what a person wants in a shell on a headless box
#   workstation: everything: server plus desktop and personal tools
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

    # ai (nixpkgs' wrapper turns off its self-updater: update with the flake)
    claude-code

    # utils
    tree
  ]
  # so Ghostty works over ssh (macOS already knows xterm-ghostty)
  ++ lib.optional stdenv.hostPlatform.isLinux ghostty.terminfo;

  server = base ++ dev ++ [
    direnv
    nix-direnv
    difftastic
    lazygit
    wget
  ];

  # coding: language servers, treesitter, toolchains
  dev = [
    # treesitter parsers are built on first nvim start (needs this and a C compiler)
    tree-sitter

    # language servers (enabled in nvim/init.lua)
    gopls
    pyright
    typescript-language-server
    zls

    mergiraf

    # languages (per-project versions: `use flake` in .envrc)
    go
    nodejs
    uv
    zig
  ]
  # macOS has a C compiler already (Xcode command line tools)
  ++ lib.optional stdenv.hostPlatform.isLinux gcc;

  workstation = server ++ [
    stow

    # ai
    pi-coding-agent

    # utils
    _1password-cli
    leaf-markdown-viewer
  ]
  # GNU coreutils as g-prefixed commands (gls etc.), leaving macOS's BSD ones alone
  ++ lib.optional stdenv.hostPlatform.isDarwin coreutils-prefixed;
}
