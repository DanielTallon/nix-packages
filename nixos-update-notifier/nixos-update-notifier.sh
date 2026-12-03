#!/usr/bin/env bash
# nixos-update-notifier: notices a new NixOS stable release and, when you
# click Upgrade, moves your flakes' inputs from the old release branch to the
# new one (nixos-26.05 -> nixos-26.11, release-26.05 -> release-26.11) and
# runs your test commands. If anything fails, both files go back as they were.
#
# A release counts as out when nixpkgs has its bare tag (26.11). That tag is
# only made on release day; the nixos-26.11 branch and the 26.11-beta tag
# show up weeks earlier, during the beta.
set -euo pipefail

VERSION="@version@"
# The installed wrapper (with its PATH), so the terminal it opens finds jq etc.
SELF="@self@"
[[ -x "$SELF" ]] || SELF=$0
PROG=nixos-update-notifier
NIXPKGS_URL=https://github.com/NixOS/nixpkgs
NOTES_URL=https://nixos.org/manual/nixos/stable/release-notes
CONFIG="${NIXOS_UPDATE_NOTIFIER_CONFIG:-${XDG_CONFIG_HOME:-$HOME/.config}/$PROG/config.json}"
STATE_DIR="${XDG_STATE_HOME:-$HOME/.local/state}/$PROG"
SNOOZE_DAYS=7

# Release branches the tool rewrites: nixos-YY.MM (and -small), release-YY.MM
# (home-manager, nix-darwin, stylix...), nixpkgs-YY.MM-darwin.
REF_RE='(nixos|release|nixpkgs)-[0-9]{2}\.[0-9]{2}'

die() { echo "$PROG: $*" >&2; exit 1; }

usage() {
  cat <<EOF
$PROG $VERSION

Usage:
  $PROG check [--force]       Notify if a newer NixOS release is out (--force ignores "Later")
  $PROG status                Show the latest release and what each flake is on
  $PROG upgrade [--dry-run]   Move the flakes to the latest release and run the test commands
  $PROG --version

Config: $CONFIG
  {
    "flakes": [ { "path": "/home/you/.dotfiles", "commands": [ "nh os test" ] } ],
    "terminal": [ "ghostty", "-e" ]
  }

NIXOS_UPDATE_NOTIFIER_LATEST=26.11 pretends that release is out (for trying it).
EOF
}

# ---------- config ----------

[[ "${1:-}" == --version ]] && { echo "$VERSION"; exit 0; }
[[ "${1:-}" == -h || "${1:-}" == --help || "${1:-}" == help ]] && { usage; exit 0; }

