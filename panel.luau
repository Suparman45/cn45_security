-- CN45 Security panel (Noctalia v5, plugin_api 43)
-- Close: Esc, click outside, the X button, or `noctalia msg panel-close suparman45/cn45-security:panel`

local HELPER = "/usr/lib/cn45/cn45-helper"
local MARK = "__CN45_EXIT__"
local AUTH = "__CN45_AUTH__"
local PANEL = "suparman45/cn45-security:panel"
local MAX_LINES = 300
local SHOWN_LINES = 200

local groups = {
  { title = "Hardening", cols = 2, items = {
    { id = "secure-gaming", label = "Gaming", glyph = "device-gamepad-2", desc = "Harden, keep Steam ports", confirm = true },
    { id = "secure-ultra", label = "Ultra", glyph = "shield-lock", desc = "Strictest profile", confirm = true },
  } },
  { title = "Scan", cols = 3, items = {
    { id = "scan-quick", label = "Quick", glyph = "bolt", desc = "rkhunter + ClamAV" },
    { id = "scan-full", label = "Full", glyph = "radar", desc = "AIDE + quarantine" },
    { id = "scan-aide", label = "AIDE", glyph = "fingerprint", desc = "File integrity" },
    { id = "audit", label = "Audit", glyph = "clipboard-check", desc = "Lynis report" },
    { id = "aur", label = "AUR", glyph = "package", desc = "aurmc (no root)", user = true },
  } },
  { title = "Maintenance", cols = 3, items = {
    { id = "optimize", label = "Optimize", glyph = "sparkles", desc = "Cache, orphans, logs", confirm = true },
    { id = "fix-lock", label = "Fix DB Lock", glyph = "lock-open", desc = "Remove db.lck", confirm = true },
    { id = "install", label = "Install Tools", glyph = "download", desc = "Security packages", confirm = true },
  } },
}

local lines = {}
local status = "Ready"
local kind = "idle" -- idle | running | ok | error
local running = false
local pending = nil -- action waiting for a confirmation click
local dirty = false
local isOpen = false
local hidden = false -- closed by us while the password prompt is up
local render

local function reopen()
  if hidden then
    hidden = false
    if not isOpen then noctalia.togglePanel(PANEL) end
  end
end

local function push(line)
  table.insert(lines, (line:gsub("\27%[[%d;?]*%a", ""):gsub("\r", "")))
  if #lines > MAX_LINES then table.remove(lines, 1) end
  dirty = true
end

local function finish(code)
  running = false
  noctalia.state.set("running", false)
  if code == 0 then
    status, kind = "Finished", "ok"
    noctalia.notify("CN45 Security", "Process completed")
  elseif code == 126 then
    status, kind = "Authentication cancelled", "idle"
  else
    status, kind = "Failed (exit " .. code .. ")", "error"
    noctalia.notifyError("CN45 Security", status)
  end
  render()
  reopen()
end

local function start(label, command)
  lines = {}
  running = true
  kind = "running"
  status = "Running: " .. label
  noctalia.state.set("running", true)
  local ok = noctalia.runStream(command .. " 2>&1; echo " .. MARK .. "$?", function(line)
    local code = line:match("^" .. MARK .. "(%d+)")
    if code then
      finish(tonumber(code) or 1)
    elseif line == AUTH then
      reopen() -- password accepted
    else
      push(line)
    end
  end)
  if not ok then finish(1) end
  render()
end

local function run(id)
  if running then return end
  if not noctalia.fileExists(HELPER) then
    status, kind = "Helper not installed, run install.sh", "error"
    render()
    return
  end
  -- id always comes from the `groups` table, never from user input.
  -- Get out of the way so the polkit prompt is never covered.
  hidden = true
  panel.close()
  start(id, "pkexec " .. HELPER .. " " .. id)
end

-- runs as the normal user; stdin is closed so a prompt cannot hang the panel
local function aurScan()
  if running then return end
  if noctalia.commandExists("aurmc") then
    start("aur-scan", "aurmc --full </dev/null")
  else
    status, kind = "Command aurmc not found", "error"
    render()
  end
end

local function press(item)
  if running then return end
  if item.confirm and pending ~= item.id then
    pending = item.id
    status, kind = "Tap again to confirm: " .. item.label, "idle"
    render()
    return
  end
  pending = nil
  if item.user then aurScan() else run(item.id) end
end

-- ---------- view ----------

local function lineColor(l)
  if l:find("^%[ERROR%]") then return "error" end
  if l:find("^%[WARN%]") then return "tertiary" end
  if l:find("^%[OK%]") then return "primary" end
  if l:find("^%[INFO%]") or l:find("^%[%*%]") then return "on_surface_variant" end
  return "on_surface"
