# GitHub Actions Runner Home Assistant app

The image bundles the latest stable GitHub Actions Runner available **at image build time**. GitHub's own runner self-updater remains enabled: regular runner upgrades do not require rebuilding the Home Assistant container.

## Configuration

Required options:

- `github_url`: GitHub repository or organisation URL
- `runner_token`: registration token (used only on first registration; GitHub tokens expire)

Optional options:

- `runner_name`: defaults to `homeassistant`
- `runner_labels`: defaults to `self-hosted,linux,docker`
- `runner_workdir`: defaults to `_work`
- `runner_allow_passwordless_sudo`: defaults to `false`. Enabling it allows workflows to use unrestricted sudo **inside the container**. Enable only for trusted jobs.

## Self-maintenance and persistence

- Runner registration information is preserved under `/data/actions-runner`. If an existing registration has invalid or missing credentials, startup prints an actionable error rather than silently registering a second runner.
- The bundled image records its actual upstream runner version. At startup, after confirming a successful self-update and consistent active `bin`/`externals` version, maintenance removes the updater staging directory and **obsolete dynamically installed versions**, preserving both the active version and the original image version. Ordinary job workspaces are never deleted.
- Cleanup runs on **app startup**, not during a job or a runner update. Restart the app after successful self-updates to recover space. Rebuilding the image is not required for runner upgrades, and this cleanup is not a replacement for Docker image maintenance.
- Docker images' read-only layers are not reclaimable through in-container file deletion. The original bundled runner version stays installed as part of the image.
- New images resolve the latest stable release through `actions/runner/releases/latest`. Because Home Assistant app updates require an add-on version bump, runner self-updates are deliberately independent of image publishing.

## Toolchain

- `PYTHON_RELEASE_TAGS` is a Docker build argument for **Python tool-cache archive tags**; the current image installs Python 3.12.13. This is deliberately pinned, since `actions/python-versions` archive tags and platform runpaths are version-specific. Configure the build argument and validate the archive before changing it.
- The image includes a Docker CLI and Docker group for workflows that need it. **If the host Docker socket is exposed, workflows can gain host-level control regardless of the sudo setting.** Use only with trusted repositories and restrict triggers from forks/untrusted pull requests.
- Do not share runner registration tokens or credentials in logs or issues.

## Publishing and validation

- The repository's publish workflow builds and pushes multi-architecture images only for source changes or manual dispatch; it does **not** rebuild every time the upstream runner updates.
- Pull requests run lightweight shell syntax and maintenance fixture tests. This does not replace an integration test of both architectures and registration/reconnect behaviour.
- For GHCR `401`/`403` errors, confirm the image is published and the package is public.
