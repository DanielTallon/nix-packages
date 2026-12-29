# nix-packages

<p align="center">
  <img src=".github/assets/nixos-chase-glitch.gif" width="600" alt="The plymouth-nixos-chase-glitch boot splash: the NixOS logo with a light chasing around the snowflake and a short red and cyan glitch burst"/>
</p>

Standalone, independently-installable Nix packages, packaged for personal
use and shared here in case they're useful to anyone else:

- **[`lgl-papercutter`](./lgl-papercutter)** — [LGL Papercutter](https://github.com/linuxgamerlife/lgl-papercutter), a Qt6/ImageMagick wallpaper editor for Linux. Pinned to `v0.3.0`, MIT licensed.
- **[`kenku-fm`](./kenku-fm)** — [Kenku FM](https://www.kenku.fm/), an offline-capable text-to-speech and soundboard app for tabletop audio. Built from upstream's `.deb` release. You can check out their GitHub [here](https://github.com/owlbear-rodeo/kenku-fm). Kenku-FM is proprietary/unfree.
- **[`jopdf`](./jopdf)** — [JOPDF](https://www.jopdf.com/), a free PDF editor, converter and reader (edit, OCR, compress, merge, sign). Built from upstream's `.deb`, which bundles its own Qt 5; runs under X11/XWayland. A [scheduled workflow](./.github/workflows/update-jopdf.yml) checks daily for a new release, builds it, and commits the bump. x86_64-linux only. JOPDF is proprietary/unfree.
- **[`boot-gardener`](https://github.com/DanielTallon/nix-packages/blob/main/boot-gardener)** — Boot Gardener, a bash (`jq` + `fzf`) tool for NixOS to pick, pin, prune, harvest, or garbage-collect boot-menu generations on Limine, systemd-boot, or GRUB, plus a rescue mode for a full `/boot` partition. Own project, MIT licensed.
- **[`nixed-error`](./nixed-error)** — explains a failed NixOS rebuild in plain words: what went wrong, the file and line, whether it's your config, upstream, or your machine, and how to fix it. Rule-based (no LLM, no network). This is my own project, and still very much in testing. It can be very useful, but it is nothing to write home about.
- **[`wallpaperpicker`](./wallpaperpicker)** — [kwepaperpicker](https://gitlab.com/theblackdon/qs-kwepaperpicker), packaged here as `wallpaperpicker`, a swatch-deck wallpaper picker for Quickshell. Brings its own icon font, and on KDE Plasma hands the chosen wallpaper to Plasma by default. Local patches add a trash button, a choice of transition and fill mode, and a transition on the picker's own screen. `wallpaperpicker-nixgl` is the same picker for Nix on other distros, and a Home Manager module (`homeModules.wallpaperpicker`) sets it up with autostart, a Plasma shortcut and colors from the wallpaper. See [wallpaperpicker](#wallpaperpicker) below. GPL-3.0-or-later.
- **[`flow-desktop`](./flow-desktop)** — [Flow Desktop](https://github.com/Flow-Tube/Flow-Desktop), a privacy-respecting YouTube and YouTube Music client (Tauri 2), built from source. Based on [olafkfreund/nixos-FlowTube](https://github.com/olafkfreund/nixos-FlowTube)'s package, tracking upstream main. A [scheduled workflow](./.github/workflows/update-flow-desktop.yml) checks weekly for new upstream commits and builds them: a bump that builds is committed straight to `main`, and one that fails opens a pull request with the build log. GPL-3.0.
- **[`photo2scan`](./photo2scan)** — turns phone photos of paper pages into a scanned-looking PDF: finds the page, undoes the camera angle, evens out the lighting. Handy for forms someone photographed at an angle and sent you. Also a [web page](https://danieltallon.github.io/nix-packages/photo2scan/) that works on Windows, Linux and phones with nothing to install, and also takes existing PDFs and Word files. See [photo2scan](#photo2scan) below. This is my own project, and MIT licensed.
- **[`nti`](./nti)** — Nix Temporary Install: try out programs from nixpkgs without a full system rebuild. They're kept in a plain list file you can see and edit by hand, and they are installed to your Nix user profile. When you take them off the list, they are gone from your profile. This works on NixOS and on other distros with Nix. See [nti](#nti) below. This is my own project, covered by the MIT license.
- **[`nixos-update-notifier`](#nixos-update-notifier)** — a notification when a new NixOS stable release is out, with an **Upgrade** button that moves your flake's inputs from the old release branch to the new one (`nixos-26.05` → `nixos-26.11`, `release-26.05` → `release-26.11`) and runs your test rebuild. Puts everything back if the build fails. Home Manager module: `homeModules.nixos-update-notifier`. Own project, MIT licensed.
- **[`plymouth-nixos-chase`](#plymouth-nixos-chase)** — a Plymouth boot splash: the official NixOS logo with a light chasing around the snowflake's six lambdas, one lit at a time. `plymouth-nixos-chase-glitch` adds short cyberpunk glitch bursts. Either can be recolored to any base16 color scheme (Nord, Dracula, Catppuccin…). Both also come as video files (1080p, lossless, and Steam Deck startup movie), and `nixos-chase-wallpaper` makes desktop wallpapers of the same logo in any base16 colour scheme. See [plymouth-nixos-chase](#plymouth-nixos-chase) below. Scripts MIT; logo artwork CC BY 4.0 (NixOS branding).
- **[`nixos-glitch-wallpaper`](#nixos-glitch-wallpaper)** — cyberpunk glitch wallpapers of the NixOS snowflake in neon on dark blue: stills at any size, a looping video with the boot splash's chasing light and glitch bursts, and a small logo for fastfetch. See [nixos-glitch-wallpaper](#nixos-glitch-wallpaper) below. Script MIT; logo artwork CC BY 4.0 (NixOS branding).
- **[`nixos-christmas-wallpaper`](#nixos-christmas-wallpaper)** — a Christmas live wallpaper at any size: snow piles up on the NixOS snowflake until it spins and drops it, next to a decorated tree and blinking lights. See [nixos-christmas-wallpaper](#nixos-christmas-wallpaper) below. Script MIT; logo artwork CC BY 4.0 (NixOS branding).
- **[`nixos-fuji-wallpaper`](#nixos-fuji-wallpaper)** — a samurai at snowy Mount Fuji, at any size, with the NixOS snowflake for a moon and stitched into the cape. See [nixos-fuji-wallpaper](#nixos-fuji-wallpaper) below. Script MIT; logo artwork CC BY 4.0 (NixOS branding).
- **[`noctalia-vinyl`](#noctalia-vinyl)** — a [Noctalia](https://github.com/noctalia-dev/noctalia-shell) plugin: a media player panel where the cover turns like a record, with seek, track controls and a ten band equalizer for everything that plays. The music ripples behind the equalizer's faders. See [noctalia-vinyl](#noctalia-vinyl) below. Own project, MIT licensed.
- **[`niri-noctalia`](#niri-noctalia)** — my Niri + [Noctalia](https://github.com/noctalia-dev/noctalia-shell) desktop for other distros (PikaOS, Debian, ...), as an extra session at the login screen. One command sets it up through Home Manager. Experimental. See [niri-noctalia](#niri-noctalia) below.
- **`brave-origin`, `proton-wineland`**: moved to nixpkgs in December 2026. The old names still work until March 2027; see [Moved to nixpkgs](#moved-to-nixpkgs-brave-origin-and-proton-wineland).

Each package is exposed on its own — installing or building one never pulls in the others.

## Binary cache

A [GitHub Action](./.github/workflows/cachix.yml) builds every x86_64-linux package on
each push to `main` and uploads them to [Cachix](https://danieltallon.cachix.org), so
`flow-desktop` and the rest download instead of compiling. `kenku-fm` and `jopdf`
are built there too but not uploaded: they're unfree, so not mine to redistribute.

On NixOS:

```nix
nix.settings = {
  substituters = [ "https://danieltallon.cachix.org" ];
  trusted-public-keys = [ "danieltallon.cachix.org-1:SZgjnye3onVT+RjHyc4LgDAhTVCJTf+9MZnSXxANFVs=" ];
};
```

Elsewhere, add the same two lines to `/etc/nix/nix.conf` as `extra-substituters = …`
and `extra-trusted-public-keys = …`, then restart the Nix daemon. Or, with the
[cachix](https://docs.cachix.org/installation) tool, run `cachix use danieltallon`.

## Usage

**Run without installing:**
```sh
nix run github:DanielTallon/nix-packages#lgl-papercutter
nix run github:DanielTallon/nix-packages#kenku-fm
nix run github:DanielTallon/nix-packages#boot-gardener
nix run github:DanielTallon/nix-packages#nixed-error
nix run github:DanielTallon/nix-packages#wallpaperpicker
nix run github:DanielTallon/nix-packages#flow-desktop
nix run github:DanielTallon/nix-packages#photo2scan -- -o form.pdf photo1.jpg photo2.jpg
nix run github:DanielTallon/nix-packages#nti
nix run github:DanielTallon/nix-packages#nixos-chase-wallpaper -- nord
nix run github:DanielTallon/nix-packages#nixos-glitch-wallpaper -- --size 2560x1440 --video
nix run github:DanielTallon/nix-packages#nixos-christmas-wallpaper -- --size 2560x1440
nix run github:DanielTallon/nix-packages#nixos-fuji-wallpaper -- --size 2560x1440
```
**Run without installing, and without flakes enabled:**
```sh
nix run --extra-experimental-features "nix-command flakes" github:DanielTallon/nix-packages#lgl-papercutter
nix run --extra-experimental-features "nix-command flakes" github:DanielTallon/nix-packages#kenku-fm
nix run --extra-experimental-features "nix-command flakes" github:DanielTallon/nix-packages#boot-gardener
nix run --extra-experimental-features "nix-command flakes" github:DanielTallon/nix-packages#nixed-error
nix run --extra-experimental-features "nix-command flakes" github:DanielTallon/nix-packages#wallpaperpicker
nix run --extra-experimental-features "nix-command flakes" github:DanielTallon/nix-packages#flow-desktop
nix run --extra-experimental-features "nix-command flakes" github:DanielTallon/nix-packages#photo2scan -- -o form.pdf photo1.jpg photo2.jpg
```

`nixed-error` with no arguments re-evaluates your system config and explains what fails.
To explain output you already have, pipe it in:
`sudo nixos-rebuild switch 2>&1 | nix run github:DanielTallon/nix-packages#nixed-error`.

**Install just one:**
```sh
nix profile install github:DanielTallon/nix-packages#lgl-papercutter
nix profile install github:DanielTallon/nix-packages#kenku-fm
nix profile install github:DanielTallon/nix-packages#boot-gardener
nix profile install github:DanielTallon/nix-packages#nixed-error
nix profile install github:DanielTallon/nix-packages#wallpaperpicker
nix profile install github:DanielTallon/nix-packages#flow-desktop
nix profile install github:DanielTallon/nix-packages#photo2scan
nix profile install github:DanielTallon/nix-packages#nti
```

(On distros other than NixOS, `wallpaperpicker` needs its nixGL build instead: see
[Other distros](#other-distros-pikaos-arch-fedora-).)

**As a flake input, per-package:**
```nix
inputs.nix-packages.url = "github:DanielTallon/nix-packages";

# then reference, e.g. in a NixOS or home-manager module:
inputs.nix-packages.packages.${pkgs.stdenv.hostPlatform.system}.boot-gardener
```

**As an overlay** (pulls all of them into `pkgs.*`; doesn't install anything by itself):
```nix
inputs.nix-packages.url = "github:DanielTallon/nix-packages";

nixpkgs.overlays = [ inputs.nix-packages.overlays.default ];
# now available anywhere in your config as pkgs.lgl-papercutter / pkgs.kenku-fm /
# pkgs.boot-gardener / pkgs.nixed-error /
# pkgs.wallpaperpicker / pkgs.flow-desktop / pkgs.photo2scan / pkgs.nti /
# pkgs.nixos-glitch-wallpaper / pkgs.nixos-christmas-wallpaper / pkgs.nixos-fuji-wallpaper
```

**As a Home Manager module** (just `wallpaperpicker` for now; see [its section](#home-manager)):
```nix
imports = [ inputs.nix-packages.homeModules.wallpaperpicker ];
programs.wallpaperpicker.enable = true;
```

## A note on `kenku-fm` and `jopdf`

Kenku FM and JOPDF are not my programs and are proprietary software.
This flake scopes nixpkgs' `allowUnfreePredicate` to just these two packages (see `flake.nix`), so
building or installing it works out of the box — no `NIXPKGS_ALLOW_UNFREE`
or `--impure` needed.

## wallpaperpicker

Start the picker, then open and close it from a key binding or a second terminal:

```sh
nix run github:DanielTallon/nix-packages#wallpaperpicker
nix run github:DanielTallon/nix-packages#wallpaperpicker -- toggle
```

(Installed, those are `wallpaperpicker` and `wallpaperpicker toggle`. `wallpaperpicker --help` lists the rest.)

**Not on NixOS?** Those commands won't show the picker on PikaOS, Arch, Fedora and the like. See
[Other distros](#other-distros-pikaos-arch-fedora-) for installing Nix and the commands that work there.

- **Desktop:** needs a Wayland desktop Quickshell runs on, such as KDE Plasma, Hyprland, Sway or niri. GNOME doesn't work.
- **Font:** the Material Symbols icon font comes with the package. Nothing to install.
- **Wallpaper:** on KDE Plasma it hands the chosen wallpaper to Plasma (`plasma-apply-wallpaperimage {}`). Elsewhere it draws the wallpaper itself, videos included. Plasma's command only takes images, so to use video wallpapers on Plasma, clear the command in the picker's settings (the gear at the top right).
- **Files:** settings and the matugen colour scheme are kept in `~/.config/wallpaperpicker` (an old `~/.config/kwepaperpicker` is moved there on first run). Wallpapers are read from `~/Pictures/wallpapers` by default.
- **Updates:** after an update, the running picker notices within about 15 seconds that a newer build is installed, and restarts itself on it (`wallpaperpicker refresh` does the same by hand). It waits while the picker is open. No logging out needed.

Added by this package's patches:

- **Trash:** the trash button by the heart (or Delete, pressed twice) moves the local wallpaper in front to the trash and unfavorites it. The one on the desktop can't be trashed; set another first.
- **Transition:** upstream ties its 16 transitions to its own desktop themes, so only the circle ever played. **TRANSITION** in the picker's settings picks any of them, a random one each time, or **Match theme** (the default): the desktop theme's own, or the circle with no theme on. Any other choice wins over the theme. It now also plays on the screen the picker is open on: the preview fades to the desktop behind the card as the picker closes.
- **Fill mode:** **FILL MODE** in the settings picks crop (upstream's only behavior), fit, stretch, center or tile, for the desktop and the full-screen preview.
- **Plasma:** Plasma draws the wallpaper there, so upstream plays no transitions on Plasma. Here the picker plays them in a see-through, click-through layer over Plasma's desktop (under windows and panels), has Plasma change the wallpaper underneath as the transition starts, and steps aside a moment after it ends. The fill mode is passed to Plasma as well (`--fill-mode`), so FILL MODE works on Plasma too, unless the command in the settings names a fill mode itself.
- **Preview:** the full-screen preview of the card in front shows only while peeking (hold Space), so the transition is your first full look at a new wallpaper. A switch in the settings brings back the always-on preview.
- **Desktop themes:** the 16 desktop themes of the rice the picker was cut from ([dhrruvsharma/shell](https://github.com/dhrruvsharma/shell)) are back, plus a 17th of this package's own, **Pixel Room** (below), set with the Home Manager module's `desktopTheme` option (below). Each draws a layer over the wallpaper, colored by it (Neon Noir's neon spill and rain, Broadsheet printing the wallpaper in halftone, Observatory's star chart of tonight's sky…), brings its own transition and gives the picker its fonts and corners. Their fonts come with the package, except Neon Noir's Fragile Bombers, which isn't in nixpkgs. Not drawn on Plasma.

### Home Manager

`homeModules.wallpaperpicker` sets the picker up the way I use it:

```nix
programs.wallpaperpicker = {
  enable = true;
  autostart = true;            # start in the background on login (default)
  hotkey = "Meta+Space";       # Plasma shortcut for `wallpaperpicker toggle`
  matugen.enable = true;       # the picker's own UI takes the wallpaper's colors
  plasmaColors = "matugen";    # and so does Plasma: a dark scheme from each wallpaper
  nixGL = true;                # other distros only, see below
  desktopTheme.theme = "cyberpunk";  # a desktop theme over the wallpaper (null: none)
  desktopTheme.reserve.top = 40;     # room your bar takes at the top, kept clear
};
```

- `matugen.enable` writes `~/.config/matugen/config.toml`, replacing any matugen config you have. Off, the picker goes back to its built-in colors.
- `plasmaColors` is how Plasma follows the wallpaper:
  - `"matugen"` replaces your color scheme with a dark one made from each wallpaper (needs `matugen.enable`).
  - `"accent"` keeps your scheme and turns on Plasma's own accent color from wallpaper, so only highlights, selection and focus follow it. Coming from `"matugen"`, it puts back plasma-manager's `workspace.colorScheme` at the next login, if you set one.
  - `null` (the default) leaves Plasma's colors alone. To leave `"matugen"` this way, pick a scheme yourself in System Settings → Colors & Themes.
- `hotkey` and `plasmaColors` need [plasma-manager](https://github.com/nix-community/plasma-manager)'s Home Manager module imported as well. Everything else works on any desktop the picker runs on. On others, bind `wallpaperpicker toggle` to a key in the desktop's own config (in niri: `Mod+Space { spawn "wallpaperpicker" "toggle"; }`).
- `desktopTheme.theme` is one of `hud`, `terminal` (Mainframe), `cosmos` (Astral), `zen` (Still), `xianxia` (Cave Abode), `cyberpunk` (Neon Noir), `wabisabi`, `artdeco`, `gothic` (Cathedral), `newspaper` (Broadsheet), `wasteland`, `observatory`, `abyss`, `pixelroom` (Pixel Room), `gloam` (Gloam), `vesper` (Vesper), `moonwake` (Moonwake), `theorem` (Theorem) or `briar` (Briar); the option's description says what each draws. Its own transition plays while **TRANSITION** in the picker's settings is on **Match theme**. A rebuild changes the theme within a few seconds, no restart needed. To switch from the keyboard, bind `wallpaperpicker theme next` and `wallpaperpicker theme previous` (also `toggle`, `off`, `reset` or a theme's name; `wallpaperpicker theme list` lists them), e.g. in niri: `Mod+Ctrl+Space { spawn "wallpaperpicker" "theme" "next"; }`. A notice names each theme as it comes on. In the picker, **DESKTOP THEME** at the top of the settings (the gear) steps through them with ‹ ›, and clicking the theme's name opens a menu of all of them; T and Shift+T step through them too.
- **Picker looks:** besides the deck of swatch cards, the picker can be a **fan** (blades of whole wallpapers opening from a numbered dial on the screen's edge; drag the dial anywhere along the edge, double-click it to send it back) or a **carousel** (whole wallpapers round a ring in 3D), both from the same rice. Choose under **PICKER LOOK** in the settings, with the header's look button, or with D. Choosing a wallpaper in either brings it forward as the rest fade, then the wallpaper's own transition plays as the picker goes.
- **Lock screens:** each desktop theme has a matching lock screen from the rice. `wallpaperpicker lock` shows it while a desktop theme is on, and Noctalia's own lock when none is (or the picker isn't running). It runs as a separate process and checks the password with the system's `login` PAM service. If it hasn't locked every screen within 15 seconds, or it ends any way other than the right password (a crash), Noctalia's lock takes over, so you're never left at a locked screen with nothing to type into. `wallpaperpicker lock preview [THEME]` shows a lock theme without locking anything (any input "unlocks", Esc leaves); THEME is a desktop theme's name, and without one it's the current theme's lock. Bind `wallpaperpicker lock` to a key (in niri: `Mod+Alt+L { spawn "wallpaperpicker" "lock"; }`), or use it as a custom command in Noctalia's idle settings; Noctalia's own Lock button and lock-before-sleep stay Noctalia's. A themed lock takes about 4 seconds to cover the screen.
- **Power menu:** `wallpaperpicker power` opens the desktop theme's power menu, a scene in the theme's own style (a game's pause menu for HUD, an ncurses dialog for Mainframe, neon signs in the rain for Neon Noir, an RPG's dialog box for Pixel Room…), on the screen in focus. With no theme on, or the picker not answering, it opens Noctalia's session menu instead. Lock and Sleep go through `wallpaperpicker lock` (Sleep suspends once the lock is up; if the themed lock fails, Noctalia's lock and suspend stand in). Log out, Restart and Shut down play the scene's ending first, and Esc or a click turns it back until it's done; if the command is refused, a notification says why and the menu comes back. Keys: arrows or Tab, Enter, 1–5 or L S O R P, Esc. Bind it in niri with `Mod+X { spawn "wallpaperpicker" "power"; }`.
- **Workspace disc:** the rice's workspace disc, a dial in a screen corner with a chamber for each of niri's workspaces on the screen in focus (it follows the focus between screens). Hover it to open it out, click a chamber to go there, drag it to another corner. It takes the desktop theme's skin (Gris for HUD, Mainframe, Neon Noir, Art Deco, Wasteland, Vesper and Briar; Waterwheel for Still, Wabi-sabi, Cave Abode, Gloam and Moonwake; Pixel, a heart for each workspace, for Pixel Room; Cog for the rest), and with no theme on the one set as `skin` (`default` for Cog, `waterwheel`, `gris`, `pixel`); `"skinFollowsTheme": false` keeps `skin` always. These and its other settings are in `workspacedisc.json` in the picker's state folder (`~/.config/wallpaperpicker`). Off until `wallpaperpicker disc on` (`off`, `toggle`). In a top corner it tucks into the screen's corner beside Noctalia's bar, as it does at the bottom. niri only.
- **Bar pet:** the rice's pet (Mochi to begin with; a cat, fox or bunny), walking the empty stretches of Noctalia's bar, napping, chattering in a speech bubble under the bar, and dressing for the desktop theme. Click it for its hub, a small launcher: search apps and actions, `>command`, `=sum`, `?web search`, `remind in 10m tea`, pinned "tricks", and pat, feed, play, nap. Right-click or scroll over it to pat it, and drag it to move it. Off until `wallpaperpicker pet on` (`off`, `toggle`); `wallpaperpicker pet` alone opens the hub, and `wallpaperpicker pet screen DP-1` moves it to another screen (by default it lives on the largest). Noctalia doesn't say where its bar's widgets are, so the picker looks at a picture of the bar (only the bar's strip, every 20 seconds and when the music or workspaces change) to find the empty stretches; crossing a widget, the pet turns see-through. It sits in the same layer as the bar, so if Noctalia restarts, its bar can end up over the pet until the picker restarts. Its settings are in `pet.json` in the state folder.
- **Desktop widgets:** the rice's desktop widgets come along too: a clock with a face for each desktop theme (and a plain one without), a music player for whatever's playing, a system monitor (CPU, memory, temperature, disk) and a dad joke every ten minutes, plus a calendar of this package's own (this month with today marked; ‹ › page through the months, and the month's name comes back to this one). **DESKTOP WIDGETS** in the picker's settings switches each on or off (all start off), and you drag them into place on the desktop. They go on the largest screen; with more than one connected, choose another under the same heading or with `wallpaperpicker widgets screen DP-1` (no name goes back to the largest). If the chosen one is unplugged, they move to the largest until it is back; they sit over the wallpaper and under your windows. `qs` IPC switches them too (`wallpaperpicker`'s instance, target `widgets`: `toggle clock`, `enable music`, `resetPositions`…). The rice's lyrics widget (Spotify only, through a login cookie) and its visualizer are left out. A theme chosen that way stays until `desktopTheme.theme` changes, or until `wallpaperpicker theme reset` goes back to it. `desktopTheme.reserve.{top,bottom,left,right}` is how many pixels another program's bar takes on that edge, so the theme's ornaments stay clear of it.
- **Gloam:** a desktop theme of this package's own: a quiet fern grotto far underground, lit by seed-pod lamps. Over the wallpaper, the screen's edges sink into deep blue, ferns with curled tips grow up in the corners and three lamps hang top right. The widgets sit in dark blue panes with ferns along the foot, and the clock lights a seed for each hour. Its lock, "Lamplighter", brightens a great lamp as you type and keeps your remaining tries as small lamps, lit or out. Its power menu hangs one lamp for each choice. Its wallpaper transition, also in the picker's TRANSITION list as **Lamplight**, opens pools of light until the new picture is lit. Lit and unlit differ by brightness, so none of it relies on telling hues apart. Its files are in `gloam/`.
- **Vesper, Moonwake, Theorem and Briar:** four more desktop themes of this package's own, which share one lock, power menu, clock and layer (`nocturne/`) and each bring a place, a mark, a palette and their own words. **Vesper** is a candlelit room above a rainy city: velvet curtains, and a candle that burns down over the hour on its clock. **Moonwake** is a ridge of pines in the mist under tonight's moon, in its real phase. **Theorem** is geometry in violet and gold light, its clock's figure gaining a line each hour. **Briar** is a garden gone wild: thorned vines, a door ajar at the end of the path, and a wild rose that is shut at noon and open wide at midnight. On the lock, each character you type brings the mark on: the candle flares, the moon waxes, the figure gains a line, the rose opens (and Vesper's password is drops of blood). The tries you have left are three small marks, lit or out. The power menu has one mark for each choice: candles on a window sill, moons crossing the sky, figures at the corners of a pentagon, or an arch of roses. Lit and unlit differ by brightness and shape, not by hue alone. Their wallpaper transitions are also in the picker's TRANSITION list as **Curtain**, **Moonrise**, **Proof** and **Bloom**.
- **Pixel Room:** a desktop theme of this package's own, after [chiezu](https://github.com/chiezuru)'s pink pixel-art rice [chiezus-rice](https://github.com/chiezuru/chiezus-rice). It keeps one palette, plum and candy pink, whatever the wallpaper. Over the wallpaper, the screen's edges are dithered into plum with a few sparkles, and a nameplate for your room sits bottom right with a bunny peeking over it. The picker's panels get a pixel-stepped pink line with a heart, the widgets pixel frames, chunky pixel meters (lit cells bright, empty ones dark, so they read without the pink), pixelated album art and a desk clock with the bunny on top, all set in Maple Mono (which comes with the package), and the bar pet becomes Mochi the capybara in pixel art. Its lock, "Title Screen", melts the desktop away in pixel columns onto your room as a game's title screen, the bunny hopping in the middle: each character you type is a heart in the dialog box, and the hearts in the corner are the tries left (full or empty, so they read by shape). Its power menu is an RPG's dialog ("what will you do?") with a pointer in the choices beside it, and the bunny says good night before a shut-down. The workspace disc gets a Pixel skin (the current workspace a big full heart, ones with windows pale hearts, empty ones outlines), and its wallpaper transition, also in the picker's TRANSITION list as **Pixels**, breaks the old wallpaper into blocks from the bottom left, each flashing pink as it goes. The lock and the power menu make chiezu's soft little beeps. Its sprites (`pixel-room/modules/lock/themes/pixelroom/PixArt.js`), its shaders (`pxrect` and `melt` in `pixel-room/shaders`, and the Pixels transition, adapted from its `dissolve`) and its sounds (`pixel-room/sounds`) are chiezu's, which chiezus-rice's README shares freely ("all the sounds, pixel art and shaders, i made those for this rice"); its QML is this package's own, written for the picker, since the rest of chiezus-rice has no license. The wallpapers and fonts chiezus-rice uses that aren't chiezu's aren't included.
- The picker sets the wallpaper on Plasma and draws it itself elsewhere, so one config works for a Plasma user and a niri user alike, or for both sessions on one machine.

#### Home Manager on other distros

For a distro other than NixOS (PikaOS, Fedora, Arch, ...), there's a starter flake with all of
the above, plasma-manager and nixGL already wired in. Nix needs flakes enabled (add
`--extra-experimental-features "nix-command flakes"` to each `nix` command otherwise).

```sh
mkdir -p ~/.config/home-manager && cd ~/.config/home-manager
nix flake init -t github:DanielTallon/nix-packages#wallpaperpicker-home
```

1. In `flake.nix`, set `username` to your login name (`whoami`).
2. In `home.nix`, check the `programs.wallpaperpicker` settings. On NVIDIA's proprietary
   driver, change `defaultWrapper` to `"nvidia"` there, and add `--impure` to every switch below.
3. Switch to it (the first time, this runs Home Manager without installing it):

   ```sh
   nix run home-manager/master -- switch --flake ~/.config/home-manager
   ```

   After that, `home-manager switch --flake ~/.config/home-manager` applies changes, and
   `nix flake update` in that folder followed by a switch updates everything.
4. Log out and back in. The picker starts in the background; Meta+Space opens it.

Add your other Nix packages to `home.packages` in `home.nix`. The [binary cache](#binary-cache)
saves building the picker yourself.

### Other distros (PikaOS, Arch, Fedora, ...)

The picker runs on any distro with Nix, alongside the distro's own packages. It
doesn't need NixOS.

**1. Install Nix,** if you haven't. The [official installer](https://nixos.org/download/#nix-install-linux)
(answer yes to its questions):

```sh
sh <(curl --proto '=https' --tlsv1.2 -L https://nixos.org/nix/install) --daemon
```

Open a new terminal afterwards. Then turn on flakes, which the commands below use:

```sh
mkdir -p ~/.config/nix
echo "experimental-features = nix-command flakes" >> ~/.config/nix/nix.conf
```

Optionally, add the [binary cache](#binary-cache) so the picker downloads instead of building.

**2. Graphics drivers.** Programs from Nix can't find the distro's graphics drivers on
their own: the picker starts, then never appears (the log shows `qt.qpa.wayland: EGL not
available`). [nixGL](https://github.com/nix-community/nixGL) fixes that, so use the
nixGL commands below, not plain `wallpaperpicker`:

- **Intel, AMD or nouveau (Mesa):** `wallpaperpicker-nixgl` is the picker with nixGL built in.
- **NVIDIA's proprietary driver** (any GeForce card on the official driver): nixGL has to
  read the installed driver's version, which needs `--impure`. The first run downloads the
  matching driver from NVIDIA, a few hundred MB. After the distro updates the driver, reboot,
  then update as shown below so the versions match again.

**3. Try it, install it, or set it up with Home Manager.**

*Try it without installing.* `toggle` starts the picker in the background if it isn't
running, then opens it. Run it again to close it.

```sh
# Mesa
nix run github:DanielTallon/nix-packages#wallpaperpicker-nixgl -- toggle
# NVIDIA
nix run --impure github:nix-community/nixGL -- nix run github:DanielTallon/nix-packages#wallpaperpicker -- toggle
```

*Install it.*

```sh
# Mesa
nix profile install github:DanielTallon/nix-packages#wallpaperpicker-nixgl
# NVIDIA: the picker, plus a `nixGL` command matched to your driver
nix profile install github:DanielTallon/nix-packages#wallpaperpicker
nix profile install --impure github:nix-community/nixGL
```

Then bind a key to `wallpaperpicker toggle` (Mesa) or `nixGL wallpaperpicker toggle`
(NVIDIA): on Plasma, System Settings → Shortcuts → Add New → Command or Script. Always
open it with that command. A plain `wallpaperpicker toggle` closes and opens a picker
that's already running, but if it isn't running (after a reboot, say), it starts one
without the drivers.

On desktops other than Plasma, where the picker draws the wallpaper itself, also start
it on login so the wallpaper is there before you open it: add `wallpaperpicker` (or
`nixGL wallpaperpicker`) to the desktop's autostart. On Plasma that's optional.

To update: `nix profile upgrade --all` (on NVIDIA, `nix profile upgrade --all --impure`,
which also matches nixGL to a newly updated driver; reboot after the driver update first).

*Set it up with Home Manager*, so autostart, the shortcut and the colors are configured
for you: see [Home Manager on other distros](#home-manager-on-other-distros).

Don't use nixGL on NixOS. It replaces the system's drivers with nixGL's.

## Updating a package

`lgl-papercutter` and `kenku-fm` are pinned (source + hash), so they won't
pick up new upstream releases automatically — that's intentional, for
reproducibility. To update one:

1. Update `version` (and `rev`, for `lgl-papercutter`) in the relevant
`lgl-papercutter.nix` or `kenku-fm.nix`.
2. Set `hash`/`sha256` to a dummy value (`lib.fakeHash`, or any obviously
wrong string).
3. Run `nix build .#<name>`. It'll fail with a hash mismatch — copy the
`got:` value from the error into `hash`/`sha256`.
4. Rebuild, confirm it runs, commit.

`boot-gardener` is my own TUI tool with no upstream to track, so this
doesn't apply — just check back here to get the updated `version`. If you
have it as a flake input, `nix flake update nix-packages` pulls in whatever's on `main`.

`nixed-error` is my own project too, and its source lives in `nixed-error/`
itself (see its README and CLAUDE.md), so there is no upstream to bump.

## Structure

```text
nix-packages/
├── flake.nix                       # every package, overlay and module
├── limine-pins.json
├── .github/
│   ├── assets/
│   │   ├── nixos-chase-glitch.gif  # the animation at the top of this README
│   │   ├── nixos-christmas-wallpaper.webp # preview in its section
│   │   ├── nixos-fuji-wallpaper.webp # preview in its section
│   │   └── nixos-glitch-wallpaper.webp # preview in its section
│   └── workflows/
│       ├── cachix.yml              # builds everything, fills the binary cache
│       ├── nixed-cache.yml         # caches nixed's patched niri for the laptop
│       ├── pages.yml               # publishes photo2scan's web page
│       ├── update-flow-desktop.yml # weekly Flow bump, pushed to main (PR if it fails)
│       └── update-jopdf.yml        # daily JOPDF bump, committed when it builds
├── lgl-papercutter/
│   └── lgl-papercutter.nix
├── kenku-fm/
│   └── kenku-fm.nix
├── jopdf/
│   ├── jopdf.nix
│   ├── sources.json                # version + hash, kept current by update.sh
│   └── update.sh
├── boot-gardener/
│   ├── boot-gardener.nix
│   └── README.md
├── nixed-error/
│   ├── nixed-error.nix
│   ├── nixed_error.py              # the tool itself
│   ├── rules.toml
│   ├── README.md
│   └── tests/                      # one broken config per case + expected output
├── wallpaperpicker/
│   ├── wallpaperpicker.nix
│   ├── *.patch                     # trash, transitions, fill mode, lock screen…
│   ├── launcher-lock.bash
│   ├── home-module.nix             # homeModules.wallpaperpicker
│   └── home-template/              # templates.wallpaperpicker-home
│       ├── flake.nix
│       └── home.nix
├── plymouth-nixos-chase/
│   ├── package.nix                 # the theme; .videos renders it as video
│   ├── logo-chase.py               # writes the chase frames from the logo SVG
│   ├── logo-glitch.py              # adds the glitch bursts
│   ├── logo-scheme.py              # recolors the logo from a base16 scheme
│   ├── logo-wallpaper.py           # draws the logo as a wallpaper
│   ├── wallpaper.nix               # nixos-chase-wallpaper
│   ├── wallpapers.nix              # .wallpapers, a ready-made set
│   ├── nixos-chase.script          # Plymouth script: frame loop and prompts
│   └── LICENSE-MIT                 # for the script's Muddyblack origin
├── nixos-glitch-wallpaper/
│   ├── package.nix                 # the command, with its own font
│   ├── nixos-glitch-wallpaper.py   # draws the stills, video frames and logo
│   └── wallpapers.nix              # .wallpapers, a ready-made set
├── nixos-christmas-wallpaper/
│   ├── package.nix                 # the command
│   ├── nixos-christmas-wallpaper.py # simulates the snow, draws the video or a still
│   └── wallpapers.nix              # .wallpapers, a ready-made set
├── nixos-fuji-wallpaper/
│   ├── package.nix                 # the command
│   ├── nixos-fuji-wallpaper.py     # draws the picture
│   └── wallpapers.nix              # .wallpapers, a ready-made set
├── noctalia-vinyl/
│   ├── package.nix                 # fills in pipewire, cava, wpctl, busctl paths
│   └── plugin/                     # the plugin: plugin.toml, panel.luau, eq.luau, lib/
├── niri-noctalia/
│   ├── cli.nix, cli.sh             # the setup command
│   ├── home-module.nix             # homeModules.niri-noctalia
│   ├── home-configuration.nix      # lib.niriNoctaliaHome, used by template/
│   ├── template/                   # what setup writes to ~/.config/niri-noctalia
│   ├── local.kdl                   # starter file for monitors and own keybinds
│   ├── system.sh                   # the parts that need sudo
│   ├── pam-shim.c                  # lets the lock screen check passwords on Debian
│   ├── niri.nix, *.patch           # niri with my patches (also used by nixed)
│   ├── width-tools.nix, tools.nix, scripts/ # keybind helpers (also used by nixed)
│   └── rice/                       # the look, copied from my dotfiles
├── flow-desktop/
│   ├── flow-desktop.nix
│   └── update.sh                   # bumps rev, version and hashes to upstream main
├── photo2scan/
│   ├── photo2scan.nix
│   ├── photo2scan.py
│   └── web/
│       └── index.html
├── nti/
│   ├── nti.nix
│   └── nti.sh
└── nixos-update-notifier/
    ├── nixos-update-notifier.nix
    ├── nixos-update-notifier.sh
    └── home-module.nix             # homeModules.nixos-update-notifier
```

## Moved to nixpkgs: brave-origin and proton-wineland

Both packages are in nixpkgs now, so this repo no longer builds them. The old
names still work until March 2027: they give you the nixpkgs package and print
a warning naming the replacement. Switch over before then:

| Old name here | nixpkgs |
| --- | --- |
| `brave-origin` | `pkgs.brave-origin` (same profile folder, `~/.config/BraveSoftware/Brave-Origin`) |
| `proton-wineland` (AVX2) | `pkgs.proton-wineland-v3-bin` |
| `proton-wineland-x86_64` | `pkgs.proton-wineland-bin` |

**Keep your Wineland choice in Steam.** nixpkgs names the tools
**Proton-Wineland-v3** and **Proton-Wineland**. If you used the AVX2 package
from here, rename the nixpkgs one so games keep the tool you picked:

```nix
programs.steam.extraCompatPackages = [
  (pkgs.proton-wineland-v3-bin.overrideAttrs { steamDisplayName = "Proton-Wineland"; })
];
```

### Notes: The Witcher 3 5.x ("Remastered")

Wineland 11.0-20260930 and newer restores DLSS, frame generation, ray tracing and path tracing in The Witcher 3, which the game otherwise disables when it detects Wine. It does this with a per-game Wine setting, so **no exe patching is needed, and game updates don't break it**.

- Use the **stock** `witcher3.exe`. If you previously patched it (for example with a community patch script), run Steam's *Verify integrity of game files* first.
- Tested on NVIDIA (RTX 4070 SUPER, driver 610): RT and path tracing ran stable for 15+ minutes with these launch options:
  `MANGOHUD=1 PROTON_ENABLE_NVAPI=1 %command%`
- Wineland enables Wine's Wayland driver by default. On a multi-monitor setup, the game may open on the wrong display the first time. Moving it to the right screen and setting the resolution once in the game's settings sticks across launches. If windowing misbehaves, `PROTON_ENABLE_WAYLAND=0` falls back to XWayland.

## nti

**N**ix **T**emporary **I**nstall.
Use this for a program you want to try for a while without adding it to your system config
and rebuilding:

1. Try it once, nothing installed: `nti try x-nix` (a shell with it in it).
2. Using it most days? `nti add x-nix`. It's installed in seconds, no rebuild.
3. Later, either:
   - done with it: `nti drop x-nix`, and it's gone; or
   - keeping it for good: `nti adopt x-nix` prints the line for your config (`environment.systemPackages`,
     `home.packages`, whichever file you keep packages in). Add it, rebuild, then `nti drop x-nix`.

Run `nti` on its own for a menu of all of this: the list with each package's version, how
long it's been on trial, and whether your rebuilt config already has it ("in config"), with
keys to add (searches nixpkgs), drop, try, keep for good, edit the list, sync and clean.

```
nti                  the menu
nti list             what's on the list
nti add PKG...       put PKG on the list and install it
nti drop PKG...      take PKG off the list and uninstall it
nti try PKG          a shell with PKG in it, nothing installed
nti search WORDS     search nixpkgs
nti adopt PKG...     keep PKG for good: prints the line for your config
nti edit             open the list in $VISUAL/$EDITOR, then sync
nti sync             make what's installed match the list
nti clean            delete what dropped packages left in /nix/store
nti hooks            the shell setup nti does for programs on the list
```

**The list** is `~/.config/nti/packages.nix`, one package per line, the same way you'd list
them in a NixOS config:

```nix
{ pkgs, ... }:
with pkgs; [
  x-nix  # added 2026-11-17
  kdePackages.kdenlive  # added 2026-11-10
]
```

`nti add` and `nti drop` edit it for you; you can also edit it in any editor and run
`nti sync`. Sync installs exactly what's on the list and removes anything that isn't, so
the list is always the truth. Until you sync, `nti` and `nti list` show hand edits as
**to install** or **to remove** (commenting a line out with `#` counts as removing it).

**How it installs:** the whole list is built as one entry in your Nix user profile, named
`nti-packages`. It's already on your PATH and in your app menu wherever Nix is installed,
and nti leaves everything else in your profile alone. Packages come from your `nixpkgs`
flake registry entry. On NixOS that's your system's own pinned nixpkgs, so nti's packages
are the same versions your config would install, and download from the cache. Anything
`nti drop`ped stays in `/nix/store` until the next garbage collection (`nti clean` does it
now, and so does NixOS's automatic cleanup if you have it on).

**Updating:** `nti sync` (or `s` in the menu) also updates, and says what changed
(`Updated: ripgrep 15.1.0 → 15.2.0`). On NixOS, nti's packages follow your system's
nixpkgs, so they update after you update your system and sync. Elsewhere, `nixpkgs` means
the latest nixpkgs-unstable, so every sync picks up new versions (Nix checks for one at most
once an hour).

**Shell setup:** some programs only work once your shell runs their setup line: mcfly,
atuin and television (Ctrl+R history search), zoxide, starship, direnv, fzf, mise, broot,
navi, fnm, nix-your-shell, pay-respects, carapace. On every sync, nti writes those lines for
whatever is on the list, and takes them out again when you drop the program. `mcfly-fzf`
only works on top of `mcfly`: if `mcfly` isn't on the list, nti leaves `mcfly-fzf`'s setup
out and says so on every sync, so drop the two together (`nti drop mcfly mcfly-fzf`).

- **fish:** `~/.config/fish/conf.d/nti.fish`, which fish loads by itself. Open a new terminal.
- **bash and zsh:** `~/.config/nti/hooks.bash` and `hooks.zsh`. These need one line in
  `~/.bashrc` or `~/.zshrc` (or in your config, if Home Manager writes those files). nti
  prints it the first time, and `nti hooks` shows it again:
  `[ -f ~/.config/nti/hooks.bash ] && . ~/.config/nti/hooks.bash`

If a program needs setup nti doesn't know about, put its line in your shell config yourself.

**What an install can't do:** some programs ship parts that only work once your system
config sets them up: udev rules (device access), system services, D-Bus system services or
polkit actions. When a sync installs one of those, nti says so and prints the line to put in
your NixOS config. On NixOS it also checks whether there's a `programs.<name>` or
`services.<name>` module, which often covers things nti can't find by looking at the package,
like permission wrappers or user groups. If a program comes with a background service that
runs as you (Syncthing, for example), nti prints the two `systemctl --user` commands to
start it; it doesn't start it for you.

**Unfree packages** need `{ allowUnfree = true; }` in `~/.config/nixpkgs/config.nix`;
nti says so if you try one.

**Settings** (environment variables): `NTI_FILE` for another list file, `NTI_NIXPKGS` for
another nixpkgs flake (e.g. `github:NixOS/nixpkgs/nixos-unstable`), `NTI_PROFILE` for another
Nix profile, `NO_COLOR` to turn colors off.

## nixos-update-notifier

Moving a flake to a new NixOS release means noticing the release came out, then changing
`nixos-26.05` to `nixos-26.11` (and `release-26.05` to `release-26.11` for Home Manager and
friends) by hand. This does both. A user timer checks a few minutes after you log in and once
a day after that. When nixpkgs has the new release's tag (made on release day, not at
the beta), you get a notification with **Upgrade**, **Release notes** and **Remind me in a week**.

**Upgrade** opens a terminal that:

1. rewrites the release branches in each watched `flake.nix` (input URLs only; comments are left alone),
2. runs `nix flake lock`, which re-locks just the inputs whose URL changed,
3. runs your test commands, e.g. `nh os test`.

If any step fails, `flake.nix` and `flake.lock` go back exactly as they were. Nothing is
switched or committed either way.

```nix
# Home Manager, with inputs.nix-packages
imports = [ inputs.nix-packages.homeModules.nixos-update-notifier ];
services.nixos-update-notifier = {
  enable = true;
  terminal = [ "ghostty" "-e" ];         # default: xdg-terminal-exec
  flakes = [
    { path = "~/.dotfiles"; commands = [ "nh os test" ]; }
  ];
};
```

By hand: `nixos-update-notifier status` shows the latest release and what each flake pins,
`nixos-update-notifier upgrade --dry-run` shows the diff without writing anything, and
`NIXOS_UPDATE_NOTIFIER_LATEST=26.11` pretends a release is out, for trying it before release day.

## photo2scan

### On the web (any computer, including Windows)

Open **<https://danieltallon.github.io/nix-packages/photo2scan/>**, click
**Choose files…** (photos, PDFs or Word files), drag any blue corner the page finder got wrong, set the look (gray, black and
white or color, plus **Lighter / darker** and **Contrast** sliders, like a
scanner's; double-click a slider to reset it), and click **Save PDF**. Everything runs in the browser; files are never uploaded. It is
one self-contained file, [`photo2scan/web/index.html`](./photo2scan/web/index.html),
so it also works opened straight from disk, offline for JPEG and PNG. HEIC photos
(the iPhone default) work too: the first time one is added, the page fetches a
HEIC decoder ([heic-to](https://github.com/hoppergee/heic-to), libheif, about
3 MB) from jsDelivr, pinned to a version and checked by hash. Safari decodes HEIC
itself and skips the download.

PDFs work the same way: each page becomes its own page card with corners to
drag, and is straightened and cleaned like a photo. That suits PDFs a phone made
from a photo, or an old scan that needs evening out. The first PDF fetches
[pdf.js](https://mozilla.github.io/pdf.js/) (about 500 KB), also pinned and
checked by hash. Password-protected PDFs aren't supported.

Word files (`.docx`) work too, so a typed document can be turned into a PDF
(pick **Original (no scanner effects)** to keep it looking as typed). The first
one fetches [docx-preview](https://github.com/VolodymyrBaydalka/docxjs) with
JSZip, plus [html-to-image](https://github.com/bubkoo/html-to-image) to draw the
pages (about 200 KB together), pinned and checked by hash. The layout is the
browser's, not Word's, so it is close but not exact: fonts the computer doesn't
have are swapped for similar ones, and where Word didn't save its page breaks in
the file (Google Docs exports, for example), the page splits between paragraphs
or table rows on its own. Logos and letterheads saved as EMF (a Windows drawing
format browsers can't show) are drawn by the page's own EMF reader. Old `.doc`
files aren't supported; save them as `.docx` first.

The `pages` workflow publishes it whenever that file changes on `main`. It needs
**Settings → Pages → Source: GitHub Actions** set once on the repository.

### Command line

Give it the photos in page order and the PDF to write:

```sh
photo2scan -o form.pdf IMG_0001.jpg IMG_0002.jpg
```

For each photo it finds the page (bright, low-color paper against a darker or
more colorful background), stretches its four corners back to a rectangle, and
flattens shadows so the paper comes out white. Pages are fitted to US Letter.

- `-m gray` (default) keeps pencil and gray shading; `-m bw` gives a
  black-and-white photocopy look; `-m color` keeps colors.
- `--debug` also writes `<photo>.detected.jpg` next to each photo with the page
  it found outlined in red. Use it when a page comes out cropped wrong.

It corrects camera angle, not paper that is curled or folded. A white page on a
white table may not be found; then it says so and uses the whole photo.

## plymouth-nixos-chase

A boot splash of the official NixOS logo (snowflake and "NixOS" text) on black. A light runs clockwise around
the snowflake: one lambda at full brightness with a short trail fading behind it, the rest dimmed.
`plymouth-nixos-chase-glitch` is the same chase, with a short glitch burst once per loop
(torn slices, a red/cyan split, scanlines and neon blocks). Both can take their colors from a base16 color
scheme instead, such as your desktop's (see [Colour schemes](#colour-schemes)), and the same logo comes as
[desktop wallpapers](#wallpapers).

The frames are made when the package builds, straight from the logo's SVG, so the whole theme is under 1 MB
(24 frames; 48 with the glitch). Your password prompt for an encrypted disk, and "Booting…"/"Shutting down…"
in the corner, still show.

### NixOS

Add this repo as a flake input:

```nix
inputs.nix-packages.url = "github:DanielTallon/nix-packages";
```

then, in a NixOS module that gets `inputs` (or however you pass flake inputs to your modules):

```nix
{ inputs, pkgs, ... }:
{
  boot.plymouth = {
    enable = true;
    theme = "nixos-chase";  # or "nixos-chase-glitch"
    themePackages = [ inputs.nix-packages.packages.${pkgs.stdenv.hostPlatform.system}.plymouth-nixos-chase ];
    # glitch version: ….plymouth-nixos-chase-glitch
  };
  # A quiet boot, so the splash isn't covered by kernel messages:
  boot.kernelParams = [ "quiet" "splash" ];
  boot.consoleLogLevel = 0;
}
```

Rebuild and reboot. Change the look with `.override { settings = { … }; }`. For example, the logo is
400 pixels tall by default, which suits a 1080p screen. For a 1440p screen, 530 gives it the same share of
the screen (800 for 4K):

```nix
{ inputs, pkgs, ... }:
let
  nixPackages = inputs.nix-packages.packages.${pkgs.stdenv.hostPlatform.system};
in
{
  boot.plymouth = {
    enable = true;
    theme = "nixos-chase";
    themePackages = [
      (nixPackages.plymouth-nixos-chase.override {
        settings = { height = 530; };
      })
    ];
  };
}
```

`settings` replaces the package's own, so for the glitch version, include `glitch = 2;` too
(and keep `theme = "nixos-chase-glitch";`):

```nix
      (nixPackages.plymouth-nixos-chase-glitch.override {
        settings = { glitch = 2; height = 530; };
      })
```

The frames are made on your machine with your settings, so an override builds locally instead of
coming from the binary cache (it takes a few seconds). Every setting:

| Setting | Default | What it does |
|---|---|---|
| `height` | `400` | Logo height in pixels, drawn at that size (400 is ~37% of a 1080p screen) |
| `ticks` | `4` | Speed: Plymouth refreshes (50 per second) per frame. Lower is faster |
| `steps` | `4` | Smoothness: frames for the light to move one lambda |
| `trail` | `2` | How many lambdas behind the lit one still glow |
| `dim` | `0.3` | Brightness of an unlit lambda, 0 to 1 |
| `glitch` | `0` | `0` = no glitch; `N` = loop N turns of the chase with one glitch burst |
| `scheme` | `null` | `null` = the logo's own colours on black; or a [base16](https://github.com/tinted-theming/home) colour scheme for the logo, background and text (see below) |

#### Colour schemes

`scheme` recolours the whole splash from a base16 colour scheme, the same way as the [wallpapers](#wallpapers):
the background is the scheme's `base00`, the lambdas its blue and cyan, the "NixOS" text and password prompt
`base05`, "Booting…" `base04`, and errors and other messages `base08` and `base0A`. The glitch's neon blocks
take `base08` and `base0C`. It can be the name of one of the ~300 schemes in nixpkgs' `base16-schemes`, a
scheme file, or an attrset of `base00`…`base0F`, so a splash in your desktop's Nord colours is:

```nix
      (nixPackages.plymouth-nixos-chase-glitch.override {
        settings = { glitch = 2; scheme = "nord"; };
      })
```

and with [Stylix](https://github.com/nix-community/stylix), `scheme = config.lib.stylix.colors;`. The theme
keeps its name (`nixos-chase` or `nixos-chase-glitch`), and `.videos` of an overridden package use the same
colours.

### Videos and the Steam Deck

The same animation as video files, smoother than the splash (30 fps):

```sh
nix build github:DanielTallon/nix-packages#plymouth-nixos-chase.videos
nix build github:DanielTallon/nix-packages#plymouth-nixos-chase-glitch.videos
```

`result/` then holds `*-1080p.mp4`, `*-1080p-lossless.webm` (no quality lost) and `*-steamdeck.webm`
(1280x800). For a Steam Deck startup movie, copy the `-steamdeck.webm` file in Desktop Mode to
`~/.steam/root/config/uioverrides/movies/` (create the folder if needed), then choose it in Steam's
Settings → Customization → Startup Movie.

### Wallpapers

The splash's logo as a desktop wallpaper, recoloured from a [base16](https://github.com/tinted-theming/home)
colour scheme: the background is the scheme's `base00`, the six lambdas alternate between its blue and cyan
(`base0D`, `base0C`) like the logo's own two blues, the "NixOS" text is `base05`, and a glitch's neon blocks
are `base08` and `base0C`. The scheme `nixos` is the logo's own colours on black, as in the splash. Every
wallpaper is drawn at the screen's own size from the logo's SVG, so it is sharp at any resolution and the
glitch's scanlines are never scaled.

A ready-made set, six variants (clean, chase, glitch, glitch-soft, snowflake, snowflake-glitch) for nine
schemes at 1080p, 1440p and 4K:

```sh
nix build github:DanielTallon/nix-packages#plymouth-nixos-chase.wallpapers
```

`result/share/backgrounds/nixos-chase/<scheme>/` then holds `<variant>-<width>x<height>.png`. Pick your own
schemes and sizes with `.override { settings = { schemes = [ … ]; sizes = [ … ]; }; }`. A scheme is `"nixos"`,
the name of one of the ~300 in nixpkgs' `base16-schemes`, a scheme file, or an attrset of `base00`…`base0F`, so
with [Stylix](https://github.com/nix-community/stylix) you can make one in your current colours:

```nix
(inputs.nix-packages.packages.${pkgs.stdenv.hostPlatform.system}.plymouth-nixos-chase.wallpapers.override {
  settings = {
    schemes = [ (config.lib.stylix.colors // { slug = "stylix"; }) ];
    sizes = [ "2560x1440" ];
  };
})
```

Or make single wallpapers on demand:

```sh
nix run github:DanielTallon/nix-packages#nixos-chase-wallpaper -- nord                   # nixos-chase-nord-clean-1920x1080.png
nix run github:DanielTallon/nix-packages#nixos-chase-wallpaper -- dracula --style glitch --size 2560x1440
nix run github:DanielTallon/nix-packages#nixos-chase-wallpaper -- ./my-scheme.yaml out.png --snowflake
nix run github:DanielTallon/nix-packages#nixos-chase-wallpaper -- --list                 # scheme names
```

| Option | Default | What it does |
|---|---|---|
| `--size WxH` | `1920x1080` | Wallpaper size in pixels |
| `--style` | `clean` | `clean` (every lambda lit), `chase` (one frame of the splash) or `glitch` (one frame of a glitch burst) |
| `--strength` | `1` | How strong the glitch is, 0 to 1 |
| `--snowflake` | off | The snowflake alone, without the "NixOS" text |
| `--logo-height` | `0.45` | Logo height as a share of the screen height |
| `--seed` | `7` | Which glitch you get; the same seed always gives the same picture |

When a scheme's blue and cyan are too close to tell apart (Nord's are), the darker one is shaded toward the
background until the two differ as much as the logo's own blues do.

### Credits

The color schemes and the wallpapers are by [brett](https://github.com/brett)
([#1](https://github.com/DanielTallon/nix-packages/pull/1), [#2](https://github.com/DanielTallon/nix-packages/pull/2)). Thank you!

"NixOS Logo" by [Simon Frankau](https://github.com/simon-frankau),
[Tim Cuthbertson](https://github.com/timbertson),
and [Daniel Baker](https://github.com/djacu)
(maintained by the [NixOS Marketing Team](https://nixos.org/community/teams/marketing/)),
from [nixos/branding](https://github.com/NixOS/branding),
licensed under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).
Changes: the lambdas' brightness is animated, and the glitch version distorts some frames.
The wallpapers recolour the logo from a colour scheme. Its shape is not altered, except in the glitch versions.

The frame-loop and password-prompt script is adapted from [Muddyblack/NixOS](https://github.com/Muddyblack/NixOS)
(MIT, Copyright (c) 2026 Muddyblack; see [`plymouth-nixos-chase/LICENSE-MIT`](plymouth-nixos-chase/LICENSE-MIT)).

## nixos-glitch-wallpaper

<p align="center">
  <img src=".github/assets/nixos-glitch-wallpaper.webp" width="720" alt="The nixos-glitch-wallpaper video: a neon cyan and purple NixOS snowflake on dark blue, a light chasing around its arms, then a burst of torn slices, a red and cyan split and neon blocks, over a scrolling retro grid"/>
</p>

The NixOS snowflake as a cyberpunk wallpaper: neon cyan and purple on dark blue, with a glow, a red/cyan
split, glitch tears, scanlines and a retro grid floor. It comes as a still, as a looping video, and as a small
logo on a transparent background for fastfetch. The two sets of arms differ in brightness as well as hue
(bright cyan; dark purple with a bright pink edge), so they stay easy to tell apart with red-green color
blindness.

The video moves like the [`plymouth-nixos-chase-glitch`](#plymouth-nixos-chase) boot splash, so the two
match: a light runs clockwise around the six arms (one lap every 2 s, with a fading trail), most frames are
clean, and a glitch burst and a single flicker hit once per loop. The grid floor scrolls toward you. One loop is
4 s at 30 fps, and it repeats without a visible jump.

Everything is drawn at the size you ask for, so it is sharp at any resolution, ultrawide included:

```sh
nix run github:DanielTallon/nix-packages#nixos-glitch-wallpaper -- --size 2560x1440           # nixos-glitch-2560x1440.png
nix run github:DanielTallon/nix-packages#nixos-glitch-wallpaper -- --size 3440x1440 --video   # nixos-glitch-3440x1440.mp4
nix run github:DanielTallon/nix-packages#nixos-glitch-wallpaper -- --logo                     # nixos-glitch-logo-512.png
```

| Option | Default | What it does |
|---|---|---|
| `--size WxH` | `1920x1080` | Wallpaper size in pixels (even numbers for `--video`) |
| `--video` | off | An H.264 MP4 of the animation instead of a still |
| `--loops` | `3` | How many 4 s loops the video holds |
| `--crf` | `18` | Video quality; lower is better and bigger |
| `--logo` | off | The snowflake alone on a transparent background, square |
| `--logo-size` | `512` | The logo's size in pixels |
| `--no-text` | off | No "NIXOS" title, tagline or corner text; the snowflake moves to the middle |
| `--seed` | `2077` | Which glitch you get; the same seed always gives the same picture |
| `--svg` | off | Write the SVG instead of a PNG (stills and `--logo`) |

The output file name is optional; it goes first, before the options. The video's 120 frames are drawn in
parallel: a 3440x1440 one took about 15 seconds on a 28-thread desktop, and is about 5 MB.

A ready-made set, at 1080p, 1440p, 3440x1440 and 4K, each as a still, a still without text and a video, plus
the fastfetch logo:

```sh
nix build github:DanielTallon/nix-packages#nixos-glitch-wallpaper.wallpapers
```

`result/share/backgrounds/nixos-glitch/` then holds `nixos-glitch-<width>x<height>.png`, `…-notext.png`,
`….mp4` and `nixos-glitch-logo-512.png`. Pick your own sizes, or leave the videos out, with
`.override { settings = { sizes = [ "2560x1080" ]; videos = false; }; }`.

### Video wallpapers

Most wallpaper tools take only pictures. [`wallpaperpicker`](#wallpaperpicker) plays the video on niri,
Hyprland and other compositors (on Plasma, clear its wallpaper command first; see its section), and
`mpvpaper` (in nixpkgs) does on wlroots compositors.

### fastfetch

The logo works as a fastfetch logo in terminals that show pictures (kitty, Ghostty, WezTerm, Konsole):

```jsonc
"logo": {
    "type": "kitty",
    "source": "~/.config/fastfetch/nixos-glitch-logo-512.png",
    "width": 30,
    "height": 15
}
```

For other terminals, fastfetch's own NixOS logo in the same neon colors comes close:

```jsonc
"logo": {
    "type": "builtin",
    "source": "nixos",
    "color": {
        "1": "38;2;41;240;255", "2": "38;2;255;106;240",
        "3": "38;2;41;240;255", "4": "38;2;255;106;240",
        "5": "38;2;41;240;255", "6": "38;2;255;106;240"
    }
}
```

### Credits

"NixOS Logo" by [Simon Frankau](https://github.com/simon-frankau),
[Tim Cuthbertson](https://github.com/timbertson),
and [Daniel Baker](https://github.com/djacu)
(maintained by the [NixOS Marketing Team](https://nixos.org/community/teams/marketing/)),
the snowflake's shape taken from [NixOS/nixos-artwork](https://github.com/NixOS/nixos-artwork/tree/master/logo)
(`logo/nix-snowflake-colours.svg`), licensed under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).
Changes: the snowflake is recolored, given a glow and color split, and torn by glitches; in the video,
the arms' brightness is animated. Its shape is otherwise not altered. The text is set in
[JetBrains Mono](https://www.jetbrains.com/lp/mono/) (OFL-1.1), which the package brings along.

## nixos-christmas-wallpaper

<p align="center">
  <img src=".github/assets/nixos-christmas-wallpaper.webp" width="720" alt="The nixos-christmas-wallpaper video: a red and green NixOS snowflake covered in snow, between a snowy cabin and a decorated Christmas tree under blinking lights, spins once and throws the snow to the ground"/>
</p>

A Christmas live wallpaper. Snow falls and piles up on the NixOS snowflake; when there is enough of it, the
snowflake trembles, spins once and throws the snow off, and it all starts over. Around it are a decorated tree
with gifts, blinking string lights, a cabin with a smoking chimney, and the moon. One loop is 32 s at 30 fps
and repeats without a visible jump.

The snow is simulated: it settles where the sky can reach the snowflake and slides down slopes that are too
steep, and the drop is thousands of grains that bounce off the turning arms. The two sets of arms differ in
brightness as well as hue (light green, deep red, gold edges), and so do the lights, so they stay easy to tell
apart with red-green color blindness.

Everything is drawn at the size you ask for:

```sh
nix run github:DanielTallon/nix-packages#nixos-christmas-wallpaper -- --size 2560x1440           # nixos-christmas-2560x1440.mp4
nix run github:DanielTallon/nix-packages#nixos-christmas-wallpaper -- --size 2560x1440 --still   # nixos-christmas-2560x1440.png
```

| Option | Default | What it does |
|---|---|---|
| `--size WxH` | `1920x1080` | Size in pixels, 16:10 or wider (even numbers for the video) |
| `--still [S]` | off | A PNG of the moment S seconds in, instead of the video; 22 (just before the drop) if you give no number |
| `--fps` | `30` | Frames per second |
| `--crf` | `18` | Video quality; lower is better and bigger |
| `--seed` | `2512` | Which snowfall, forest and tree you get; the same seed always gives the same picture |
| `--jobs` | up to `12` | How many frames to draw at once; lower it if you run short of memory |

The output file name is optional. The video is H.264: at 3440x1440 it took about two minutes on a 28-thread
desktop, and is about 45 MB.

A ready-made set, at 1080p, 1440p, 3440x1440 and 4K, each as a video and a still:

```sh
nix build github:DanielTallon/nix-packages#nixos-christmas-wallpaper.wallpapers
```

`result/share/backgrounds/nixos-christmas/` then holds `nixos-christmas-<width>x<height>.mp4` and `….png`. Pick
your own sizes, or leave the videos out, with
`.override { settings = { sizes = [ "2560x1080" ]; videos = false; }; }`.

To play the video as your wallpaper, see [Video wallpapers](#video-wallpapers) above.

### Credits

"NixOS Logo" by [Simon Frankau](https://github.com/simon-frankau),
[Tim Cuthbertson](https://github.com/timbertson),
and [Daniel Baker](https://github.com/djacu)
(maintained by the [NixOS Marketing Team](https://nixos.org/community/teams/marketing/)),
the snowflake's shape taken from [NixOS/nixos-artwork](https://github.com/NixOS/nixos-artwork/tree/master/logo)
(`logo/nix-snowflake-colours.svg`), licensed under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).
Changes: the snowflake is recolored, given gold edges and a glow, covered in snow, and spun. Its shape is
otherwise not altered.

## nixos-fuji-wallpaper

<p align="center">
  <img src=".github/assets/nixos-fuji-wallpaper.webp" width="720" alt="The nixos-fuji-wallpaper picture: a glowing white and blue NixOS snowflake over snowy Mount Fuji at dusk, mirrored in a lake with a red torii; on the snowy shore, between a pine and two lit stone lanterns, stands a samurai seen from behind, in a horned helmet and a dark blue cape with the snowflake stitched into it"/>
</p>

A snowy dusk at Mount Fuji. The NixOS snowflake hangs over the summit like a moon and is mirrored in the lake,
next to a torii in the water. A samurai looks on from the shore, between old pines and lit stone lanterns, with the
snowflake stitched into the cape. The look borrows from woodblock prints, but every shape is drawn by the script; no
picture is used as a source.

It is drawn at the size you ask for:

```sh
nix run github:DanielTallon/nix-packages#nixos-fuji-wallpaper -- --size 2560x1440   # nixos-fuji-2560x1440.png
```

| Option | Default | What it does |
|---|---|---|
| `--size WxH` | `1920x1080` | Size in pixels, 16:10 or wider |
| `--seed` | `3776` | Which hills, pines and snowfall you get; the same seed always gives the same picture |

The output file name is optional. A ready-made set, at 1080p, 1440p, 3440x1440 and 4K:

```sh
nix build github:DanielTallon/nix-packages#nixos-fuji-wallpaper.wallpapers
```

`result/share/backgrounds/nixos-fuji/` then holds `nixos-fuji-<width>x<height>.png`. Pick your own sizes with
`.override { settings.sizes = [ "2560x1080" ]; }`.

### Credits

"NixOS Logo" by [Simon Frankau](https://github.com/simon-frankau),
[Tim Cuthbertson](https://github.com/timbertson),
and [Daniel Baker](https://github.com/djacu)
(maintained by the [NixOS Marketing Team](https://nixos.org/community/teams/marketing/)),
the snowflake's shape taken from [NixOS/nixos-artwork](https://github.com/NixOS/nixos-artwork/tree/master/logo)
(`logo/nix-snowflake-colours.svg`), licensed under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).
Changes: the snowflake is recolored, given a glow, mirrored in rippling water, and drawn as embroidery. Its shape is
otherwise not altered.

## noctalia-vinyl

A plugin for [Noctalia](https://github.com/noctalia-dev/noctalia-shell) 5.x (plugin API 52+).
It adds a media player panel for whatever Noctalia's media widget is showing:

- the cover, round, turning like a record while the music plays
- title, artist, the output device and the player
- a seek bar (drag to jump), previous, play/pause and next
- a ten band equalizer (31 Hz to 16 kHz, ±12 dB) with Flat, Bass, Treble, Vocal, Pop,
  Rock, Jazz and Classic presets; the music ripples along the zero line behind the faders

The equalizer is a PipeWire filter-chain run as a WirePlumber smart filter: it sits in front
of whatever your default output is, so the default output and the volume keys stay as they
are. It only runs while a band is off zero, so Flat leaves the sound untouched. It keeps
working with the panel closed, and remembers its setting across restarts.

Add the package as a `path` plugin source, enable it, and bind the panel to the media
widget's left click. In Home Manager, add these lines to your Noctalia `layout.toml`:

```nix
xdg.configFile."noctalia/layout.toml".text = ''  # ...plus your other settings
  [plugins]
  enabled = [ "danieltallon/vinyl" ]

  [[plugins.source]]
  name     = "nix-packages"
  kind     = "path"
  location = "${pkgs.noctalia-vinyl}/share/noctalia/plugins"
  enabled  = true

  [widget.media.actions]
  left = "panel-toggle danieltallon/vinyl:player"
'';
```

Presets from the command line or a keybind:

```sh
noctalia msg plugin danieltallon/vinyl:eq all preset Bass
```

The look follows [darciarch's Quickshell dotfiles](https://github.com/darciarch/darciarch-quickshell-dotfiles)
media panel, and the equalizer presets and filter design come from it too. This is a separate
implementation in Noctalia's own plugin API (Luau), with no code taken from it.

## niri-noctalia

My Niri + Noctalia desktop as I have it on [my own machines](https://github.com/DanielTallon/nixed), without NixOS: PikaOS, Debian and other systemd distros, 64-bit Intel/AMD. It's a session you pick at the login screen; Plasma or whatever else you use stays as it is. You need [Nix](https://nixos.org/download/#nix-install-linux) (the multi-user install) and `sudo`. Experimental: I've tested the pieces, but not on many machines.

**1. Install it,** as your normal user:

```sh
nix run --extra-experimental-features 'nix-command flakes' github:DanielTallon/nix-packages#niri-noctalia
```

It detects an NVIDIA card and asks you to accept NVIDIA's license, and offers to add my binary cache so niri downloads instead of compiling. Files it has to replace are kept as `*.before-niri-noctalia`. If you already use Home Manager it stops; import `homeModules.niri-noctalia` into your own setup instead.

**2. Do the parts that need sudo,** in a new terminal: graphics drivers for Nix apps, the login screen entry, the lock screen's password check, and screen sharing. If apt lists anything to *remove*, say no.

```sh
niri-noctalia system
```

**3. Check that the lock screen will accept your password,** before you ever lock it:

```sh
niri-noctalia check-lock
```

**4. Log out and pick "Niri + Noctalia"** at the login screen. Super+Space picks a wallpaper, Super+Return opens a terminal, Super+W the launcher, and Super+Shift+/ lists every shortcut.

Monitors and your own keybinds go in `~/.config/niri/local.kdl` and apply as you save. The browser on Super+B and the audio visualizer along the bottom are in `~/.config/niri-noctalia/home.nix`; run `niri-noctalia switch` after changing it.

- **Update:** `niri-noctalia update`, then `niri-noctalia system` if it says the GPU drivers need it.
- **After your distro updates the NVIDIA driver:** reboot, log in to your other desktop, and run `niri-noctalia switch`, then `niri-noctalia system`. Until then Niri may not start.
- **Remove it:** `niri-noctalia system --remove`, then `nix run home-manager/release-26.11 -- uninstall`.

Not included: my login screen theme, typing sounds and Plasma settings.

For an existing Home Manager setup (it has to be on the 26.11 release, like this flake):

```nix
imports = [ inputs.nix-packages.homeModules.niri-noctalia ];
targets.genericLinux.enable = true; # plus targets.genericLinux.gpu.nvidia for an NVIDIA card
niriNoctalia.enable = true;
```

The files in [`niri-noctalia/rice/`](./niri-noctalia/rice) are copied from my dotfiles by a script there, so changes made to them here get overwritten. `niri-patched` is the desktop's niri, exposed so the binary cache has it.

## License

This repo's own code (the `.nix` files and my own projects in it) is
[MIT](LICENSE) licensed. Each packaged third-party application keeps its
own upstream license — see each package's `meta.license` and the links
above.
