-- logo tameng: hijau = siap, kuning = sedang berjalan
local function show(running)
  barWidget.setImage(running and "shield-scan.svg" or "shield.svg", false, 18)
end

show(noctalia.state.get("running") == true)
noctalia.state.watch("running", show)

function onClick()
  noctalia.togglePanel("suparman45/cn45-security:panel")
end
