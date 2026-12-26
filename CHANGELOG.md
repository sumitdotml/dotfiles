# Changelog

All notable changes to this dotfiles repo are recorded here.

## 2026-12-26

### Added

- Added a compute rule to the global instructions in `agents/clarity.md`, copied to `codex/AGENTS.md`, so agents running at the same time share the Mac: one model job at a time, a cap on CPU-heavy jobs, shared model and package downloads, and cleanup at the end. Re-run `install.sh` to pick it up.

## 2026-12-16

### Added

- Added one clarity rule for anything a person reads or clicks, kept in `agents/clarity.md` and given to every coding agent as global instructions: Claude Code through `cc/CLAUDE.md`, Antigravity through `agy/GEMINI.md` (both link to it), and Codex through `codex/AGENTS.md`, which carries a copy because Codex can't import another file.
- Added a Codex step to `install.sh` for `~/.codex/AGENTS.md`. It warns when the copy in `codex/AGENTS.md` no longer matches `agents/clarity.md`.

### Changed

- `install.sh` no longer replaces a global instruction file a machine already has. With no file, it links ours as before. With the machine's own file, it keeps it and puts our text at the top between `dotfiles:start` / `dotfiles:end` markers; a later run replaces only that part, so nothing is added twice. A file that links somewhere else is left alone with a warning.

## 2026-11-25

### Added

- Added inlay hints in Neovim, the grey parameter names the language server shows inside function calls, for Python, TypeScript, C, C++ and CUDA. `Space t h` turns them on and off. CUDA files need a `.clangd` that points at a CUDA install.
- Added highlighting of every other use of the symbol under the cursor once the cursor rests for 300 ms, the same as coc does in Vim. `Space t r` turns it on and off.

### Changed

- Switched Neovim's Python language server from pyright to basedpyright, because pyright sends no inlay hints. It is installed with `uv tool install basedpyright`, since Mason's install fails to set up pip under Python 3.14. Type checking stays at `basic`, as in Vim. basedpyright shows no hint for positional-only parameters such as `range(stop)`, which Vim's coc-pyright does show.

## 2026-11-22

### Added

- Added an Antigravity CLI statusline, symlinked to `~/.gemini/antigravity-cli/statusline.sh` by `install.sh`. It shows the same layout as Claude Code, with 5-hour and weekly quotas plus Vim mode and cycle mode on the line below.

### Changed

- Moved the shared statusline layout code into `agents/statusline-lib.sh` so Claude Code and Antigravity CLI share it while parsing their own inputs, and added the CLI version to both.

## 2026-11-10

### Added

- Added a Claude Code statusline, symlinked to `~/.claude/statusline.sh`, showing the folder, model, context and what is left of the plan: 5-hour and weekly limits on Pro, Max or Ultra, and usage credits on Enterprise.

  ![Claude Code statusline on Pro and Enterprise](/assets/claude-statusline.png)

## 2026-11-04

### Added

- Added a live Markdown view in Neovim: formatted text in the buffer you edit, bigger H1 to H3 headings with a GitHub-style line under H1 and H2, bold headings at every level, and inline images in Kitty, Ghostty and Rex that fill the text width. Lines with links wrap by what is on screen, and the cursor line shows the raw Markdown to edit. `Space m r` switches to source.
- Added ImageMagick to the installer's dependencies, for images in Markdown files. Images bigger than 1920 px are shrunk before they are shown, so a page of large screenshots does not run Rex out of image memory.

### Changed

- Moved the file name, file type, diagnostics, pomo timer and search count from the top bar to the statusline, with the file name first and its folder dimmed after it.

## 2026-11-03

### Added

- Added a Rex config ported from tmux, with a copy mode that opens scrollback in nvim and shortcuts for opening Claude Code or Codex.

### Changed

- Made AeroSpace's Alt+Enter open Rex instead of Ghostty.

## 2026-11-01

### Changed

- Renumbered AeroSpace workspaces by monitor, with 1–4 on the main display and 5–6 on the built-in one, and moved Spotify to workspace 5.
- Sent Helium windows from the misc profile to their own workspace, 4, on the main display.

## 2026-10-25

### Added

- Added a Spotify now-playing widget to sketchybar that shows the album cover, lists every artist, and scrolls long titles.

### Fixed

- Fixed sketchybar scripts hanging indefinitely when the AeroSpace CLI stopped responding.
- Fixed the sketchybar glass background covering only half the bar on standard-density displays.
- Fixed the sketchybar volume icon staying muted after a quick mute and unmute, and the app name turning lowercase after a reload.
- Kept the last sketchybar weather reading through network failures, and fetched weather over HTTPS.

## 2026-10-23

### Added

- Added a read-only Tailscale widget to sketchybar that shows the exit-node state.
- Added a frosted-glass sketchybar background rendered from the current wallpaper, with a plain tint as fallback.
- Added per-monitor workspace placement to sketchybar for a second display.

### Changed

- Redesigned sketchybar without pills, with workspace numerals, the app name and clock beside the notch, and cooler Catppuccin accents.
- Dropped the clock and language icons and added a month and middle dot to the clock.

### Fixed

- Fixed sketchybar vertical alignment and spacing, including clipped Tailscale symbols.

## 2026-10-04

### Fixed

- Located the sketchybar weather widget by city-level IP geolocation, so it no longer falls back to a country-center point when wttr.in only resolves the country.

## 2026-08-18

### Fixed

- Switched Neovim Python formatting from Ruff lint autofixes to the Ruff formatter.
- Kept Ghostty tabs aligned at full width under AeroSpace using a zero-padding accordion layout.

## 2026-07-14

### Changed

