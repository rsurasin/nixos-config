{
  config,
  lib,
  pkgs,
  pkgs-unstable,
  user,
  inputs,
  ...
}:

let
  # WORKAROUND: Rex (Superlogical's terminal multiplexer) ships its CLI only as a
  # Windows binary; on Linux it is a gated, server-only beta, so there is nothing
  # to package yet. WSL interop can run rex.exe, which talks to the Windows Rex
  # server over its named pipe (REX_BLOCK reaches WSL via WSLENV, set by Rex).
  # interop.appendWindowsPath is off, so expose just this one binary as `rex`.
  # Replace with a native package once Rex supports Linux clients.
  rexExe = "/mnt/c/Users/rsura/AppData/Local/Superlogical/Rex/bin/rex.exe";
  rex = pkgs.writeShellScriptBin "rex" ''
    if [ ! -x "${rexExe}" ]; then
      echo "rex: Windows Rex CLI not found at ${rexExe}" >&2
      exit 127
    fi
    # agy runs commands on a terminal nobody types into, and rex.exe waits on it
    # forever (tested with agy 1.6.2). Piped input still goes through.
    if [ -n "''${ANTIGRAVITY_AGENT:-}" ] && [ -t 0 ]; then
      exec < /dev/null
    fi
    exec "${rexExe}" "$@"
  '';

  # Android: the emulator runs on Windows (Android Studio), where it gets the
  # GPU and the hypervisor; adb, Expo and Claude run here. With mirrored
  # networking WSL shares Windows' localhost, so this adb talks to the Windows
  # adb server on 127.0.0.1:5037 (adb only checks the protocol version, 41, so
  # the platform-tools releases need not match).
  androidSdk =
    (pkgs.androidenv.composeAndroidPackages {
      includeEmulator = false;
      includeSystemImages = false;
      includeNDK = false;
      platformVersions = [ ];
      buildToolsVersions = [ ];
      cmakeVersions = [ ];
    }).androidsdk;

  # interop.appendWindowsPath is off, so reach the Windows emulator by path.
  # `avd` starts the given AVD (default Pixel_10_Pro) detached; `avd -list-avds`
  # lists them.
  emulatorExe = "/mnt/c/Users/rsura/AppData/Local/Android/Sdk/emulator/emulator.exe";
  avd = pkgs.writeShellScriptBin "avd" ''
    if [ ! -x "${emulatorExe}" ]; then
      echo "avd: Windows Android emulator not found at ${emulatorExe}" >&2
      exit 127
    fi
    case "''${1:-}" in
      -*) exec "${emulatorExe}" "$@" ;;
    esac
    name="''${1:-Pixel_10_Pro}"
    [ $# -gt 0 ] && shift
    setsid "${emulatorExe}" -avd "$name" "$@" >/dev/null 2>&1 < /dev/null &
    echo "avd: starting $name on Windows"
  '';
  # The emulator is a Windows process, so it loads Expo's exp://<LAN IP>:8081
  # URL through Windows' own LAN IP. In mirrored networking that only reaches
  # Metro here with `hostAddressLoopback=true` under [experimental] in
  # C:\Users\rsura\.wslconfig (set outside this repo).
in
{
  imports = [
    ../pkgs/claude.nix # Claude Code extras (statusline)
    ../pkgs/antigravity.nix # Antigravity CLI extras (statusline)
  ];

  home = {
    username = "${user}";
    homeDirectory = "/home/${user}";

    stateVersion = "24.11"; # Don't touch

    # Expo looks for adb under $ANDROID_HOME/platform-tools
    sessionVariables.ANDROID_HOME = "${androidSdk}/libexec/android-sdk";
    # Keep Maestro from sending usage analytics
    sessionVariables.MAESTRO_CLI_NO_ANALYTICS = "1";

    packages = with pkgs; [
      # Dev Tools
      fish # Shell
      starship # Shell Prompt
      neovim # Editor
      tmux # Terminal Multiplexer
      fzf # Fuzzy Finder
      bat # cat replacement
      ripgrep # grep replacement
      fd # find replacement
      eza # ls replacement
      tealdeer # Simplified man pages
      tree # Show file structure
      fpp # Presents files for selection
      yazi # File manager
      gcc # GNU Compiler Collection
      gnumake # Controls the generations of executables
      cmake # Cross-platform open-source build system generator
      git-crypt # Encryption for git
      gh # GitHub CLI tool
      zoxide # Smarter cd

      pkgs-unstable.tree-sitter # Parser Generator Tool
      pkgs-unstable.nodejs # JS runtime environment
      inputs.claude-code.packages.${pkgs.stdenv.hostPlatform.system}.claude-code # Claude AI Agent; Using native installer
      inputs.antigravity.packages.${pkgs.stdenv.hostPlatform.system}.antigravity-cli # Google Antigravity CLI (agy)
      rex # Rex multiplexer CLI (wraps the Windows rex.exe, see above)
      androidSdk # adb & friends for Expo; talks to the Windows emulator (see above)
      avd # Start a Windows Android emulator from WSL
      maestro # Mobile UI flows; `maestro mcp` lets Claude drive the emulator

      # Utilities
      btop # System Monitoring

      # Language Servers
      rust-analyzer
      pyright
      lua-language-server
      typescript-language-server
      vscode-langservers-extracted # eslint, html, css, & json
      dockerfile-language-server
      yaml-language-server
      gopls
      nil # lsp for nix
      # TODO: Package graphql-language-service-cli
    ];
  };

  programs = {
    # Let Home Manager install and manage itself
    home-manager.enable = true;

    # Fish config
    fish.enable = true;
    fish.shellInit = builtins.readFile ../../home/config/fish/config.fish;

    # Fish autocomplete
    man.generateCaches = true;

    # Fish plugins
    fish.plugins = [
      {
        # base16 themes work w/ tmux
        # BUG: https://github.com/tomyun/base16-fish/issues/7
        name = "base16-fish";
        src = pkgs.fetchFromGitHub {
          owner = "rsurasin";
          repo = "base16-fish";
          rev = "880e650b94c8459c9aa5559ec715e5540a7fa661";
          sha256 = "NUYm4qPyC4L/poE+hwyxfC5MnNhfEx1RBmRhb2XnVKc=";
        };
      }
    ];

    # Starship Prompt
    starship.enable = true;

    # Tmux
    tmux.enable = true;
    tmux.extraConfig = builtins.readFile ../../home/tmux.conf;

    bat = {
      enable = true;
      config = {
        theme = "Catppuccin-mocha"; # Themes: gruvbox-dark, Dracula
      };
      themes = {
        # Name needs to match w/ theme above
        Catppuccin-mocha = {
          src = pkgs.fetchFromGitHub {
            owner = "catppuccin";
            repo = "bat";
            rev = "ba4d16880d63e656acced2b7d4e034e4a93f74b1";
            sha256 = "6WVKQErGdaqb++oaXnY3i6/GuH2FhTgK0v4TN4Y0Wbw=";
          };
          file = "/Catppuccin-mocha.tmTheme";
        };
      };
    };
  };

  # One ssh-agent per boot, as a systemd user service on
  # $XDG_RUNTIME_DIR/ssh-agent; Home Manager sets SSH_AUTH_SOCK in fish and
  # bash. The key isn't added at startup, since that would need the passphrase
  # stored somewhere: ~/.ssh/config's AddKeysToAgent adds it on the first
  # ssh/git push after boot, which asks for the passphrase once.
  services.ssh-agent.enable = true;

  # Fish config (functions)
  home.file.".config/fish/functions/fzf_key_bindings.fish".source =
    ../../home/config/fish/functions/fzf_key_bindings.fish;

  # Starship config
  home.file.".config/starship.toml".source = ../../home/config/starship.toml;

  # Tmux config
  home.file.".tmux.conf".source = ../../home/tmux.conf;

  # Gitconfig
  # home.file.".gitconfig".source = ../../home/gitconfig;

  # Neovim config
  home.file.".config/nvim".source = ../../home/config/nvim;
  home.file.".config/nvim".recursive = true;
}
