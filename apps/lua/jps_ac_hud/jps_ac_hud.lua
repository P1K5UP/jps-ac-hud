-- JPS AC HUD | Assetto Corsa + CSP Lua
-- First visual HUD pass: live telemetry, segmented shift lights and pedal bars.

local state = {
  showPedals = true,
  showRPM = true,
  showGear = true,
  accentR = 0.10,
  accentG = 0.82,
  accentB = 0.78
}

local function clamp(v, lo, hi)
  return math.max(lo, math.min(hi, v or 0))
end

local function color(r, g, b, a)
  return rgbm(r, g, b, a or 1)
end

local function textAt(x, y, value, tint)
  ui.setCursorScreenPos(vec2(x, y))
  if tint then ui.pushStyleColor(ui.StyleColor.Text, tint) end
  ui.text(tostring(value))
  if tint then ui.popStyleColor() end
end

local function panel(x1, y1, x2, y2, fill, outline)
  ui.drawRectFilled(vec2(x1, y1), vec2(x2, y2), fill, 5)
  if outline then ui.drawRect(vec2(x1, y1), vec2(x2, y2), outline, 5, ui.CornerFlags.All, 1) end
end

local function drawBar(x, y, width, height, value, tint)
  local v = clamp(value, 0, 1)
  ui.drawRectFilled(vec2(x, y), vec2(x + width, y + height), color(0.10, 0.15, 0.18, 0.95), 2)
  if v > 0 then
    ui.drawRectFilled(vec2(x, y), vec2(x + width * v, y + height), tint, 2)
  end
end

local function gearLabel(gear)
  if gear == nil then return "—" end
  if gear < 0 then return "R" end
  if gear == 0 then return "N" end
  return tostring(gear)
end

local function getPlayerCar()
  if not ac or not ac.getCar then return nil end
  return ac.getCar(0)
end

function script.windowMain(dt)
  local car = getPlayerCar()
  local origin = ui.windowPos()
  local width = ui.windowWidth()
  local height = ui.windowHeight()
  local accent = color(state.accentR, state.accentG, state.accentB, 1)
  local dim = color(0.63, 0.72, 0.76, 1)
  local white = color(0.94, 0.98, 1, 1)

  -- Translucent instrument body; the window remains movable/resizable in CSP.
  panel(origin.x, origin.y, origin.x + width, origin.y + height,
    color(0.015, 0.035, 0.045, 0.88), color(0.18, 0.30, 0.34, 0.95))
  ui.drawRectFilled(vec2(origin.x + 10, origin.y + 8), vec2(origin.x + width - 10, origin.y + 10), accent, 1)

  textAt(origin.x + 18, origin.y + 17, "HALO HUD  /  LIVE TELEMETRY", accent)
  textAt(origin.x + width - 112, origin.y + 17, "JPS  •  0.2.0", dim)

  if not car then
    textAt(origin.x + 18, origin.y + 60, "WAITING FOR PLAYER CAR", white)
    textAt(origin.x + 18, origin.y + 86, "Start or join a session to read telemetry.", dim)
    return
  end

  local speed = math.floor((car.speedKmh or 0) + 0.5)
  local rpm = math.floor(car.rpm or 0)
  local gear = gearLabel(car.gear)
  local rpmMax = math.max(car.rpmLimiter or 10000, 1)
  local rpmRatio = clamp(rpm / rpmMax, 0, 1)
  local gas = clamp(car.gas or 0, 0, 1)
  local brake = clamp(car.brake or 0, 0, 1)

  -- Main readouts
  panel(origin.x + 16, origin.y + 43, origin.x + width * 0.43, origin.y + height - 18,
    color(0.035, 0.075, 0.085, 0.94), color(0.16, 0.31, 0.34, 0.95))
  textAt(origin.x + 30, origin.y + 54, "SPEED", dim)
  textAt(origin.x + 30, origin.y + 76, string.format("%03d", speed), white)
  textAt(origin.x + 30, origin.y + 111, "KM/H", accent)

  if state.showGear then
    panel(origin.x + width * 0.46, origin.y + 43, origin.x + width * 0.68, origin.y + height - 18,
      color(0.035, 0.075, 0.085, 0.94), color(0.16, 0.31, 0.34, 0.95))
    textAt(origin.x + width * 0.49, origin.y + 54, "GEAR", dim)
    textAt(origin.x + width * 0.52, origin.y + 76, gear, white)
  end

  -- RPM segments and numeric value
  if state.showRPM then
    local x = origin.x + width * 0.71
    local right = origin.x + width - 18
    textAt(x, origin.y + 48, "ENGINE  /  RPM", dim)
    textAt(x, origin.y + 68, string.format("%05d", rpm), white)
    local segments = 18
    local gap = 3
    local totalW = right - x
    local segW = (totalW - (segments - 1) * gap) / segments
    for i = 1, segments do
      local active = i / segments <= rpmRatio
      local tint = i > 15 and color(1, 0.25, 0.22, 1) or
        (i > 11 and color(1, 0.68, 0.20, 1) or accent)
      local sx = x + (i - 1) * (segW + gap)
      ui.drawRectFilled(vec2(sx, origin.y + 101), vec2(sx + segW, origin.y + 111),
        active and tint or color(0.12, 0.19, 0.21, 1), 2)
    end
  end

  -- Pedal telemetry
  if state.showPedals then
    local barX = origin.x + 18
    local barW = width - 36
    textAt(barX, origin.y + height - 51, "THROTTLE", dim)
    textAt(barX + barW - 42, origin.y + height - 51, string.format("%02d%%", gas * 100), white)
    drawBar(barX, origin.y + height - 34, barW, 7, gas, accent)
    textAt(barX, origin.y + height - 21, "BRAKE", dim)
    textAt(barX + barW - 42, origin.y + height - 21, string.format("%02d%%", brake * 100), white)
    drawBar(barX, origin.y + height - 8, barW, 5, brake, color(1, 0.32, 0.28, 1))
  end
end

function script.windowSettings(dt)
  ui.text("HALO HUD  /  SETTINGS")
  ui.separator()
  if ui.checkbox("Show RPM shift lights", state.showRPM) then
    state.showRPM = not state.showRPM
  end
  if ui.checkbox("Show gear readout", state.showGear) then
    state.showGear = not state.showGear
  end
  if ui.checkbox("Show throttle and brake", state.showPedals) then
    state.showPedals = not state.showPedals
  end
  ui.separator()
  ui.text("Move and resize the HUD window in-game.")
  ui.text("Cockpit-specific placement profiles come next.")
end
