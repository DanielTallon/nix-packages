# The two scripts that manage window widths in niri, run as user services.
#   centerExpand    Meta+C: centers the focused column and widens it to the next
#                   preset. Its `watch` mode, the service, puts the width back
#                   once focus moves to another column on that workspace.
#   loneWindowWide  a window alone on its workspace gets the wide preset (2/3),
#                   and goes back to 1/2 when another joins it. One resized by
#                   hand while wide is left alone from then on.
# `niri` is the niri command they call.
{ pkgs, niri }:
{
  centerExpand = pkgs.writers.writePython3Bin "niri-center-expand" {
    flakeIgnore = [ "E501" ];
  } ''
    import json
    import os
    import subprocess
    import sys
    import time

    NIRI = "${niri}"
    # Keep these in step with layout { } in niri/config.kdl.
    GAPS = 12
    PRESETS = [0.33333, 0.5, 0.66667]
    STATE = os.path.join(os.environ.get("XDG_RUNTIME_DIR", "/tmp"), "niri-center-expand.json")


    def niri(*args):
        return subprocess.run([NIRI, "msg", *args], capture_output=True, text=True).stdout


    def query(what):
        return json.loads(niri("--json", what))


    def load_state():
        try:
            with open(STATE) as f:
                return json.load(f)
        except (OSError, ValueError):
            return None


    def drop_state():
        try:
            os.remove(STATE)
        except FileNotFoundError:
            pass


    def percent(prop):
        return f"{prop * 100:.3f}%"


    def center_expand():
        win = query("focused-window")
        if win is None or win["is_floating"]:
            niri("action", "center-column")
            return
        state = load_state()
        if state is None or state["id"] != win["id"]:
            # Turn the tile's width back into a share of the screen, the
            # way niri sizes columns: (screen - gaps) * share - gaps.
            # Within half a percent of a preset counts as that preset.
            screen = query("focused-output")["logical"]["width"]
            prop = (win["layout"]["tile_size"][0] + GAPS) / (screen - GAPS)
            near = min(PRESETS, key=lambda p: abs(p - prop))
            if abs(near - prop) < 0.005:
                prop = near
            wider = [p for p in PRESETS if p > prop + 0.005]
            if wider:
                with open(STATE, "w") as f:
                    json.dump({"id": win["id"], "width": percent(prop)}, f)
                niri("action", "set-window-width", "--id", str(win["id"]), percent(wider[0]))
                wait_for_resize(win["layout"]["tile_size"][0])
        niri("action", "center-column")


    def wait_for_resize(old_width):
        # Niri centers a column by the size its window has drawn at, and
        # some apps (Brave) take a moment to redraw at the new width, so
        # centering straight away leaves them off center. Give it up to a
        # second.
        for _ in range(50):
            win = query("focused-window")
            if win is None or abs(win["layout"]["tile_size"][0] - old_width) >= 1:
                return
            time.sleep(0.02)


    def focus_changed(focused_id):
        state = load_state()
        if state is None or focused_id is None or focused_id == state["id"]:
            return
        windows = {w["id"]: w for w in query("windows")}
        widened = windows.get(state["id"])
        focused = windows.get(focused_id)
        if widened is None or widened["is_floating"]:
            drop_state()  # closed, or floating now; nothing to put back
        elif focused is None or focused["is_floating"]:
            return
        elif focused["workspace_id"] != widened["workspace_id"]:
            return  # another workspace or monitor; this one stays centered
        elif focused["layout"]["pos_in_scrolling_layout"][0] != widened["layout"]["pos_in_scrolling_layout"][0]:
            niri("action", "set-window-width", "--id", str(state["id"]), state["width"])
            drop_state()


    def watch():
        drop_state()  # niri restarted, so the ids in it are stale
        stream = subprocess.Popen([NIRI, "msg", "--json", "event-stream"],
                                  stdout=subprocess.PIPE, text=True)
        for line in stream.stdout:
            event = json.loads(line)
            if "WindowFocusChanged" in event:
                focus_changed(event["WindowFocusChanged"]["id"])
        raise SystemExit(stream.wait() or 1)


    if sys.argv[1:] == ["watch"]:
        watch()
    else:
        center_expand()
  '';

  loneWindowWide = pkgs.writers.writePython3Bin "niri-lone-window-wide" {
    flakeIgnore = [ "E501" ];
  } ''
    import json
    import subprocess
    import time

    NIRI = "${niri}"
    WIDE = "66.667%"
    NORMAL = "50%"

    windows = {}  # id -> window from the event stream
    widened = {}  # id -> {"at": time we widened it, "width": its width after}
    by_hand = set()  # ids resized by hand while wide; never widened again


    def width(win):
        return win["layout"]["tile_size"][0]


    def set_width(win_id, change):
        subprocess.run([NIRI, "msg", "action", "set-window-width", "--id", str(win_id), change])


    def reconcile(ws):
        """Widen a lone tiled window on ws, or narrow wide ones that have company."""
        if ws is None:
            return
        tiled = [w for w in windows.values()
                 if w["workspace_id"] == ws and not w["is_floating"]]
        if len(tiled) == 1:
            win = tiled[0]
            if win["id"] not in widened and win["id"] not in by_hand:
                set_width(win["id"], WIDE)
                widened[win["id"]] = {"at": time.monotonic(), "width": None}
            return
        for win in tiled:
            state = widened.pop(win["id"], None)
            if state is not None and (state["width"] is None or abs(width(win) - state["width"]) < 1):
                set_width(win["id"], NORMAL)


    def layout_changed(win_id, layout):
        windows[win_id]["layout"] = layout
        state = widened.get(win_id)
        if state is None:
            return
        # Resizes just after ours are ours (and its animation); later ones
        # mean the width was changed by hand, so leave it alone from then on.
        if time.monotonic() - state["at"] < 1:
            state["width"] = layout["tile_size"][0]
        elif state["width"] is not None and abs(layout["tile_size"][0] - state["width"]) >= 1:
            del widened[win_id]
            by_hand.add(win_id)


    stream = subprocess.Popen([NIRI, "msg", "--json", "event-stream"],
                              stdout=subprocess.PIPE, text=True)
    for line in stream.stdout:
        event = json.loads(line)
        if "WindowsChanged" in event:
            windows = {w["id"]: w for w in event["WindowsChanged"]["windows"]}
            for ws in {w["workspace_id"] for w in windows.values()}:
                reconcile(ws)
        elif "WindowOpenedOrChanged" in event:
            win = event["WindowOpenedOrChanged"]["window"]
            old = windows.get(win["id"])
            windows[win["id"]] = win
            if win["is_floating"]:
                widened.pop(win["id"], None)
            if old is None:
                reconcile(win["workspace_id"])
            elif old["workspace_id"] != win["workspace_id"] or old["is_floating"] != win["is_floating"]:
                # Its pixel width changes on a monitor with another
                # size or scale; measure it again rather than calling
                # that a resize by hand.
                if win["id"] in widened:
                    widened[win["id"]] = {"at": time.monotonic(), "width": None}
                reconcile(old["workspace_id"])
                reconcile(win["workspace_id"])
        elif "WindowClosed" in event:
            win_id = event["WindowClosed"]["id"]
            gone = windows.pop(win_id, None)
            widened.pop(win_id, None)
            by_hand.discard(win_id)
            if gone is not None:
                reconcile(gone["workspace_id"])
        elif "WindowLayoutsChanged" in event:
            for win_id, layout in event["WindowLayoutsChanged"]["changes"]:
                if win_id in windows:
                    layout_changed(win_id, layout)
    raise SystemExit(stream.wait() or 1)
  '';
}
