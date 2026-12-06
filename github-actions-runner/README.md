## Configuration

Required options:

- `github_url`: GitHub repository or organization URL
- `runner_token`: Runner registration token from GitHub (used for initial registration)

Optional options:

- `runner_name`: Defaults to `homeassistant` when omitted
- `runner_labels`: Defaults to `self-hosted,linux,docker` when omitted
- `runner_workdir`: Defaults to `_work` when omitted

## Notes

- This app uses image `ghcr.io/codyc1515/github-actions-runner` with add-on version tags (for example `0.1.2`).
- On each start, the app removes abandoned `_update` staging files from the registered runner work directory. It does not delete job workspaces or active runner binaries.
- The runner still uses GitHub's built-in automatic updates so existing registrations remain compatible. Updates downloaded while running can occupy writable-layer space until the next app restart or image replacement.
- The Docker image is pinned to runner version `2.338.2` as of add-on version `0.1.4`; publish a new add-on release periodically to keep its bundled runner current.
- The runner is persistent: container restarts do not auto-remove or re-register it.
- After first successful registration, the runner starts from existing local config and does not need a fresh token on normal reconnect/restart.
- Docker socket is expected for Docker-based job execution.
- If Home Assistant logs `401`/`403` pull errors from GHCR, confirm the publish workflow succeeded and package visibility is set to `Public`.
- The image pre-seeds Python in the GitHub Actions toolcache (`3.11.15` by default) so `actions/setup-python` can resolve `3.11` without a runtime download.
