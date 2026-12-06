# Changelog

## 0.1.4

- Remove abandoned GitHub Actions runner `_work/_update` staging files on app startup, including when a custom registered work directory is configured inside the runner installation.
- Resolve and download the latest stable GitHub Actions Runner release at image-build time instead of hardcoding a runner version.
- Keep GitHub Actions Runner automatic updates enabled for new and existing registrations, and preserve existing registration credentials.

## latest

- Fix startup on Home Assistant systems where `/data` is not writable by the runner user.
- Rename app to GitHub Actions Runner.
- Set required options to `github_url` and `runner_token`.
- Keep `runner_name`, `runner_labels`, and `runner_workdir` optional with defaults.
- Align app structure with Home Assistant Apps documentation.
