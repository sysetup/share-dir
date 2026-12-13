#!/bin/bash
# test_share_dir.sh - Version 1.0.0-rc.1
# Created: 2026-12-12
# Exercise the CLI and real POSIX ACLs on private disposable data.
#
# Usage:
#   bash tests/test_share_dir.sh
#
# Features:
#   - Verify validation, inheritance, isolation, revocation and retries.
#   - Simulate identity switching and unsupported mount configurations.
#
# Author: Carlos HRG
# Role: Software Developer
# Organization: SYSETUP.COM
# License: MIT

set -euo pipefail
umask 077
(( $# == 0 && EUID != 0 )) || exit 2
source ./bin/share_dir >/dev/null

# Simulate the identity switch. Run the actual predicate as the test owner
# or return a selected status. A blocked ancestor denies the whole subtree.
setpriv() {
  [[ "$1" == --reuid=* && "$2" == --regid=* && "$3" == --init-groups ]] || return 127
  shift 6
  [[ "$1" == /usr/bin/test ]] || return 127
  if [[ "$2" == -x && -n "${denied}" && "$3/" == "${denied}/"* ]]; then
    return 1
  fi
  if [[ "${probe}" == 'local' ]]; then
    "$@"
  else
    return "${probe}"
  fi
}

# Run arguments in a strict subshell and check the expected first argument.
# Capture streams under TMPDIR. Exit 1 with diagnostics on mismatch.
_test_share_dir_expect() {
  local expected="$1" actual
  shift
  set +e
  (
    set -e
    "$@"
  ) >"${TMPDIR}/out" 2>"${TMPDIR}/err"
  actual="$?"
  set -e
  if (( actual != expected )); then
    cat "${TMPDIR}/err" >&2
    printf 'Expected %s, got %s for %s\n' "${expected}" "${actual}" "$1" >&2
    exit 1
  fi
}

# Remove only this process's private fixtures on exit. Preserve test failures.
_test_share_dir_cleanup() {
  local status="$?"
  trap - EXIT
  [[ -d "${TMPDIR}" && -O "${TMPDIR}" && ! -L "${TMPDIR}" && "${TMPDIR}" == "${parent}"/share_dir.* ]]
  find -P "${TMPDIR}" -depth -delete
  [[ ! -e "${TMPDIR}" && ! -L "${TMPDIR}" ]]
  if (( created )); then
    rmdir --ignore-fail-on-non-empty -- "${parent}"
  fi
  exit "${status}"
}

# No arguments. Run from the checkout as a regular account. Print success or
# exit nonzero at the first failure. Use only private workspace storage.
main() {
  local parent="${PWD}/.tmp" created=0 mode dir second file before after
  local probe='local' denied='' test_mount group
  local recipient=34567 cmd='./bin/share_dir'
  (( EUID != recipient ))
  if [[ ! -e "${parent}" && ! -L "${parent}" ]]; then
    mkdir -m 0700 -- "${parent}"
    created=1
  fi
  [[ -d "${parent}" && -O "${parent}" && ! -L "${parent}" ]]
  mode="$(stat -c '%a' -- "${parent}")"
  [[ "${mode}" == 700 ]]
  TMPDIR="$(mktemp -d -- "${parent}/share_dir.XXXXXXXX")"
  export TMPDIR
  trap _test_share_dir_cleanup EXIT
  dir="${TMPDIR}/one folder"
  second="${TMPDIR}/two"
  file="${dir}/sub/"$'a\nb'
  mkdir -p -- "${dir}/sub" "${second}"
  touch -- "${file}" "${TMPDIR}/outside"
  ln -s -- "${TMPDIR}/outside" "${dir}/link"
  ln -s -- "${dir}" "${TMPDIR}/alias"

  # Verify that the stand-in executes the predicate as the fixture owner.
  declare -F setpriv >/dev/null
  setpriv --reuid="${recipient}" --regid=1000 --init-groups --inh-caps=-all \
    --no-new-privs --reset-env /usr/bin/test -O "${dir}"
  probe=0
  _test_share_dir_expect 0 "${cmd}"
  grep -Fq -- '--help' "${TMPDIR}/out"
  [[ ! -s "${TMPDIR}/err" ]]
  _test_share_dir_expect 0 "${cmd}" --help
  grep -Fq -- '--dry-run' "${TMPDIR}/out"
  _test_share_dir_expect 2 "${cmd}" -h --rw
  [[ ! -s "${TMPDIR}/out" ]]
  grep -Fq -- '--help' "${TMPDIR}/err"
  _test_share_dir_expect 2 "${cmd}" 'bad'
  _test_share_dir_expect 2 "${cmd}" 'grant' --rw --rw 'bob' "${dir}"
  _test_share_dir_expect 2 "${cmd}" 'grant' --dry-run --dry-run 'bob' "${dir}"
  _test_share_dir_expect 2 "${cmd}" 'grant' --
  _test_share_dir_expect 2 "${cmd}" 'grant' -- --help "${dir}"
  _test_share_dir_expect 2 "${cmd}" 'grant' 'bob' "${dir}" --rw
  _test_share_dir_expect 2 "${cmd}" 'grant' 'bob' ''
  _test_share_dir_expect 2 "${cmd}" 'grant' 'bob,root' "${dir}"
  _test_share_dir_expect 2 "${cmd}" 'revoke' --rw 'bob' "${dir}"
  _test_share_dir_expect 2 "${cmd}" 'show' --dry-run "${dir}"
  _test_share_dir_expect 1 "${cmd}" 'grant' -- 'bob' "${dir}"
  grep -Fq 'Administrator privileges required' "${TMPDIR}/err"
  _test_share_dir_expect 2 '_share_dir_paths' 'grant' /home/alice
  _test_share_dir_expect 2 '_share_dir_paths' 'grant' /etc
  _test_share_dir_expect 2 '_share_dir_paths' 'grant' "${dir}" "${dir}/sub"
  _test_share_dir_expect 2 '_share_dir_paths' 'grant' "${dir}" "${dir}"
  _test_share_dir_expect 2 '_share_dir_paths' 'grant' "${dir}/../two"
  _test_share_dir_expect 2 '_share_dir_paths' 'grant' "${TMPDIR}/alias/sub"
  (
    findmnt() {
      printf '%s\n' "${test_mount}"
    }
    for test_mount in 'nfs rw' 'ext4 rw,noacl' 'ext4 ro'; do
      _test_share_dir_expect 1 '_share_dir_paths' 'grant' "${dir}"
    done
    findmnt | grep -Fxq 'ext4 ro'
    _test_share_dir_expect 0 '_share_dir_paths' 'show' "${dir}"
  )

  before="$(getfacl -cpnRP -- "${dir}")"
  _test_share_dir_expect 0 '_share_dir_run' 'grant' "${recipient}" 1000 'r-' 'preview' "${dir}"
  grep -Fq -- "u:${recipient}:r-x" "${TMPDIR}/out"
  _test_share_dir_expect 2 '_share_dir_run' 'grant' "${recipient}" 1000 'rw' 'check' "${dir}" "${TMPDIR}/missing"
  denied="${TMPDIR}"
  _test_share_dir_expect 1 '_share_dir_run' 'grant' "${recipient}" 1000 'rw' 'check' "${dir}/sub"
  printf -v denied '%q' "${denied}"
  grep -Fxq "share_dir: Recipient cannot traverse: ${denied}" "${TMPDIR}/err"
  denied=''
  _test_share_dir_expect 1 '_share_dir_run' 'grant' "${EUID}" 1000 'r-' 'check' "${dir}"
  _test_share_dir_expect 1 '_share_dir_run' 'grant' "${EUID}" 1000 'rw' 'check' "${dir}"
  mkfifo -- "${second}/pipe"
  _test_share_dir_expect 1 '_share_dir_run' 'grant' "${recipient}" 1000 'rw' 'check' "${dir}" "${second}"
  unlink -- "${second}/pipe"
  ln -- "${TMPDIR}/outside" "${second}/hard"
  _test_share_dir_expect 1 '_share_dir_run' 'grant' "${recipient}" 1000 'rw' 'check' "${dir}" "${second}"
  unlink -- "${second}/hard"
  setfacl -m 'g::rwx,m::r-x' -- "${second}"
  _test_share_dir_expect 1 '_share_dir_run' 'grant' "${recipient}" 1000 'rw' 'check' "${dir}" "${second}"
  setfacl -m 'g::---,m::---,d:g::rwx,d:m::r-x' -- "${second}"
  _test_share_dir_expect 1 '_share_dir_run' 'grant' "${recipient}" 1000 'rw' 'check' "${dir}" "${second}"
  grep -Fq 'ACL mask' "${TMPDIR}/err"
  after="$(getfacl -cpnRP -- "${dir}")"
  [[ "${before}" == "${after}" ]]

  _test_share_dir_expect 0 '_share_dir_run' 'grant' "${recipient}" 1000 'r-' 'check' "${dir}" "${second}"
  getfacl -cpn -- "${file}" | grep -Fx "user:${recipient}:r--"
  getfacl -cpn -- "${second}" | grep -Fx "default:user:${recipient}:r-x"
  getfacl -cpn -- "${second}" | grep -Fx $'default:group::rwx\t#effective:r-x'
  after="$(getfacl -cpn -- "${TMPDIR}/outside")"
  [[ "${after}" != *"user:${recipient}:"* ]]
  touch -- "${dir}/sub/new"
  getfacl -cpn -- "${dir}/sub/new" | grep -Fx "user:${recipient}:r-x"$'\t#effective:r--'
  mkdir -- "${dir}/child"
  getfacl -cpn -- "${dir}/child" | grep -Fx "default:user:${recipient}:r-x"
  probe='local'
  _test_share_dir_expect 0 '_share_dir_run' 'grant' "${recipient}" 1000 'rw' 'check' "${dir}"
  getfacl -cpn -- "${file}" | grep -Fx "user:${recipient}:rw-"
  before="$(getfacl -cpn -- "${dir}")"
  _test_share_dir_expect 0 '_share_dir_run' 'grant' "${recipient}" 1000 'rw' 'check' "${dir}"
  after="$(getfacl -cpn -- "${dir}")"
  [[ "${before}" == "${after}" ]]
  _test_share_dir_expect 0 '_share_dir_run' 'grant' "${recipient}" 1000 'rw' 'preview' "${dir}"
  [[ ! -s "${TMPDIR}/out" ]]
  probe=0
  _test_share_dir_expect 0 '_share_dir_run' 'grant' "${recipient}" 1000 'r-' 'check' "${dir}"
  _test_share_dir_expect 0 '_share_dir_run' 'show' '' '' 'r-' 'check' "${dir}"
  grep -Fxq "user:${recipient}:r--" "${TMPDIR}/out"
  grep -Fxq "# owner: ${EUID}" "${TMPDIR}/out"
  group="$(stat -c '%g' -- "${dir}")"
  grep -Fxq "# group: ${group}" "${TMPDIR}/out"
  _test_share_dir_expect 0 '_share_dir_run' 'revoke' "${recipient}" 1000 'r-' 'preview' "${dir}"
  getfacl -cpn -- "${dir}" | grep -Fx "user:${recipient}:r-x"

  # Simulate interruption after removing just the top-level entry.
  setfacl -n -x "u:${recipient}" -- "${dir}"
  probe='local'
  _test_share_dir_expect 1 '_share_dir_run' 'revoke' "${recipient}" 1000 'r-' 'check' "${dir}"
  grep -Fq 'access remains' "${TMPDIR}/err"
  after="$(getfacl -cpnRP -- "${dir}")"
  [[ "${after}" != *"user:${recipient}:"* ]]
  probe=127
  _test_share_dir_expect 1 '_share_dir_run' 'revoke' "${recipient}" 1000 'r-' 'check' "${dir}"
  grep -Fq 'Cannot check recipient permissions' "${TMPDIR}/err"
  probe=0
  _test_share_dir_expect 0 '_share_dir_run' 'revoke' "${recipient}" 1000 'r-' 'check' "${dir}" "${second}"
  after="$(getfacl -cpnRP -- "${second}")"
  [[ "${after}" != *"user:${recipient}:"* ]]
  grep -Fxq $'default:group::rwx\t#effective:r-x' <<<"${after}"
  [[ -O "${file}" && -f "${file}" ]]
  printf '%s\n' 'PASS: CLI, ACLs, inheritance, boundaries and recovery'
  _test_share_dir_cleanup
}

main "$@"