- Standardized C, C++, and CUDA formatting at 150 columns, with editor rulers at 80, 120, and 150.
- Added an installer-managed global clang-format configuration.

## 2026-06-28

### Added

- Added a separate macOS desktop installer for the AeroSpace, sketchybar, JankyBorders, and menubar helper configs.
- Added source-managed AeroSpace, sketchybar, JankyBorders, and menubar helper files.
- Added the Catppuccin landscape wallpaper collection and credits for macOS desktop/lockscreen rotation.
- Added LaunchAgent-backed daily wallpaper rotation for the macOS desktop and lockscreen.

### Changed

- Documented the macOS desktop setup as an optional path outside the main installer.
- Tuned AeroSpace gaps, keybindings, and workspace placement for the macOS desktop setup.
- Improved sketchybar front-app and weather widgets for cleaner reload behavior.
- Rebuild macOS helper binaries when their source files are newer than the existing outputs.
- Applied the rotating macOS theme from the desktop installer.

## 2026-06-24

### Changed

- Updated Neovim plugin lockfile pins.

### Fixed

- Replaced the deprecated `client.supports_method()` call in the Neovim formatter mapping with `client:supports_method()`.

## 2026-06-18

### Changed

- Set Neovim C formatting to use a 100-column clang-format style via null-ls.

## 2026-06-01

### Added

- Added global Codex writing preferences in `codex/AGENTS.md` for clearer, more reader-friendly docs and research notes.

### Changed

- Updated `install.sh` so Homebrew-managed Neovim installs are upgraded with Homebrew first, while missing or non-Homebrew Neovim installs continue to use the official GitHub release archive path.
- Added a Homebrew uninstall prompt before falling back to the official Neovim release archive when the active Homebrew `nvim` would otherwise shadow the official install.
- Polished the tmux SSH badge spacing in the main `.tmux.conf` file, switched it to the Catppuccin Mocha sapphire palette, and tightened the left status length.
- Moved the tmux Catppuccin `#W` window-name override into `.tmux.conf` so the installer no longer edits plugin files.

## [0.2.0] - 2026-05-31

### Changed

- Reworked `install.sh` into an interactive installer that asks before setting up dependencies, config symlinks, and the tmux Catppuccin theme customization.
- Made config symlinking explicit for Neovim, tmux, Ghostty, Kitty, and Vim while leaving `zsh` and `cc` files unmanaged by the installer.
- Raised the Neovim requirement for this branch to `>= 0.12.0` and added guidance to use the older branch for `<= 0.11` setups.
- Switched Neovim installation to the official GitHub release archive instead of requiring Homebrew.
- Kept `tree-sitter` installation on the official GitHub release binary path.
- Unified `tree-sitter-cli` install into a single curl-based path for macOS and Linux (`install_tree_sitter_cli`), with `uname -m` arch detection for `x64`/`arm64` and an explicit failure if `tree-sitter` is not on `PATH` after the install completes.
- Made tmux and git dependency setup platform-aware:
  - macOS uses Homebrew or MacPorts for tmux when available, with Homebrew installation offered only when needed.
  - Linux uses the detected system package manager (`apt`, `dnf`, `yum`, or `pacman`) for tmux and git.
  - macOS git setup uses Apple's Xcode Command Line Tools prompt when git is missing.
- Preserved the tmux Catppuccin `#T` to `#W` window-name customization and made it idempotent when already applied.

### Fixed

- Made repeated config setup safer by leaving already-correct symlinks untouched instead of backing them up and recreating them every run.
- Replaced the previous `sort -V` Neovim version comparison with a shell-native comparison that works on default macOS.

## [0.1.0] - 2026-05-29

### Changed

- Updated `nvim-treesitter` usage for the `main` branch API:
  - Renamed the eager parser list to `bootstrap_parsers`.
  - Removed startup-time installation of the entire parser list.
  - Added lazy per-file parser installation for supported filetypes that are opened before their parser is installed.
  - Removed stale `jsonc` parser installation; `jsonc` filetypes are handled by the `json` parser.
- Expanded the Treesitter bootstrap parser list with common web, infra, and application languages including `ini`, `jinja`, `json5`, `jsonnet`, `just`, `kotlin`, `latex`, `mermaid`, `nix`, `php`, `prisma`, `ruby`, `scss`, `svelte`, `terraform`, and `vue`.
- Updated Telescope from the old `0.1.8` tag to the semver range `^0.2.0`, currently resolving to `v0.2.2`.
- Removed the temporary Telescope preview workaround after upgrading to a Telescope version that uses Neovim core Treesitter APIs instead of the removed `nvim-treesitter.parsers.ft_to_lang` API.

### Fixed

- Documented the parser/tooling expectations introduced by lazy Treesitter parser installation and Telescope `live_grep`.
- Resolved the Telescope preview compatibility issue caused by the removed `nvim-treesitter.parsers.ft_to_lang` API.

### Requirements

- `tree-sitter` must be available on `PATH` for Treesitter parser builds.
- `rg` must be available on `PATH` for Telescope `live_grep` (`<leader>fg`).

### Migration Notes

- After switching to the `nvim-treesitter` `main` branch API, existing parser caches may need to be rebuilt if parser and query revisions are out of sync.
- Older Linux distributions may need a locally compatible `tree-sitter` binary if upstream prebuilt binaries require a newer system C library.
- Clearing stale Neovim compiled Lua cache can help after plugin API upgrades if old modules continue to load.
- Homebrew has split the `tree-sitter` formula: `brew install tree-sitter` now installs only the `libtree-sitter` C library, and the CLI binary required by `nvim-treesitter` builds lives in `brew install tree-sitter-cli`. The installer's curl-based path sidesteps the split and works regardless of which (if either) brew formula is present.
