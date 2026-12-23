{
  self,
  pkgs,
  inputs,
  ...
}:
{
  nix = {
    enable = true;
    package = pkgs.lixPackageSets.stable.lix;
    gc = {
      automatic = true;
      interval = {
        Weekday = 0;
        Hour = 0;
        Minute = 0;
      };
      options = "--delete-older-than 7d";
    };
    settings = {
      experimental-features = [
        "nix-command"
        "flakes"
      ];
      warn-dirty = false;
      # Auto-GC during builds when free disk drops below 20 GB, until 50 GB is free
      min-free = 20 * 1024 * 1024 * 1024;
      max-free = 50 * 1024 * 1024 * 1024;
      substituters = [
        "https://nix-community.cachix.org"
        "https://tweag-nickel.cachix.org"
        "https://cache.lix.systems"
      ];
      trusted-public-keys = [
        "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
        "tweag-nickel.cachix.org-1:GIthuiK4LRgnW64ALYEoioVUQBWs0jexyoYVeLDBwRA="
        "cache.lix.systems:aBnZUw8zA7H35Cz2RyKFVs3H4PlGTLawyY5KRbvJR8o="
      ];
    };
    optimise.automatic = true;
    registry = {
      # This makes 'nix shell u#pkg' work
      u.flake = inputs.nixpkgs-unstable;

      # Optional: Pin 'nixpkgs' to your flake's stable input too
      # This ensures 'nix shell nixpkgs#pkg' uses your local lockfile version
      nixpkgs.flake = inputs.nixpkgs;

      # Shared root flake: projects use `inputs.root.url = "flake:root"` and
      # `inputs.nixpkgs.follows = "root/nixpkgs"` so nixpkgs is pinned in one place
      root.to = {
        type = "path";
        path = "/Users/sefe/.config/nix-darwin";
      };
    };
  };
  # The default Nix build user group ID was changed from 30000 to 350.
  #You are currently managing Nix build users with nix-darwin, but your
  #nixbld group has GID 30000, whereas we expected 350.
  ids.gids.nixbld = 30000;

  nixpkgs = {
    config.allowUnfree = true;
    overlays = [ self.outputs.overlays.unstable-packages ];
    # The platform the configuration will be used on.
    hostPlatform = "aarch64-darwin";
  };

  environment = {
    systemPackages = with pkgs; [
      vim
      mtr-gui
      # pkgs.openmoji-color # font with openmoji emojis
      home-manager
      yq-go
      nix-search-cli
      less
    ];
    # these shells are configured for nix
    # this edits the shells listed in /etc/shells
    # if you want to chch -s a shell it has to be in there
    shells = [
      pkgs.bashInteractive
      pkgs.zsh
      pkgs.fish
    ];
  };

  fonts.packages = with pkgs; [
    nerd-fonts.monaspace
  ];

  # check `darwin-rebuild changelog`
  system = {
    primaryUser = "sefe";
    stateVersion = 5;
    configurationRevision = self.rev or self.dirtyRev or null;

    # can be found by running: `defaults find ${word}`
    defaults.CustomUserPreferences = {
      "com.apple.WindowManager" = {
        EnableTiledWindowMargins = 0;
      };
      "com.apple.dock" = {
        no-bouncing = true;
        mru-spaces = false; # do not re-arrange spaces based on usage

        # Disable Hot Corners
        wvous-tl-corner = 0; # Top-left
        wvous-tr-corner = 0; # Top-right
        wvous-bl-corner = 0; # Bottom-left
        wvous-br-corner = 0; # Bottom-right
      };
      "com.microsoft.autoupdate2" = {
        # UI checkbox only toggles AutomaticDownload <-> AutomaticCheck; it never
        # stops the background check itself (LaunchAgent still wakes every 2h).
        # "Manual" is the only value that actually silences it; UI can't set it.
        HowToCheck = "Manual";
        # HowToCheck=Manual alone still lets MAU launch itself (checking for its
        # own update) whenever Teams/Outlook/Word start - and those are login
        # items, so it reappears on every restart/login regardless of HowToCheck.
        # This is the actual trigger; default is true. Confirmed via
        # https://mosen.github.io/profiledocs/custom/microsoft-autoupdate2.html
        StartDaemonOnAppLaunch = false;
      };
      "NSGlobalDomain" = {
        "ApplePressAndHoldEnabled" = true;
        "InitialKeyRepeat" = 15;
        "KeyRepeat" = 2;
      };
    };

    # normally you would need to logout login so preferences take effect
    # this was previously under .postUserActivation; not sure if it still works like this
    activationScripts.text = ''
      # Following line should allow us to avoid a logout/login cycle
      /System/Library/PrivateFrameworks/SystemAdministration.framework/Resources/activateSettings -u
    '';
  };

  # The CLI daemon uses utun instead of requiring a system extension.
  services.tailscale.enable = true;

  # Add ability to used TouchID for sudo authentication
  security.pam.services.sudo_local.touchIdAuth = true;

  # homebrew should be used for GUI applications
  homebrew = import ./homebrew.nix;

  users.users.sefe = {
    name = "sefe";
    home = "/Users/sefe";
    shell = pkgs.fish;
  };

  users.users.private = {
    name = "private";
    home = "/Users/private";
  };

  # https://nixos.wiki/wiki/Command_Shell
  programs = {
    # Create /etc/zshrc that loads the nix-darwin environment.
    zsh.enable = true;
    fish.enable = true;
  };
}
