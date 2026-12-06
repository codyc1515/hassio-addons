#!/usr/bin/env bash
set -euo pipefail

script="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/maintenance.sh"
tmp="$(mktemp -d)"
trap 'rm -rf -- "${tmp}"' EXIT

fixture() {
  local name="$1"
  local root="${tmp}/${name}"
  mkdir -p "${root}"/{_work/_update,_diag,bin.1.0.0,externals.1.0.0,bin.1.1.0,externals.1.1.0,bin.1.2.0,externals.1.2.0,_work/project}
  printf '%s\n' '1.0.0' > "${root}/.image-runner-version"
  printf '%s\n' '{"WorkFolder":"_work"}' > "${root}/.runner"
  touch "${root}/_diag/SelfUpdate-TEST.log.succeed"
  touch "${root}/_work/_update/update.bin"
  touch "${root}/_work/project/keep.txt"
  ln -s "bin.1.2.0" "${root}/bin"
  ln -s "externals.1.2.0" "${root}/externals"
  echo "${root}"
}

fail() { echo "FAIL: $*" >&2; exit 1; }
expect_dir() { [[ -d "$1" ]] || fail "expected $1"; }
expect_absent() { [[ ! -e "$1" ]] || fail "expected absent $1"; }

a="$(fixture success)"
RUNNER_HOME="${a}" bash "${script}"
expect_absent "${a}/_work/_update"
expect_absent "${a}/bin.1.1.0"
expect_absent "${a}/externals.1.1.0"
expect_dir "${a}/bin.1.0.0"
expect_dir "${a}/externals.1.0.0"
expect_dir "${a}/bin.1.2.0"
expect_dir "${a}/externals.1.2.0"
[[ -f "${a}/_work/project/keep.txt" ]] || fail "workspace changed"

b="$(fixture incomplete)"
rm -f "${b}/_diag/SelfUpdate-TEST.log.succeed"
RUNNER_HOME="${b}" bash "${script}"
expect_dir "${b}/_work/_update"
expect_dir "${b}/bin.1.1.0"

c="$(fixture mismatch)"
rm "${c}/externals"
ln -s "externals.1.1.0" "${c}/externals"
RUNNER_HOME="${c}" bash "${script}"
expect_dir "${c}/_work/_update"
expect_dir "${c}/bin.1.1.0"

d="$(fixture outside)"
printf '%s\n' '{"WorkFolder":"/tmp"}' > "${d}/.runner"
RUNNER_HOME="${d}" bash "${script}"
expect_dir "${d}/_work/_update"
expect_dir "${d}/bin.1.1.0"

e="$(fixture no-marker)"
rm "${e}/.image-runner-version"
RUNNER_HOME="${e}" bash "${script}"
expect_dir "${e}/bin.1.1.0"
expect_absent "${e}/_work/_update"

f="$(fixture link)"
rm -rf "${f}/_work/_update"
ln -s "${tmp}" "${f}/_work/_update"
RUNNER_HOME="${f}" bash "${script}"
[[ -L "${f}/_work/_update" ]] || fail "update symlink removed"

echo "All maintenance tests passed"
