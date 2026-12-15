-- Programs the plugin runs. The Nix package fills in store paths; a plain
-- checkout finds them on PATH.
local function pick(substituted, fallback)
  if string.sub(substituted, 1, 1) == "@" then return fallback end
  return substituted
end

return {
  pipewire = pick("@pipewire@", "pipewire"),
  pwCli = pick("@pwCli@", "pw-cli"),
  wpctl = pick("@wpctl@", "wpctl"),
  cava = pick("@cava@", "cava"),
  busctl = pick("@busctl@", "busctl"),
}
