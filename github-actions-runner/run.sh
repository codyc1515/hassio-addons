#!/usr/bin/env bash
set -euo pipefail

RUNNER_HOME="/home/runner/actions-runner"
PERSIST_ROOT="/data/actions-runner"

if [[ "$(id -u)" = "0" ]]; then
  mkdir -p "${PERSIST_ROOT}"
  chown -R runner:runner "${PERSIST_ROOT}"
  # Runner installation is already owned by runner in the image. Avoid a
  # recursive chown that can copy up large image layers under overlayfs.
  chown runner:runner "${RUNNER_HOME}"
  
  # Passwordless sudo is opt-in; Docker socket access remains a separate risk.
  allow_sudo="${RUNNER_ALLOW_PASSWORDLESS_SUDO:-}"
  if [[ -z "${allow_sudo}" && -r /data/options.json ]]; then
    allow_sudo="$(jq -r '.runner_allow_passwordless_sudo // false' /data/options.json 2>/dev/null || true)"
  fi
  if [[ "${allow_sudo}" = "true" ]]; then
    printf 'runner ALL=(ALL) NOPASSWD:ALL\n' > /etc/sudoers.d/runner-app
    chmod 0440 /etc/sudoers.d/runner-app
  else
    rm -f /etc/sudoers.d/runner-app
  fi
  exec sudo -E -H -u runner /run.sh
fi

mkdir -p "${PERSIST_ROOT}"

# Keep runner registration state on /data so it survives container recreation.
for f in .credentials .credentials_rsaparams .runner .service; do
  if [[ -f "${PERSIST_ROOT}/${f}" && ! -f "${RUNNER_HOME}/${f}" ]]; then
    cp -f "${PERSIST_ROOT}/${f}" "${RUNNER_HOME}/${f}"
  fi
done

cd "${RUNNER_HOME}"

# Home Assistant add-on fallback:
# if env vars are missing, load values from /data/options.json.
SUPERVISOR_OPTIONS_JSON=""

load_supervisor_options() {
  if [[ -n "${SUPERVISOR_OPTIONS_JSON}" ]]; then
    return
  fi

  if [[ -z "${SUPERVISOR_TOKEN:-}" ]]; then
    SUPERVISOR_OPTIONS_JSON="{}"
    return
  fi

  local response
  response="$(curl -fsSL \
    -H "Authorization: Bearer ${SUPERVISOR_TOKEN}" \
    http://supervisor/addons/self/info 2>/dev/null || true)"

  SUPERVISOR_OPTIONS_JSON="$(printf '%s' "${response}" | jq -c '.data.options // {}' 2>/dev/null || true)"
  SUPERVISOR_OPTIONS_JSON="${SUPERVISOR_OPTIONS_JSON:-{}}"
}

read_option() {
  local key="$1"
  local value=""

  if [[ -r /data/options.json ]]; then
    value="$(jq -r ".${key} // empty" /data/options.json 2>/dev/null || true)"
  else
    load_supervisor_options
    value="$(printf '%s' "${SUPERVISOR_OPTIONS_JSON}" | jq -r --arg key "${key}" '.[$key] // empty' 2>/dev/null || true)"
  fi

  printf '%s' "${value}"
}

GITHUB_URL="${GITHUB_URL:-$(read_option github_url)}"
RUNNER_TOKEN="${RUNNER_TOKEN:-$(read_option runner_token)}"
RUNNER_NAME="${RUNNER_NAME:-$(read_option runner_name)}"
RUNNER_LABELS="${RUNNER_LABELS:-$(read_option runner_labels)}"
RUNNER_WORKDIR="${RUNNER_WORKDIR:-$(read_option runner_workdir)}"

if [[ -z "${GITHUB_URL:-}" ]]; then
  echo "GITHUB_URL is required"
  exit 1
fi

RUNNER_NAME="${RUNNER_NAME:-homeassistant}"
RUNNER_WORKDIR="${RUNNER_WORKDIR:-_work}"
RUNNER_LABELS="${RUNNER_LABELS:-self-hosted,linux,docker}"

if [[ ! -f .runner ]]; then
  if [[ -z "${RUNNER_TOKEN:-}" ]]; then
    echo "RUNNER_TOKEN is required for initial runner registration"
    exit 1
  fi

  echo "Configuring runner..."
  ./config.sh \
    --url "${GITHUB_URL}" \
    --token "${RUNNER_TOKEN}" \
    --name "${RUNNER_NAME}" \
    --work "${RUNNER_WORKDIR}" \
    --labels "${RUNNER_LABELS}" \
    --unattended \
    --replace

  for f in .credentials .credentials_rsaparams .runner .service; do
    if [[ -f "${f}" ]]; then
      cp -f "${f}" "${PERSIST_ROOT}/${f}"
    fi
  done
else
  echo "Runner already configured. Skipping registration."
fi

# Fail with a clear diagnostic if persisted runner registration is incomplete.
# Never silently replace a registered runner with a fresh identity.
if ! jq -e '.WorkFolder | type == "string"' .runner >/dev/null 2>&1; then
  echo "Runner registration metadata is invalid; check /data/actions-runner/.runner" >&2
  exit 1
fi
if [[ ! -s .credentials || ! -s .credentials_rsaparams ]]; then
  echo "Runner credentials are missing; recover registration rather than recreating it automatically" >&2
  exit 1
fi

# Perform housekeeping only while the runner listener is stopped.
# Errors in housekeeping must not prevent the runner from connecting.
if ! /usr/local/bin/runner-maintenance; then
  echo "Warning: runner housekeeping failed; continuing startup" >&2
fi

# Do not leak Home Assistant's Supervisor token or the short-lived runner
# registration token into the listener and its subsequent workflow processes.
unset SUPERVISOR_TOKEN RUNNER_TOKEN

echo "Starting runner..."
exec ./run.sh
