-- The record that is playing, and the equalizer for everything that plays.

local paths = require("./lib/paths.luau")
local EQ = require("./lib/eq.luau")

local DISC = 156 -- cover size
local SPIN_MS = 24000 -- one turn of the record
local FADER_H = 150 -- height of the equalizer faders
local BARS = 40 -- spectrum resolution

local dataDir = noctalia.pluginDataDir()

local isOpen = false
local angle = 0
local gains = EQ.flat()
local seq = 0
local seekDrag = nil -- 0..1 while the seek slider is held
-- After a seek, the spot it went to, until the player reports being there.
-- Without it the bar jumps back to the old position for a moment.
local seekHold = nil -- { level = 0..1, ms = time left to wait }
local shownLevel = nil -- the position last handed to the seek slider
local device = ""
local art = { url = nil, path = nil }
local spectrum = table.create(BARS, 0) -- smoothed, 0..1
local target = table.create(BARS, 0)
local cavaPid = nil

---------------------------------------------------------------- helpers

local function hash(s)
  local h = 5381
  for i = 1, #s do h = (h * 33 + string.byte(s, i)) % 4294967296 end
  return string.format("%08x", h)
end

local function urlDecode(s)
  return (string.gsub(s, "%%(%x%x)", function(hex) return string.char(tonumber(hex, 16)) end))
end

