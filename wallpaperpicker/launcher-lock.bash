    refresh)   ensure ;;
    lock)
        # `lock preview [THEME]`: a lock theme in a window, never locking.
        # THEME is a lock theme's or a desktop theme's name; without one, the
        # desktop theme's lock.
        if [[ ${2-} == preview ]]; then
            QS_LOCK_THEME=${3-} exec qs -p "$cfg/LockPreview.qml" --no-duplicate
        fi
        [[ -z ${2-} ]] || { usage >&2; exit 1; }
        # With QS_LOCK_THEN=suspend (the power menu's Sleep), the themed lock
        # suspends once it's up, and Noctalia's standing in does the same.
        noctalia_lock() {
            if [[ ${1-} != locked && ${QS_LOCK_THEN-} == suspend ]]; then
                exec noctalia msg session lock-and-suspend
            fi
            exec noctalia msg session lock
        }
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
               noctalia_lock locked ;;
        esac ;;
    power)
        # The power menu: the desktop theme's scene, on the output in focus;
        # with no theme on (or no picker running, or it not answering),
        # Noctalia's session menu.
        [[ -z ${2-} ]] || { usage >&2; exit 1; }
        theme=""
        if [[ -e $link ]]; then
            theme=$(qs -p "$link" ipc call desktopTheme get 2>/dev/null) || theme=""
        fi
        if [[ -n $theme ]]; then
            out=$(niri msg focused-output 2>/dev/null | sed -n "1s/.*(\\(.*\\))\$/\\1/p") || out=""
            qs -p "$link" ipc call powerMenu toggle "$out" >/dev/null 2>&1 && exit 0
            echo "wallpaperpicker: the themed power menu didn't answer, using Noctalia's" >&2
        fi
        exec noctalia msg panel-toggle session ;;
    launcher)
        # The app launcher, on the output in focus. `launcher style NAME`
        # picks its form (Ctrl+Tab does too, inside it).
        case ${2-} in
            "")
                ensure
                out=$(niri msg focused-output 2>/dev/null | sed -n "1s/.*(\\(.*\\))\$/\\1/p") || out=""
                exec qs -p "$link" ipc call launcher toggle "$out" ;;
            style)
                case ${3-} in
                    wheel | dial) name=dial ;;
                    trie | catalogue) name=$3 ;;
                    catalog) name=catalogue ;;
                    *) usage >&2; exit 1 ;;
                esac
                ensure
                qs -p "$link" ipc call launcher style "$name" >/dev/null ;;
            *) usage >&2; exit 1 ;;
        esac ;;
    themes)
        # The desktop theme chooser, on the output in focus (niri; elsewhere
        # the compositor picks).
        [[ -z ${2-} ]] || { usage >&2; exit 1; }
        ensure
        out=$(niri msg focused-output 2>/dev/null | sed -n "1s/.*(\\(.*\\))\$/\\1/p") || out=""
        exec qs -p "$link" ipc call themeWindow toggle "$out" ;;
    widgets)
        # The desktop widgets' screen: `widgets screen NAME` moves them to
        # that output ("" for the largest).
        [[ ${2-} == screen ]] || { usage >&2; exit 1; }
        out=$(qs -p "$link" ipc call widgets screen "${3-}")
        [[ -z $out ]] || { echo "wallpaperpicker: $out" >&2; exit 1; } ;;
    pet | disc)
        # The rice's bar pet and workspace disc: on, off, toggle (off by
        # default). `wallpaperpicker pet` with nothing after opens its hub;
        # `pet screen NAME` moves it to that output ("" for the largest).
        target=$([[ $1 == pet ]] && echo pet || echo workspaceDisc)
        ensure
        case ${2-} in
            on)     exec qs -p "$link" ipc call "$target" enable ;;
            off)    exec qs -p "$link" ipc call "$target" disable ;;
            toggle) if [[ $(qs -p "$link" ipc call "$target" shown) == true ]]; then
                        exec qs -p "$link" ipc call "$target" disable
                    else
                        exec qs -p "$link" ipc call "$target" enable
                    fi ;;
            "")     [[ $1 == pet ]] || { usage >&2; exit 1; }
                    exec qs -p "$link" ipc call pet toggle ;;
            screen) [[ $1 == pet ]] || { usage >&2; exit 1; }
                    exec qs -p "$link" ipc call pet screen "${3-}" ;;
            *)      usage >&2; exit 1 ;;
        esac ;;
