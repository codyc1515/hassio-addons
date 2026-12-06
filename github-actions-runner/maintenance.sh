#!/usr/bin/env bash
# Safe housekeeping for a GitHub Actions runner installed in a container.
set -euo pipefail

runner_home="${RUNNER_HOME:-/home/runner/actions-runner}"
runner_home="$(realpath -e -- "${runner_home}")"
registration="${runner_home}/.runner"
[[ -f "${registration}" ]] || { echo "Maintenance: no registered runner"; exit 0; }

work_folder="$(jq -er '.WorkFolder | select(type == "string" and length > 0)' "${registration}" 2>/dev/null)" || {
  echo "Maintenance: invalid .runner WorkFolder; skipping cleanup" >&2
  exit 0
}
if [[ "${work_folder}" = /* ]]; then
  work_candidate="${work_folder}"
else
  work_candidate="${runner_home}/${work_folder}"
fi
work="$(realpath -e -- "${work_candidate}" 2>/dev/null)" || {
  echo "Maintenance: work folder missing; skipping cleanup"
  exit 0
}
[[ "${work}" = "${runner_home}/"* ]] || {
  echo "Maintenance: work folder outside runner installation; skipping cleanup"
  exit 0
}

bin_target="$(realpath -e -- "${runner_home}/bin" 2>/dev/null || true)"
external_target="$(realpath -e -- "${runner_home}/externals" 2>/dev/null || true)"
[[ -n "${bin_target}" && -n "${external_target}" ]] || {
  echo "Maintenance: runner installation incomplete; skipping cleanup"
  exit 0
}
[[ "${bin_target}" = "${runner_home}/bin."* && "${external_target}" = "${runner_home}/externals."* ]] || {
  # Fresh bundled runners use ordinary bin/externals directories.
  echo "Maintenance: no verified versioned active installation; skipping cleanup"
  exit 0
}
active_version="${bin_target#"${runner_home}/bin."}"
[[ "${external_target}" = "${runner_home}/externals.${active_version}" ]] || {
  echo "Maintenance: active versions disagree; skipping cleanup" >&2
  exit 0
}
[[ "${active_version}" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || exit 0

# Never clean an incomplete update; success logs are written only after an
# update finishes. This is intentionally conservative for unfamiliar layouts.
if ! find "${runner_home}/_diag" -maxdepth 1 -type f -name 'SelfUpdate-*.log.succeed' -print -quit 2>/dev/null | grep -q .; then
  echo "Maintenance: no successful self-update recorded; skipping cleanup"
  exit 0
fi

# Never remove directories shipped by the image: deleting image files from
# overlayfs creates whiteouts without freeing their underlying layer.
image_version="$(cat "${runner_home}/.image-runner-version" 2>/dev/null || true)"
if [[ ! "${image_version}" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
  echo "Maintenance: image version marker unavailable; retaining version directories"
  image_version=""
fi

# Only the runner updater uses this staging directory. Housekeeping runs
# before the listener accepts jobs, not during an update.
if [[ -d "${work}/_update" && ! -L "${work}/_update" ]]; then
  echo "Maintenance: removing completed update staging"
  rm -rf -- "${work}/_update"
fi

if [[ -n "${image_version}" ]]; then
  for component in bin externals; do
    for candidate in "${runner_home}/${component}."*; do
      [[ -d "${candidate}" && ! -L "${candidate}" ]] || continue
      version="${candidate##*.}"
      version="${candidate#"${runner_home}/${component}."}"
      [[ "${version}" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || continue
      [[ "${version}" != "${active_version}" && "${version}" != "${image_version}" ]] || continue
      # Extra defense against symlinked parents or unexpected path changes.
      [[ "$(realpath -e -- "${candidate}")" = "${candidate}" ]] || continue
      echo "Maintenance: removing obsolete ${component}.${version}"
      rm -rf -- "${candidate}"
    done
  done
fi
