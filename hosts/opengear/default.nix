{ config, lib, pkgs, ... }:

{
  home = {
    username = "ben";
    homeDirectory = "/Users/ben";
    stateVersion = "23.05";
  };

  home.sessionVariables = {
    # This is used in nix home manager shell aliases.
    HOME_MANAGER_PROFILE = "ben@opengear";
  };

  # Aliases common across all shells.
  home.shellAliases = {

    # Mount/unmount the Opengear releases share.
    "releases.mount" = ''sudo mount -t nfs -o resvport,locallocks alexandria.bne.opengear.com:/srv/releases "$HOME/releases"'';
    "releases.umount" = ''sudo umount "$HOME/releases"'';

    # Global Protect, everyone's friend. Easily enable/disable it.
    "gp.disable" = "launchctl unload /Library/LaunchAgents/com.paloaltonetworks.gp.pangp*";
    "gp.enable" = "launchctl load /Library/LaunchAgents/com.paloaltonetworks.gp.pangp*";
  };

  # Source `opengear.plugin.zsh` if it exists, adding some helpers for Opengear
  # development.
  programs.zsh.initContent = lib.mkIf config.programs.zsh.enable (lib.mkAfter ''
    # Functions and helpers for NGCS.
    opengear_plugin="$HOME/work/src/og-env/scripts/opengear.plugin.zsh"
    [[ -r "$opengear_plugin" ]] && source "$opengear_plugin"
  '');

  programs.home-manager.enable = true;

  imports = map (x: ../.. + x) [
    /modules/home
    /modules/home/darwin
    /hosts/opengear/ssh.nix
    /hosts/opengear/firefox.nix
    /hosts/opengear/finder.nix
  ];

  # Homebrew additions specific to Opengear
  homebrew = {
    taps = lib.mkAfter [
      "atlassian/homebrew-acli"
      "messense/macos-cross-toolchains"
      "opengear/tap"
    ];
    brews = lib.mkAfter [
      "atlassian/homebrew-acli/acli"  # Atlassian CLI.
      "awscli"                        # AWS command-line interface
      "messense/macos-cross-toolchains/aarch64-unknown-linux-gnu"   # Linux AArch64 cross compiler
      "messense/macos-cross-toolchains/arm-unknown-linux-gnueabihf" # Linux ARM hard-float cross compiler
      "messense/macos-cross-toolchains/x86_64-unknown-linux-gnu"    # Linux x86_64 cross compiler
      "freerdp"                       # A Remote Desktop Protocol Implementation
      "step"                          # Crypto and x509 Swiss-Army-Knife
      "telnet"                        # User interface to the TELNET protocol
      "squashfs"                      # Compressed read-only file system for Linux
      "protobuf"                      # Protocol buffers (Google's data interchange format)
    ];
    casks = lib.mkAfter [
      "slack"
      "wireshark-app"
    ];
  };

  # The opengear/tap needs authenticated access which is configured using `gh
  # auth`. The token is (likely) in the macos keychain which brew probably can't
  # read, so it needs to be passed in via an environmental variable.
  #
  # Generate a secondary Brewfile only when GitHub HTTPS auth is available.
  home.activation.opengearTapBrewfile = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    brewfile="$HOME/.Brewfile.opengear-tap"
    gh_bin="${pkgs.gh}/bin/gh"

    if [ -x "$gh_bin" ] && [ "$("$gh_bin" config get git_protocol -h github.com 2>/dev/null)" = "https" ]; then
      cat > "$brewfile" <<'EOF'
tap "opengear/tap"
cask "opengear/tap/ydev", trusted: true
EOF
      HOMEBREW_GITHUB_API_TOKEN="$($gh_bin auth token)" \
        /opt/homebrew/bin/brew bundle --no-upgrade --force --file "$brewfile"
    else
      echo "NOTE brew needs github authentication for opengear/tap. Run:"
      echo ">> gh auth login --hostname github.com --git-protocol https"
      rm -f "$brewfile"
    fi
  '';
}
