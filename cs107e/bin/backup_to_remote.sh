#!/bin/bash
# jzelenski & mchang Apr 2026, revised Dec 2026
#
# Back up source files in cwd to branch auto-backup on remote origin.
# Invoked from student Makefile on every make. Uses a separate worktree
# (stored inside .git/) so it never touches the student's working dir,
# index, or branches.
#
# Design rules:
#  - never fail or block the build: all errors are swallowed, network
#    operations run in background with timeouts and no prompts
#  - never run a git command unless we have verified the target dir
#    really is the auto-backup worktree (otherwise git -C would fall
#    through to the student's main repo and commit there)
#
# usage: backup_to_remote.sh [-v] [make goals...]
#   -v          verbose, foreground, show errors
#   make goals  recorded in commit message, Makefile passes $(MAKECMDGOALS)

VERBOSE=0
[ "$1" = "-v" ] && { VERBOSE=1; shift; }
GOALS=$(echo "$*" | tr -s '[:space:]' ' ' | cut -c1-80)   # tidy, cap length
GOALS=${GOALS% }

BRANCH="auto-backup"
PATTERNS="*.c *.s *.S *.h [M]akefile"   # globs for files in cwd to back up

log() { [ $VERBOSE -eq 1 ] && echo "backup: $*" >&2; }

[ -n "$CS107E_STUDENTS_DIR" ] && exit 0   # staff working in student repo

git rev-parse --git-dir >/dev/null 2>&1 || { log "not in a git repo"; exit 0; }
[ "$(git rev-parse --is-inside-work-tree 2>/dev/null)" = "true" ] || exit 0

COMMON_DIR=$(cd "$(git rev-parse --git-common-dir)" && pwd)
SUBDIR=$(git rev-parse --show-prefix)          # cwd relative to repo root
WT_DEFAULT="$COMMON_DIR/$BRANCH-worktree"

# Exec git with settings that make it non-interactive and independent of
# student config (hooks, signing, pager, missing identity)
bgit() {
    local ident=()
    git config user.email >/dev/null 2>&1 || ident=(-c user.name="CS107E auto-backup" -c user.email="auto-backup@localhost")
    GIT_TERMINAL_PROMPT=0 GIT_SSH_COMMAND="ssh -o BatchMode=yes -o ConnectTimeout=8" \
    git -c commit.gpgsign=false -c core.hooksPath=/dev/null -c core.pager=cat \
        -c advice.detachedHead=false "${ident[@]}" "$@"
}

# Is $1 a live worktree checked out on our branch?
is_backup_wt() {
    [ -n "$1" ] && [ -e "$1/.git" ] || return 1
    [ "$(git -C "$1" rev-parse --show-toplevel 2>/dev/null)" = "$(cd "$1" && pwd -P)" ] || return 1
    [ "$(git -C "$1" symbolic-ref --short -q HEAD 2>/dev/null)" = "$BRANCH" ]
}

# Locate the registered worktree for $BRANCH (porcelain format is
# safe for paths with spaces)
find_wt() {
    git worktree list --porcelain 2>/dev/null | awk -v ref="refs/heads/$BRANCH" '
        /^worktree / { path = substr($0, 10) }
        $0 == "branch " ref { print path; exit }'
}

setup_wt() {
    git worktree prune 2>/dev/null       # forget worktrees whose dir was deleted
    local wt
    wt=$(find_wt)
    if is_backup_wt "$wt"; then echo "$wt"; return 0; fi

    # registered but broken, or stale dir at default location: clear it out
    [ -n "$wt" ] && git worktree remove --force "$wt" 2>/dev/null
    git worktree remove --force "$WT_DEFAULT" 2>/dev/null
    rm -rf "$WT_DEFAULT"
    git worktree prune 2>/dev/null

    if git show-ref -q --verify "refs/heads/$BRANCH"; then
        bgit worktree add -q "$WT_DEFAULT" "$BRANCH" >&2 || return 1
    elif git show-ref -q --verify "refs/remotes/origin/$BRANCH"; then
        bgit worktree add -q -b "$BRANCH" "$WT_DEFAULT" "origin/$BRANCH" >&2 || return 1
    else
        # new orphan branch; --orphan for worktree add needs git >= 2.42
        if ! bgit worktree add -q --orphan -b "$BRANCH" "$WT_DEFAULT" 2>/dev/null; then
            bgit worktree add -q --detach --no-checkout "$WT_DEFAULT" >&2 || return 1
            bgit -C "$WT_DEFAULT" checkout -q --orphan "$BRANCH" >&2 || return 1
            bgit -C "$WT_DEFAULT" rm -rfq --cached . >/dev/null 2>&1
        fi
        bgit -C "$WT_DEFAULT" commit -q --allow-empty -m "Init branch $BRANCH" >&2 || return 1
    fi
    is_backup_wt "$WT_DEFAULT" && echo "$WT_DEFAULT"
}

# Push in background so make never waits on the network. If push is
# rejected (branch also updated from another machine), merge remote
# history keeping our tree, then push again.
push_bg() {
    local wt="$1"
    (
        cd "$wt" || exit
        mkdir "$COMMON_DIR/$BRANCH.pushlock" 2>/dev/null || exit   # one push at a time
        trap 'rmdir "$COMMON_DIR/$BRANCH.pushlock"' EXIT
        if ! bgit push -q origin "$BRANCH" 2>/dev/null; then
            bgit fetch -q origin "$BRANCH" 2>/dev/null &&
            bgit merge -q --no-edit --allow-unrelated-histories -s ours FETCH_HEAD 2>/dev/null &&
            bgit push -q origin "$BRANCH" 2>/dev/null
        fi
    ) </dev/null >/dev/null 2>&1 &
    disown 2>/dev/null
}

main() {
    shopt -s nullglob
    local files=( $PATTERNS )        # word-split + glob (nullglob on)
    [ ${#files[@]} -gt 0 ] || { log "no source files in cwd"; return 0; }

    # serialize concurrent makes; skip rather than wait
    mkdir "$COMMON_DIR/$BRANCH.lock" 2>/dev/null || { log "busy, skipped"; return 0; }
    trap 'rmdir "$COMMON_DIR/$BRANCH.lock" 2>/dev/null' EXIT

    local wt
    wt=$(setup_wt) && is_backup_wt "$wt" || { log "could not set up worktree"; return 0; }

    local dest="$wt/$SUBDIR"
    mkdir -p "$dest"
    cp -fp "${files[@]}" "$dest/"
    # mirror deletions/renames of backed-up file types
    local f
    ( cd "$dest" && for f in $PATTERNS; do [ -e "$OLDPWD/$f" ] || rm -f "$f"; done )

    bgit -C "$wt" add -A -- "$SUBDIR" 2>/dev/null
    if ! bgit -C "$wt" diff --cached --quiet 2>/dev/null; then
        local msg="Auto-backup $SUBDIR $(date '+%Y-%m-%d %H:%M:%S')"
        [ -n "$GOALS" ] && msg="$msg make $GOALS"
        bgit -C "$wt" commit -q -m "$msg" >/dev/null 2>&1
        log "committed"
    fi

    # push if local branch has commits the remote doesn't (catches up
    # after offline periods too)
    if [ -n "$(git rev-list -n1 "$BRANCH" --not --remotes=origin 2>/dev/null)" ]; then
        if [ $VERBOSE -eq 1 ]; then
            (cd "$wt" && bgit push origin "$BRANCH")
        else
            push_bg "$wt"
        fi
    fi
}

main
exit 0
