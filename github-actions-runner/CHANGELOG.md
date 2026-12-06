# Changelog

## 0.1.4

- Keep built-in runner automatic updates enabled and resolve the latest stable runner for new image builds.
- Introduce guarded startup housekeeping: remove completed update staging and obsolete runtime versions while preserving active and image-bundled versions.
- Avoid recursively changing ownership of all bundled runner files on every startup.
- Validate persisted registration metadata and credentials before starting; never silently re-register.
- Make passwordless sudo opt-in (disabled by default) and document Docker socket risks.
- Add PR syntax/maintenance tests and correct Python tool-cache documentation.

## latest

- Fix startup on Home Assistant systems where `/data` is not writable by the runner user.
- Rename app to GitHub Actions Runner.
- Set required options to `github_url` and `runner_token`.
- Keep `runner_name`, `runner_labels`, and `runner_workdir` optional with defaults.
- Align app structure with Home Assistant Apps documentation.
