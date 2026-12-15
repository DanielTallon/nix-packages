-- Equalizer bands and presets, shared by the panel and the eq service.
local M = {}

M.freqs = { 31, 63, 125, 250, 500, 1000, 2000, 4000, 8000, 16000 }
M.labels = { "31", "63", "125", "250", "500", "1k", "2k", "4k", "8k", "16k" }
M.range = 12 -- dB up and down

M.presets = {
  { name = "Flat",    gains = { 0, 0, 0, 0, 0, 0, 0, 0, 0, 0 } },
  { name = "Bass",    gains = { 6, 5, 4, 2.5, 1, 0, 0, 0, 0, 0 } },
  { name = "Treble",  gains = { 0, 0, 0, 0, 0, 1, 2.5, 4, 5, 6 } },
  { name = "Vocal",   gains = { -3, -2, -0.5, 1.5, 3.5, 3.5, 2.5, 1, 0, -1 } },
  { name = "Pop",     gains = { -1, 0, 1.5, 3, 3.5, 2.5, 0.5, -0.5, -1, -1 } },
  { name = "Rock",    gains = { 4.5, 3.5, 2, 0.5, -1, -0.5, 1.5, 3, 4, 4 } },
  { name = "Jazz",    gains = { 3, 2, 1, 1.5, -1, -1, 0, 1.5, 2.5, 3 } },
  { name = "Classic", gains = { 4, 3, 2, 1, -0.5, -0.5, 0, 1.5, 2.5, 3 } },
}

function M.flat()
  return { 0, 0, 0, 0, 0, 0, 0, 0, 0, 0 }
end

function M.isFlat(gains)
  for _, g in ipairs(gains) do
    if g ~= 0 then return false end
  end
  return true
end

-- The preset these gains match, or "Custom"
function M.presetName(gains)
  for _, p in ipairs(M.presets) do
    local same = true
    for i, g in ipairs(p.gains) do
      if gains[i] ~= g then same = false; break end
    end
    if same then return p.name end
  end
  return "Custom"
end

function M.preset(name)
  for _, p in ipairs(M.presets) do
    if p.name == name then return table.clone(p.gains) end
  end
  return nil
end

-- Half-dB steps, within range
function M.clamp(g)
  g = math.max(-M.range, math.min(M.range, g))
  return math.floor(g * 2 + 0.5) / 2
end

return M
