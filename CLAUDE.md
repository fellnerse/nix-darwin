# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Overview

This is a nix-darwin + home-manager configuration for an Apple Silicon MacBook Pro, plus a standalone home-manager profile for `herdr` (a Debian LXC on the home Proxmox server - see `docs/infrastructure/herdr-server.md`). It manages system configuration, user dotfiles, and package installations declaratively through Nix flakes.

## Git workflow

Only the owner works on this repo: commit and push straight to `main`. No pull requests, no feature branches.

## Common Commands

```bash
mise run check          # Validate configuration without building
mise run build          # Build system without switching
mise run system         # Build and switch system config (requires sudo)
mise run user           # Switch home-manager for current user
mise run deploy-herdr   # Deploy home-manager profile to herdr from GitHub
mise run update         # Update all flake inputs
mise run update-unstable    # Update only nixpkgs-unstable
mise run update-claude      # Update claude-code (from nixpkgs master)
mise run gc             # Garbage collect old generations
```

Always run `mise run check` before applying changes. Use `mise run user` for home-manager-only changes (safer, no sudo needed).

## Architecture

```
flake.nix                           # Entry point - defines inputs, outputs, overlays
├── hosts/mbp/
│   ├── configuration.nix           # System-level: packages, fonts, macOS defaults, users
│   └── homebrew.nix               # Homebrew casks and App Store apps
└── home-manager/
    ├── common.nix                  # Shared user config: shell, git, editors, CLI tools (macOS-only - launchd, copyApps; do not import into herdr)
    ├── home.nix                    # "sefe" user - imports common.nix + work settings + sefe-only claude.nix opt-ins (atlassian MCP, ai-tooling-marketplace)
    ├── home-private.nix            # "private" user - imports common.nix + personal settings
    ├── home-herdr.nix              # "herdr" (root, Linux, no nix-darwin) - imports only claude.nix, no common.nix/omp.nix
    └── claude.nix                  # Claude Code config; exposes options.claude.{mcpServers,settings} so profiles can add keys without every profile inheriting them

## Documented Solutions

`docs/solutions/` — documented solutions to past problems (bugs, best practices, workflow patterns), organized by category with YAML frontmatter (`module`, `tags`, `problem_type`). Relevant when implementing or debugging in documented areas.
```

### Key Patterns

- **Unstable packages**: Access via `pkgs.unstable.*` (overlay defined in flake.nix)
- **Multi-user**: `home.nix`/`home-private.nix` share `common.nix` (macOS-only); `home-herdr.nix` (Linux/root) shares only the cross-platform `claude.nix`, not `common.nix`
- **Per-profile Claude Code config**: `claude.nix` declares `options.claude.mcpServers`/`options.claude.settings` with shared defaults (context7 MCP, telemetry opt-out, model routing env); a profile file adds its own keys (e.g. `home.nix`'s `atlassian` MCP server) and home-manager merges them - no profile has to redeclare the whole set
  - **Native copyApps**: Home Manager copies real `.app` bundles to `~/Applications/Home Manager Apps` for Spotlight/Dock compatibility
- **Herdr desktop app (sheep theme)**: `home-manager/herdr-app.nix` (imported by `home.nix` and `home-private.nix`) installs `herdr-app/` (theme, bleat, `flock` mod) into `~/.config/herdr-app` on activation. Files are *copied*, not symlinked (Herdr rejects mod modules that resolve into the Nix store), so edits reach the app on `mise run user`. `layouts/sheep.json` is derived with `jq` from Herdr's own `main` layout, and only the `sounds` key of `settings.json` is merged. New files under `herdr-app/` must be `git add`ed or flake eval can't see them. If Herdr keeps a stale "theme not found" error after a switch, run `herdr-app do layout.switch` to `main` and back.

## Where to Make Changes

| Task                                          | File                                                                                                                                                  |
| --------------------------------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------- |
| Add system package                            | `hosts/mbp/configuration.nix` → `environment.systemPackages`                                                                                          |
| Add user program                              | `home-manager/common.nix` → `home.packages` or `programs.*`                                                                                           |
| Add Homebrew cask/app                         | `hosts/mbp/homebrew.nix`                                                                                                                              |
| Change macOS defaults                         | `hosts/mbp/configuration.nix` → `system.defaults`                                                                                                     |
| Modify shell config                           | `home-manager/common.nix` → `programs.fish`                                                                                                           |
| Change git settings                           | `home-manager/common.nix` (shared) or user-specific files (overrides)                                                                                 |
| Change herdr's Claude Code config             | `home-manager/home-herdr.nix` / `home-manager/claude.nix` - never `common.nix` (macOS-only, breaks eval on Linux)                                     |
| Change the Herdr app's look (sheep, theme)    | `herdr-app/` (theme, `mods/flock/`) and `home-manager/herdr-app.nix`; never edit `~/.config/herdr-app` directly, activation overwrites it       |
| Add an MCP server/setting to one profile only | `options.claude.mcpServers`/`options.claude.settings` in that profile's file (see `home.nix`'s `atlassian` entry), not `claude.nix`'s shared defaults |

## Troubleshooting

- **Configuration errors**: Run `mise run check` to see detailed error messages
- **Rollback**: Use `darwin-rebuild --rollback` or `home-manager generations` to switch back