[[ -r "$CONFIG" ]] || die "no config at $CONFIG (see $PROG --help)"
mapfile -t FLAKES < <(jq -r '.flakes[].path' "$CONFIG")
mapfile -t TERMINAL < <(jq -r '(.terminal // ["xdg-terminal-exec"])[]' "$CONFIG")
((${#FLAKES[@]})) || die "no flakes listed in $CONFIG"

# Expand a leading ~ so paths can be written either way.
for i in "${!FLAKES[@]}"; do FLAKES[i]="${FLAKES[i]/#\~/$HOME}"; done

commands_for() {
  jq -r --argjson i "$1" '.flakes[$i].commands // [] | .[]' "$CONFIG"
}

# ---------- versions ----------

latest_release() {
  if [[ -n "${NIXOS_UPDATE_NOTIFIER_LATEST:-}" ]]; then
    echo "$NIXOS_UPDATE_NOTIFIER_LATEST"; return
  fi
  git ls-remote --tags --refs "$NIXPKGS_URL" 2>/dev/null \
    | awk '{sub("refs/tags/", "", $2); print $2}' \
    | grep -E '^[0-9]{2}\.[0-9]{2}$' \
    | sort -V | tail -n1
}

# Lines of flake.nix that are input URLs. Comments are skipped, so a
# commented-out old URL is neither reported nor rewritten.
url_lines() {
  grep -nE '(url|github:|gitlab:|sourcehut:|git\+|https?://)' "$1" | grep -vE '^[0-9]+:[[:space:]]*#' || true
}

# Release versions (YY.MM) a flake.nix pins, one per line.
versions_in() {
  url_lines "$1" | grep -oE "$REF_RE" | grep -oE '[0-9]{2}\.[0-9]{2}$' | sort -uV || true
}

# Versions in a flake.nix older than $2.
older_versions() {
  local v
  for v in $(versions_in "$1"); do
    [[ "$v" != "$2" && "$(printf '%s\n%s\n' "$v" "$2" | sort -V | head -n1)" == "$v" ]] && echo "$v"
  done
  return 0
}

# Prints "path: 26.05" for each flake behind $1. Empty when all are current.
behind() {
  local f old
  for f in "${FLAKES[@]}"; do
    [[ -f "$f/flake.nix" ]] || { echo "$PROG: skipping $f (no flake.nix)" >&2; continue; }
    old=$(older_versions "$f/flake.nix" "$1" | paste -sd, -)
    [[ -n "$old" ]] && echo "$f: $old"
  done
  return 0
}

# ---------- check ----------

snoozed() {
  local file="$STATE_DIR/snoozed-$1"
  [[ -f "$file" ]] && (( $(date +%s) < $(cat "$file") ))
}

open_terminal() {
  # --hold keeps the window open at the end so the result can be read.
  # The terminal runs as its own transient user service: the check runs as a
  # oneshot user service, and when that finishes systemd kills everything
  # left in its cgroup, which would take the terminal (and a half-done
  # upgrade) with it. Not --scope: a backgrounded `systemd-run --scope` can
  # be killed before it has moved itself out. Without --scope, systemd-run
  # returns once the manager has started the unit, so there is no race.
  # The unit gets the user manager's environment (WAYLAND_DISPLAY etc.);
  # $SELF is the wrapper, so it sets its own PATH again.
  if command -v systemd-run >/dev/null && [[ -n "${XDG_RUNTIME_DIR:-}" ]]; then
    systemd-run --user --collect --quiet \
      --unit="$PROG-upgrade" --description="NixOS $1 upgrade" -- \
      "${TERMINAL[@]}" "$SELF" upgrade --hold \
      || echo "$PROG: could not start the upgrade terminal" >&2
    return 0
  else
    "${TERMINAL[@]}" "$SELF" upgrade --hold &
  fi
  disown
}

cmd_check() {
  local force=0
  [[ "${1:-}" == --force ]] && force=1

  local latest
  latest=$(latest_release)
  [[ -n "$latest" ]] || die "could not read release tags from $NIXPKGS_URL (offline?)"

  local list
  list=$(behind "$latest")
  if [[ -z "$list" ]]; then
    echo "All flakes are on NixOS $latest."
    return 0
  fi
  echo "NixOS $latest is out. Behind:"
  echo "$list"

  if ((!force)) && snoozed "$latest"; then
    echo "(Snoozed; not notifying. Use --force to notify anyway.)"
    return 0
  fi

  local body
  body="These flakes are still on an older release:
$(sed "s|^$HOME|~|" <<<"$list")

Upgrade changes their inputs to $latest and runs your test commands. Nothing is switched or committed."

  local choice
  choice=$(notify-send --app-name="NixOS" --icon=nix-snowflake --urgency=normal \
    --action=upgrade=Upgrade --action=notes="Release notes" --action=later="Remind me in a week" \
    --wait "NixOS $latest is out" "$body" || true)

  case "$choice" in
    upgrade) open_terminal "$latest" ;;
    notes) xdg-open "$NOTES_URL" >/dev/null 2>&1 & disown ;;
    later)
      mkdir -p "$STATE_DIR"
      echo $(( $(date +%s) + SNOOZE_DAYS * 86400 )) > "$STATE_DIR/snoozed-$latest"
      ;;
    *) ;; # Dismissed: ask again on the next check.
  esac
}

cmd_status() {
  local latest f v
  latest=$(latest_release)
  echo "Latest NixOS release: ${latest:-unknown}"
  for f in "${FLAKES[@]}"; do
    v=$(versions_in "$f/flake.nix" 2>/dev/null | paste -sd, -)
    echo "  $f: ${v:-no release branch pinned}"
  done
  snoozed "$latest" && echo "Snoozed until $(date -d @"$(cat "$STATE_DIR/snoozed-$latest")")"
  return 0
}

# ---------- upgrade ----------

BACKUP=""
RESTORE_ON_EXIT=0

restore() {
  [[ -n "$BACKUP" && -d "$BACKUP" ]] || return 0
  local i f
  for i in "${!FLAKES[@]}"; do
    f="${FLAKES[i]}"
    [[ -f "$BACKUP/$i/flake.nix" ]] || continue
    cp "$BACKUP/$i/flake.nix" "$f/flake.nix"
    if [[ -f "$BACKUP/$i/flake.lock" ]]; then cp "$BACKUP/$i/flake.lock" "$f/flake.lock"
    else rm -f "$f/flake.lock"; fi
  done
  echo
  echo "Put flake.nix and flake.lock back as they were."
}

