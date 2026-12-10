    refresh)   ensure ;;
    lock)
        # `lock preview [THEME]`: a lock theme in a window, never locking.
        # THEME is a lock theme's or a desktop theme's name; without one, the
        # desktop theme's lock.
        if [[ ${2-} == preview ]]; then
            QS_LOCK_THEME=${3-} exec qs -p "$cfg/LockPreview.qml" --no-duplicate
        fi
        [[ -z ${2-} ]] || { usage >&2; exit 1; }
        noctalia_lock() { exec noctalia msg session lock; }
        # One lock at a time.
        exec 9>"${XDG_RUNTIME_DIR:-/tmp}/wallpaperpicker-lock.flock"
        flock -n 9 || exit 0
        # No desktop theme on (or no picker running to say): Noctalia's lock.
        theme=""
        if [[ -e $link ]]; then
            theme=$(qs -p "$link" ipc call desktopTheme get 2>/dev/null) || theme=""
        fi
        [[ -n $theme ]] || noctalia_lock
        # The theme's lock, in its own instance. It writes $state once every
        # screen is locked (about 4 s); till then (15 s at most) Noctalia's
        # stands by.
        state="${XDG_RUNTIME_DIR:-/tmp}/wallpaperpicker-lock.$$"
        rm -f "$state"
        WALLPAPERPICKER_LOCK_STATE=$state qs -p "$cfg/Lock.qml" --no-duplicate >/dev/null 2>&1 9>&- &
        pid=$!
        for _ in {1..150}; do
            [[ -e $state ]] && break
            kill -0 "$pid" 2>/dev/null || break
            sleep 0.1
        done
        if [[ ! -e $state ]]; then
            echo "wallpaperpicker: the themed lock didn't lock the screen, using Noctalia's" >&2
            kill "$pid" 2>/dev/null || true
            wait "$pid" 2>/dev/null || true
            noctalia_lock
        fi
        rc=0
        wait "$pid" || rc=$?
        rm -f "$state"
        # 0: unlocked with the right password. 3: the compositor ended it or
        # another lock holds the screen. Anything else (a crash) may have left
        # the screen locked with nothing to type into: Noctalia's takes over.
        case $rc in
            0 | 3) exit 0 ;;
            *) echo "wallpaperpicker: the themed lock ended unexpectedly ($rc), using Noctalia's" >&2
               noctalia_lock ;;
        esac ;;