end

local function card(item)
  local armed = pending == item.id
  return ui.column({
    key = item.id,
    flexGrow = 1,
    gap = 4,
    padding = 12,
    radius = 14,
    fill = armed and "error_container" or "surface_container",
    border = armed and "error" or "outline_variant",
    borderWidth = 1,
    opacity = running and 0.45 or 1,
    onClick = function() press(item) end,
  }, {
    ui.row({ align = "center", gap = 8 }, {
      ui.glyph({ name = item.glyph, size = 18, color = armed and "error" or "primary" }),
      ui.label({
        text = armed and "Confirm?" or item.label,
        fontSize = 13,
        fontWeight = "bold",
        color = armed and "on_error_container" or "on_surface",
        flexGrow = 1,
        maxLines = 1,
      }),
    }),
    ui.label({
      text = item.desc,
      fontSize = 11,
      color = armed and "on_error_container" or "on_surface_variant",
      maxLines = 1,
    }),
  })
end

local function section(group)
  local out = {
    ui.label({ text = string.upper(group.title), fontSize = 11, fontWeight = "bold", color = "on_surface_variant" }),
  }
  local items = group.items
  local i = 1
  while i <= #items do
    local cells = {}
    for c = 0, group.cols - 1 do
      local item = items[i + c]
      table.insert(cells, item and card(item) or ui.box({ flexGrow = 1 }))
    end
    table.insert(out, ui.row({ gap = 8 }, cells))
    i = i + group.cols
  end
  return ui.column({ gap = 6 }, out)
end

local statusStyle = {
  idle = { fill = "surface_container", fg = "on_surface_variant", glyph = "shield-check" },
  running = { fill = "secondary_container", fg = "on_secondary_container", glyph = "loader-2" },
  ok = { fill = "primary_container", fg = "on_primary_container", glyph = "circle-check" },
  error = { fill = "error_container", fg = "on_error_container", glyph = "alert-triangle" },
}

local function logView()
  local rows = {}
  if #lines == 0 then
    table.insert(rows, ui.label({ text = "Output will appear here.", fontSize = 11, color = "on_surface_variant" }))
  else
    for n = math.max(1, #lines - SHOWN_LINES + 1), #lines do
      local l = lines[n]
      table.insert(rows, ui.label({ text = l, fontFamily = "monospace", fontSize = 11, color = lineColor(l) }))
    end
  end
  return ui.scroll({
    flexGrow = 1,
    stickToBottom = true,
    fill = "surface_container_low",
    radius = 12,
    padding = 10,
  }, { ui.column({ gap = 1 }, rows) })
end

render = function()
  dirty = false
  if not isOpen then return end
  local st = statusStyle[kind] or statusStyle.idle

  local rows = {
    -- header
    ui.row({ align = "center", gap = 12 }, {
      ui.row({ fill = "primary_container", radius = 12, width = 42, height = 42, align = "center", justify = "center" }, {
        ui.glyph({ name = "shield-lock", size = 22, color = "on_primary_container" }),
      }),
      ui.column({ gap = 2, align = "start", flexGrow = 1 }, {
        ui.label({ text = "CN45 Security", fontSize = 16, fontWeight = "bold" }),
        ui.label({ text = "Hardenner and Security Checker", fontSize = 11, color = "on_surface_variant" }),
      }),
      ui.button({ glyph = "close", variant = "ghost", tooltip = "Close (Esc)", onClick = function() panel.close() end }),
    }),
    -- status chip
    ui.row({ align = "center", gap = 8, padding = 10, radius = 12, fill = st.fill }, {
      ui.glyph({ name = st.glyph, size = 16, color = st.fg }),
      ui.label({ text = status, fontSize = 12, color = st.fg, maxLines = 2, flexGrow = 1 }),
    }),
  }
  for _, group in ipairs(groups) do
    table.insert(rows, section(group))
  end
  -- output
  table.insert(rows, ui.row({ align = "center" }, {
    ui.label({ text = "OUTPUT", fontSize = 11, fontWeight = "bold", color = "on_surface_variant", flexGrow = 1 }),
    ui.button({
      text = "Clear",
      variant = "ghost",
      controlSize = "sm",
      enabled = (not running) and #lines > 0,
      onClick = function() lines = {}; render() end,
    }),
  }))
  table.insert(rows, logView())

  panel.render(ui.column({ gap = 12, flexGrow = 1 }, rows))
end

function onOpen()
  isOpen = true
  hidden = false
  panel.setWantsSecondTicks(true)
  render()
end

function onClose()
  isOpen = false
  pending = nil
end

function update()
  if dirty then render() end
end