local function clock(ms)
  local s = math.max(0, math.floor(ms / 1000))
  return string.format("%d:%02d", s // 60, s % 60)
end

local function ipc(...)
  noctalia.runAsync({ "noctalia", "msg", ... })
end

---------------------------------------------------------------- state from elsewhere

local function readEq(value)
  if type(value) == "table" and type(value.gains) == "table" then
    for i = 1, 10 do gains[i] = tonumber(value.gains[i]) or 0 end
  end
end
readEq(noctalia.state.get("eq"))
noctalia.state.watch("eq", function(value)
  readEq(value)
  if isOpen then render() end
end)

local function setGains(new)
  gains = new
  seq += 1
  noctalia.state.set("eq-set", { gains = gains, seq = seq })
end

local function refreshDevice()
  noctalia.runAsync({ paths.wpctl, "inspect", "@DEFAULT_AUDIO_SINK@" }, function(result)
    local name = string.match(result.stdout or "", 'node%.description = "([^"]*)"')
      or string.match(result.stdout or "", 'node%.nick = "([^"]*)"')
    device = name or ""
    if isOpen then render() end
  end)
end

-- Local path for the cover, downloading it first when it is on the web
local function coverFor(player)
  local url = player and player.artUrl or ""
  if url == art.url then return art.path end
  art.url = url
  art.path = nil
  if url == "" then return nil end
  local file = string.match(url, "^file://(.*)$")
  if file then
    art.path = urlDecode(file)
  elseif string.match(url, "^https?://") then
    local dest = dataDir .. "/cover-" .. hash(url)
    if noctalia.fileExists(dest) then
      art.path = dest
    else
      noctalia.download(url, dest, function(ok)
        if ok and art.url == url then
          art.path = dest
          if isOpen then render() end
        end
      end)
    end
  end
  return art.path
end

---------------------------------------------------------------- spectrum (cava)

local function startCava()
  if cavaPid then return end
  local conf = dataDir .. "/cava.conf"
  noctalia.writeFile(conf, string.format([[
[general]
bars = %d
framerate = 60
autosens = 1
[input]
method = pipewire
source = auto
[output]
method = raw
raw_target = /dev/stdout
data_format = ascii
ascii_max_range = 1000
bar_delimiter = 59
frame_delimiter = 10
[smoothing]
noise_reduction = 60
]], BARS))
  cavaPid = "starting"
  noctalia.runStream(string.format("echo PID $$; exec '%s' -p '%s' 2>/dev/null", paths.cava, conf), function(line)
    local n = string.match(line, "^PID (%d+)")
    if n then
      if cavaPid == "stop" then
        noctalia.runAsync({ "kill", n })
        cavaPid = nil
      else
        cavaPid = n
      end
      return
    end
    local i = 1
    for v in string.gmatch(line, "%d+") do
      if i > BARS then break end
      target[i] = tonumber(v) / 1000
      i += 1
    end
  end)
end

local function stopCava()
  if cavaPid == "starting" then
    cavaPid = "stop"
  elseif cavaPid and cavaPid ~= "stop" then
    noctalia.runAsync({ "kill", cavaPid })
    cavaPid = nil
  end
  for i = 1, BARS do target[i] = 0 end
end

---------------------------------------------------------------- actions

local function seekTo(player, fraction)
  if not player or player.lengthMs <= 0 then return end
  local us = math.floor(fraction * player.lengthMs * 1000)
  local base = { paths.busctl, "--user", "call", player.busName, "/org/mpris/MediaPlayer2",
    "org.mpris.MediaPlayer2.Player" }
  if string.sub(player.trackId or "", 1, 1) == "/" then
    table.move({ "SetPosition", "ox", player.trackId, tostring(us) }, 1, 4, #base + 1, base)
  else
    local offset = us - math.floor(player.positionMs * 1000)
    table.move({ "Seek", "x", tostring(offset) }, 1, 3, #base + 1, base)
  end
  noctalia.runAsync(base)
end

---------------------------------------------------------------- view

local function disc(player, playing)
  local cover = coverFor(player)
  local inner
  if cover then
    inner = ui.image({ key = "cover", path = cover, width = DISC, height = DISC, radius = DISC / 2,
      fit = "cover", rotation = angle, border = if playing then "primary" else "outline_variant", borderWidth = 2 })
  else
    inner = ui.column({ key = "cover", width = DISC, height = DISC, radius = DISC / 2,
      fill = "surface_container_highest", align = "center", justify = "center",
      border = if playing then "primary" else "outline_variant", borderWidth = 2, rotation = angle }, {
      ui.glyph({ name = "disc", size = 56, color = "on_surface_variant/0.5" }),
    })
  end
  -- Three faint rings while it plays
  local ring = inner
  for n = 1, 3 do
    ring = ui.column({ padding = 3, radius = DISC / 2 + 3 * n, align = "center", justify = "center",
      border = if playing then string.format("primary/%.2f", 0.26 - 0.07 * n) else "#00000000",
      borderWidth = 2 }, { ring })
  end
  return ring
end

local function header(player, playing)
  local title = player and player.title ~= "" and player.title or "Nothing is playing"
  local artist = player and table.concat(player.artists or {}, ", ") or ""
  local length = player and player.lengthMs or 0
  local timed = length > 0
  local level = 0
  if timed then level = seekDrag or (seekHold and seekHold.level) or math.min(1, player.positionMs / length) end
  -- On the slider's own step, so its echo of this value matches exactly
  level = math.floor(level * 1000 + 0.5) / 1000
  if not seekDrag then shownLevel = level end

  local chips = {}
  if device ~= "" then
    table.insert(chips, ui.row({ gap = 6, paddingH = 10, paddingV = 4, radius = 8, align = "center",
      fill = "surface_container_highest" }, {
      ui.glyph({ name = "device-speaker", size = 14, color = "on_surface" }),
      ui.label({ text = device, fontSize = 12, maxWidth = 200, maxLines = 1 }),
    }))
  end
  if player and player.identity ~= "" then
    table.insert(chips, ui.label({ text = "via " .. player.identity, fontSize = 12,
      color = "on_surface_variant", maxLines = 1 }))
  end

  return ui.column({ flexGrow = 1, gap = 2 }, {
    ui.label({ text = title, fontSize = 22, fontWeight = "bold", maxLines = 1 }),
    ui.label({ text = artist, fontSize = 14, color = "on_surface_variant", maxLines = 1, visible = artist ~= "" }),
    ui.row({ gap = 10, align = "center", paddingV = 6 }, chips),
    ui.slider({ key = "seek", min = 0, max = 1, step = 0.001, value = level, controlSize = "sm",
      enabled = timed,
      onChange = function(v)
        -- The slider also reports the positions this panel gives it as playback
        -- moves on. Those are not the user seeking: ignore them.
        local value = tonumber(v)
        if not value then return end
        if not seekDrag and shownLevel and math.abs(value - shownLevel) < 0.0015 then return end
        seekDrag = value
      end,
      onDragEnd = function()
        if seekDrag then
          seekTo(noctalia.mediaPlayer(), seekDrag)
          seekHold = { level = seekDrag, ms = 2500 }
        end
        seekDrag = nil
      end }),
    ui.row({ align = "center" }, {
      ui.label({ text = if timed then clock(level * length) else "", fontSize = 12, color = "on_surface_variant", width = 48 }),
      ui.spacer({ flexGrow = 1 }),
      ui.button({ glyph = "media-prev", variant = "ghost", glyphSize = 20, enabled = player ~= nil,
        onClick = function() ipc("media", "previous") end }),
      ui.button({ glyph = if playing then "media-pause" else "media-play", variant = "ghost", glyphSize = 30,
        enabled = player ~= nil, onClick = function() ipc("media", "toggle") end }),
      ui.button({ glyph = "media-next", variant = "ghost", glyphSize = 20, enabled = player ~= nil,
        onClick = function() ipc("media", "next") end }),
      ui.spacer({ flexGrow = 1 }),
      ui.label({ text = if timed then clock(length) else "", fontSize = 12, color = "on_surface_variant",
        width = 48, textAlign = "end" }),
    }),
  })
end

local function equalizer()
  local preset = EQ.presetName(gains)
  local active = not EQ.isFlat(gains)

  -- The music ripples along the zero line, behind the faders
  local up, down = {}, {}
  for i = 1, BARS do
    up[i] = 0.5 + spectrum[i] * 0.45
    down[i] = 0.5 - spectrum[i] * 0.45
  end
  local ripple = ui.row({ key = "ripple", height = FADER_H }, {
    ui.graph({ values = up, values2 = down, color = "primary/0.35", color2 = "primary/0.35",
      lineWidth = 1.5, fillOpacity = 0.22, flexGrow = 1, height = FADER_H }),
  })

  local faders = {}
  for i = 1, 10 do
    table.insert(faders, ui.column({ key = "fader" .. i, flexGrow = 1, height = FADER_H, align = "center",
      justify = "center", clip = false }, {
      -- A horizontal slider turned upright: laid out FADER_H wide, painted standing
      ui.row({ width = FADER_H - 10, height = 32, clip = false }, {
      ui.slider({ min = -EQ.range, max = EQ.range, step = 0.5, value = gains[i], controlSize = "sm",
        width = FADER_H - 10, flexGrow = 1, rotation = -90,
        onChange = function(v)
          local new = table.clone(gains)
          new[i] = EQ.clamp(tonumber(v) or 0)
          if new[i] ~= gains[i] then setGains(new) end
        end }),
      }),
    }))
  end

  local labels = {}
  for i = 1, 10 do
    table.insert(labels, ui.label({ text = EQ.labels[i], fontSize = 11, color = "on_surface_variant",
      flexGrow = 1, textAlign = "center" }))
  end

  local rows = {}
  for r = 0, 1 do
    local row = {}
    for c = 1, 4 do
      local p = EQ.presets[r * 4 + c]
      table.insert(row, ui.button({ key = "preset-" .. p.name, text = p.name, flexGrow = 1,
        variant = if p.name == preset then "primary" else "secondary", controlSize = "sm",
        onClick = function() setGains(table.clone(p.gains)) end }))
    end
    table.insert(rows, ui.row({ gap = 8 }, row))
  end

  return ui.column({ gap = 8 }, {
    ui.row({ align = "center" }, {
      ui.label({ text = "Equalizer", fontSize = 16, fontWeight = "bold", flexGrow = 1 }),
      ui.label({ text = preset, fontSize = 13, color = if active then "primary" else "on_surface_variant" }),
    }),
    -- Stack: the ripple, then the faders pulled up over it
    ui.column({ height = FADER_H, clip = false }, {
      ripple,
      ui.row({ translateY = -FADER_H, height = FADER_H }, faders),
    }),
    ui.row({}, labels),
    ui.column({ gap = 8, paddingV = 4 }, rows),
  })
end

function render()
  local player = noctalia.mediaPlayer()
  local playing = player ~= nil and player.status == "Playing"
  panel.render(ui.column({ padding = 20, gap = 16 }, {
    ui.row({ gap = 22, align = "center" }, {
      disc(player, playing),
      header(player, playing),
    }),
    ui.separator({ color = "outline_variant/0.5" }),
    equalizer(),
  }))
end

---------------------------------------------------------------- lifecycle

function onOpen()
  isOpen = true
  seekDrag = nil
  seekHold = nil
  refreshDevice()
  startCava()
  panel.setNeedsFrameTick(true)
  render()
end

function onClose()
  isOpen = false
  panel.setNeedsFrameTick(false)
  stopCava()
end

function onFrameTick(deltaMs)
  local player = noctalia.mediaPlayer()
  if seekHold then
    seekHold.ms -= deltaMs
    local there = player and player.lengthMs > 0
      and math.abs(player.positionMs / player.lengthMs - seekHold.level) < 0.03
    if there or seekHold.ms <= 0 then seekHold = nil end
  end
  if player and player.status == "Playing" then
    angle = (angle + deltaMs * 360 / SPIN_MS) % 360
  end
  -- Ease toward cava's latest frame
  local k = math.min(1, deltaMs / 80)
  for i = 1, BARS do spectrum[i] += (target[i] - spectrum[i]) * k end
  render()
end

function onExit()
  stopCava()
end
