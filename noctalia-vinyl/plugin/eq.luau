-- Ten band equalizer for everything that plays.
--
-- Runs a second PipeWire process with a filter-chain "smart filter": WirePlumber
-- puts it in front of whatever the default output is, so the default output, its
-- volume and the volume keys stay as they are. The process only runs while a band
-- is off zero, so "Flat" leaves the sound completely untouched.
--
-- The panel asks for changes through the "eq-set" state key; this service saves
-- them and publishes the current gains as "eq".

local paths = require("./lib/paths.luau")
local EQ = require("./lib/eq.luau")

local NODE = "noctalia-vinyl-eq"
local dataDir = noctalia.pluginDataDir()
local savePath = dataDir .. "/eq.json"
local confPath = dataDir .. "/equalizer.conf"

local gains = EQ.flat()
local pid = nil -- the filter process, once it has said its pid
local starting = false
local dirty = false -- gains changed since the last set-param
local stopAt = nil -- os.time() deadline for stopping after going flat

do
  local raw = noctalia.readFile(savePath)
  if raw then
    local ok, saved = pcall(noctalia.json.decode, raw)
    if ok and type(saved) == "table" and type(saved.gains) == "table" and #saved.gains == 10 then
      for i = 1, 10 do gains[i] = EQ.clamp(tonumber(saved.gains[i]) or 0) end
    end
  end
end

local function publish()
  noctalia.state.set("eq", { gains = gains, running = pid ~= nil })
end

local function preampGain()
  -- Boosted bands would clip, so everything goes down by the highest boost
  local top = 0
  for _, g in ipairs(gains) do top = math.max(top, g) end
  return -top
end

local function writeConf()
  local nodes, links = {}, {}
  table.insert(nodes, string.format(
    '{ type = builtin name = preamp label = bq_highshelf control = { "Freq" = 0.0 "Q" = 1.0 "Gain" = %.1f } }',
    preampGain()))
  for i, f in ipairs(EQ.freqs) do
    table.insert(nodes, string.format(
      '{ type = builtin name = band%d label = bq_peaking control = { "Freq" = %.1f "Q" = 1.4 "Gain" = %.1f } }',
      i - 1, f, gains[i]))
    local from = if i == 1 then "preamp" else "band" .. (i - 2)
    table.insert(links, string.format('{ output = "%s:Out" input = "band%d:In" }', from, i - 1))
  end

  local conf = [[
# Written by the Noctalia Vinyl plugin; rewritten each time the equalizer starts.
context.properties = { log.level = 0 }
context.spa-libs = {
    audio.convert.* = audioconvert/libspa-audioconvert
    support.*       = support/libspa-support
}
context.modules = [
    { name = libpipewire-module-rt args = { nice.level = -11 } flags = [ ifexists nofail ] }
    { name = libpipewire-module-protocol-native }
    { name = libpipewire-module-client-node }
    { name = libpipewire-module-adapter }
    { name = libpipewire-module-filter-chain
        args = {
            node.description = "Equalizer"
            media.name       = "Equalizer"
            filter.graph = {
                nodes = [
]] .. table.concat(nodes, "\n") .. [[

                ]
                links = [
]] .. table.concat(links, "\n") .. [[

                ]
            }
            audio.channels = 2
            audio.position = [ FL FR ]
            capture.props = {
                node.name         = "]] .. NODE .. [["
                media.class       = Audio/Sink
                filter.smart      = true
                filter.smart.name = "]] .. NODE .. [["
            }
            playback.props = {
                node.name    = "]] .. NODE .. [[-output"
                node.passive = true
            }
        }
    }
]
]]
  noctalia.writeFile(confPath, conf)
end

local function start()
  if pid or starting then return end
  starting = true
  writeConf()
  -- The shell prints its pid, then becomes pipewire, so the pid is pipewire's.
  -- `pkill` first: a filter left over from a Noctalia that crashed.
  local cmd = string.format("pkill -f -- '-c %s$'; echo PID $$; exec '%s' -c '%s' 2>/dev/null",
    confPath, paths.pipewire, confPath)
  noctalia.runStream(cmd, function(line)
    local n = string.match(line, "^PID (%d+)")
    if n then
      pid = n
      starting = false
      dirty = false -- it started with the current gains
      publish()
    end
  end)
end

local function stop()
  if pid then
    noctalia.runAsync({ "kill", pid })
    pid = nil
    publish()
  end
end

local function setParams()
  local params = {}
  for i, g in ipairs(gains) do
    table.insert(params, string.format('"band%d:Gain" %.1f', i - 1, g))
  end
  table.insert(params, string.format('"preamp:Gain" %.1f', preampGain()))
  noctalia.runAsync({ paths.pwCli, "set-param", NODE, "Props",
    "{ params = [ " .. table.concat(params, " ") .. " ] }" })
end

local function apply()
  if EQ.isFlat(gains) then
    -- Passing through zero while dragging must not stop and start the filter
    if pid then stopAt = os.time() + 3 end
    dirty = pid ~= nil
  else
    stopAt = nil
    if pid then dirty = true else start() end
  end
end

noctalia.state.watch("eq-set", function(value)
  if type(value) ~= "table" or type(value.gains) ~= "table" then return end
  for i = 1, 10 do gains[i] = EQ.clamp(tonumber(value.gains[i]) or 0) end
  noctalia.writeFile(savePath, noctalia.json.encode({ gains = gains }))
  publish()
  apply()
end)

-- noctalia msg plugin danieltallon/vinyl:eq all preset Bass
function onIpc(event, payload)
  if event == "preset" then
    local g = EQ.preset(payload or "")
    if g then
      gains = g
      noctalia.writeFile(savePath, noctalia.json.encode({ gains = gains }))
      publish()
      apply()
    end
  end
end

-- Also limits how often a dragged slider gets through
noctalia.setUpdateInterval(60)
function update()
  if dirty and pid then
    dirty = false
    setParams()
  end
  if stopAt and os.time() >= stopAt then
    stopAt = nil
    if EQ.isFlat(gains) then stop() end
  end
end

function onExit()
  stop()
end

publish()
apply()
