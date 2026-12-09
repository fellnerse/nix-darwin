{
  enable = true;
  user = "private";
  greedyCasks = false;
  onActivation = {
    # updates homebrew packages on activation,
    # can make darwin-rebuild much slower (otherwise i'd forget to do it ever though)
    autoUpdate = true;
    upgrade = true;
    cleanup = "uninstall";
    # brew bundle install --cleanup now requires --force in newer Homebrew versions
    extraFlags = [ "--force" ];
  };
  brews = [
    "baobab"
    "can1357/tap/omp" # oh-my-pi coding agent CLI, not packaged in nixpkgs
    # herdr agent multiplexer. nixpkgs has it, but lags (0.7.5 vs 0.8.2 upstream) and
    # the client must match the herdr server it attaches to (LXC 101 on pve, stable
    # channel). Homebrew core tracks upstream stable, so both ends stay in step.
    "herdr"
    "docker-credential-helper"
    "glib"
    "mole"
  ];
  casks = [
    # "bitwarden" the cask version does not support fingerprint auth enymore
    "bambu-studio"
    "ghostty"
    "imageoptim"
    "jetbrains-toolbox"
    "maccy"
    "localsend"
    "obsidian"
    "okta-verify"
    "stablyai/orca/orca" # Orca ADE (parallel coding agents in worktrees); bare "orca" is an unrelated plotly cask
    "signal"
    "slack"
    "spotify"
    "steam"
    "sublime-text"
    "music-decoy"
    "zed"
    "zen"
  ];
  # NOTE: Do NOT re-add `masApps = { ... }` / the `mas` brew here.
  # Mac App Store apps (Bitwarden, WhatsApp, Windows App, WireGuard, Slack, ...)
  # are intentionally managed manually via the App Store. `mas` integration kept
  # breaking `darwin-rebuild switch` on a regular basis:
  #   - "Failed to change ownership ... Operation not permitted" on
  #     root-owned/protected apps (Microsoft Office, AdGuard, etc.)
  #   - mas-installed apps clashing with the same app as a cask (Slack), leaving
  #     a root-owned /Applications/*.app that blocked cask upgrades
  #   - flaky "Failed to find pkg to update" errors that needed manual retries
  # The manual App Store workflow is boring but reliable. Leave it that way.
}
