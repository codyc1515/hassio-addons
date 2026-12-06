# Changelog

## 0.1.4

- Remove abandoned GitHub Actions runner `_work/_update` staging files on app startup, including when a custom registered work directory is configured inside the runner installation.
- Bundle GitHub Actions Runner 2.338.2 so a fresh container does not immediately download the previously observed update.
- Disable in-container auto-updates for newly registered runners. Preserve existing runner registration and its current update preference; no automatic re-registration or deletion of active binaries.

## latest

- Fix startup on Home Assistant systems where `/data` is not writable by the runner user.
- Rename app to GitHub Actions Runner.
- Set required options to `github_url` and `runner_token`.
- Keep `runner_name`, `runner_labels`, and `runner_workdir` optional with defaults.
- Align app structure with Home Assistant Apps documentation.