on_exit() {
  local rc=$?
  if ((RESTORE_ON_EXIT)); then restore; fi
  [[ -n "$BACKUP" ]] && rm -rf "$BACKUP"
  if ((HOLD)); then
    echo
    read -rp "Press Enter to close." _ || true
  fi
  exit "$rc"
}

# Rewrites old release refs in input URL lines of a flake.nix to $new.
rewrite() {
  local file=$1 new=$2; shift 2
  local old script=""
  for old in "$@"; do
    old=${old//./\\.}
    # Only on URL lines that aren't comments.
    script+="/^[[:space:]]*#/!{/(url|github:|gitlab:|sourcehut:|git\\+|https?:\\/\\/)/s/((nixos|release|nixpkgs)-)$old/\\1$new/g};"
  done
  sed -E -i "$script" "$file"
}

HOLD=0

cmd_upgrade() {
  local dry=0 arg
  for arg in "$@"; do
    case "$arg" in
      --dry-run) dry=1 ;;
      --hold) HOLD=1 ;;
      *) die "unknown option $arg" ;;
    esac
  done
  trap on_exit EXIT

  local latest
  latest=$(latest_release)
  [[ -n "$latest" ]] || die "could not read release tags from $NIXPKGS_URL (offline?)"

  local -a todo=()
  local i f
  for i in "${!FLAKES[@]}"; do
    f="${FLAKES[i]}"
    [[ -f "$f/flake.nix" ]] || continue
    [[ -n "$(older_versions "$f/flake.nix" "$latest")" ]] && todo+=("$i")
  done
  if ((${#todo[@]} == 0)); then
    echo "All flakes are already on NixOS $latest."
    return 0
  fi

  echo "Moving to NixOS $latest. Release notes: $NOTES_URL"

  if ((dry)); then
    local tmp
    tmp=$(mktemp)
    for i in "${todo[@]}"; do
      f="${FLAKES[i]}"
      cp "$f/flake.nix" "$tmp"
      mapfile -t olds < <(older_versions "$f/flake.nix" "$latest")
      rewrite "$tmp" "$latest" "${olds[@]}"
      echo
      diff -u --label "$f/flake.nix" --label "$f/flake.nix (after)" "$f/flake.nix" "$tmp" || true
      echo "Then in $f: nix flake lock"
      while IFS= read -r c; do echo "  then: $c"; done < <(commands_for "$i")
    done
    rm -f "$tmp"
    echo
    echo "Dry run: nothing was changed."
    return 0
  fi

  BACKUP=$(mktemp -d)
  for i in "${todo[@]}"; do
    f="${FLAKES[i]}"
    mkdir -p "$BACKUP/$i"
    cp "$f/flake.nix" "$BACKUP/$i/"
    [[ -f "$f/flake.lock" ]] && cp "$f/flake.lock" "$BACKUP/$i/"
  done
  RESTORE_ON_EXIT=1

  # Rewrite and lock every flake first, then test, so a flake that follows
  # another one (path or git input) tests against the new versions.
  for i in "${todo[@]}"; do
    f="${FLAKES[i]}"
    mapfile -t olds < <(older_versions "$f/flake.nix" "$latest")
    echo
    echo "== $f: ${olds[*]} -> $latest"
    rewrite "$f/flake.nix" "$latest" "${olds[@]}"
    git -C "$f" --no-pager diff --no-ext-diff -U0 -- flake.nix 2>/dev/null || true
    # Re-locks only the inputs whose URL changed.
    (cd "$f" && nix flake lock) || { echo "nix flake lock failed in $f." >&2; return 1; }
  done

  local c
  for i in "${todo[@]}"; do
    f="${FLAKES[i]}"
    while IFS= read -r c; do
      [[ -n "$c" ]] || continue
      echo
      echo "== $f: $c"
      # A login shell, so the session's PATH and variables (NH_OS_FLAKE...) are there.
      (cd "$f" && bash -lc "$c") || {
        echo >&2
        echo "\"$c\" failed. Options may have been renamed or removed in $latest; see the release notes." >&2
        command -v nixed-error >/dev/null && echo "nixed-error can explain the build error." >&2
        return 1
      }
    done < <(commands_for "$i")
  done

  RESTORE_ON_EXIT=0
  rm -f "$STATE_DIR/snoozed-$latest"
  echo
  echo "Done: on NixOS $latest. flake.nix and flake.lock are changed and not committed:"
  for i in "${todo[@]}"; do echo "  ${FLAKES[i]}"; done
}

case "${1:-check}" in
  check) shift || true; cmd_check "$@" ;;
  status) cmd_status ;;
  upgrade) shift; cmd_upgrade "$@" ;;
  *) usage >&2; exit 1 ;;
esac
