-- JP's AC HUD | Halo HUD instrument
-- Floating telemetry renderer; no enclosing rectangular chassis.
-- Smooth values are frame-rate independent.

local state = {
  showPedals = true, showRPM = true, showGear = true,
  smoothSpeed = 0, smoothRPM = 0, smoothGas = 0, smoothBrake = 0,
  gearFlash = 0, lastGear = nil, pulse = 0
}

local function clamp(v, lo, hi)
  return math.max(lo, math.min(hi, v or 0))
end

local function color(r, g, b, a)
  return rgbm(r, g, b, a or 1)
end

local function mix(a, b, t)
  return a + (b - a) * clamp(t, 0, 1)
end

local function smooth(current, target, dt, response)
  return mix(current, target, 1 - math.exp(-math.max(dt or 0, 0) * response))
end

local function textAt(x, y, value, tint)
  ui.setCursorScreenPos(vec2(x, y))
  if tint then ui.pushStyleColor(ui.StyleColor.Text, tint) end
  ui.text(tostring(value))
  if tint then ui.popStyleColor() end
end

local function rect(x1, y1, x2, y2, fill, rounding)
  ui.drawRectFilled(vec2(x1, y1), vec2(x2, y2), fill, rounding or 3)
end

local function line(x1, y1, x2, y2, tint, thickness)
  ui.drawLine(vec2(x1, y1), vec2(x2, y2), tint, thickness or 1)
end

local function gearLabel(gear)
  if gear == nil then return '—' end
  if gear < 0 then return 'R' end
  if gear == 0 then return 'N' end
  return tostring(gear)
end

local function getPlayerCar()
  if not ac or not ac.getCar then return nil end
  return ac.getCar(0)
end

local function drawHalo(cx, cy, rx, ry, ratio, pulse, cyan, amber, red, dim)
  -- Open segmented arc: the RPM halo remains visually separate from all readouts.
  local count, startAngle, endAngle = 48, math.pi, math.pi * 2
  for i = 1, count do
    local a1 = startAngle + (i - 1) / count * (endAngle - startAngle)
    local a2 = startAngle + (i - 0.18) / count * (endAngle - startAngle)
    local active = ratio >= i / count - 0.01
    local tint = i > 42 and red or (i > 34 and amber or cyan)
    local alpha = active and 0.98 or 0.19
    if active and i > 42 then alpha = 0.62 + 0.38 * (0.5 + 0.5 * math.sin(pulse)) end
    line(cx + math.cos(a1) * rx, cy + math.sin(a1) * ry,
      cx + math.cos(a2) * rx, cy + math.sin(a2) * ry,
      active and color(tint.r, tint.g, tint.b, alpha) or dim, i > 42 and 4 or 3)
  end

  -- Sparse radial ticks reinforce the arc without closing it into a dial or box.
  for i = 0, 24 do
    local a = startAngle + i / 24 * (endAngle - startAngle)
    local x1, y1 = cx + math.cos(a) * (rx + 7), cy + math.sin(a) * (ry + 7)
    local x2, y2 = cx + math.cos(a) * (rx + 12), cy + math.sin(a) * (ry + 12)
    line(x1, y1, x2, y2, color(0.35, 0.58, 0.63, 0.40), 1)
  end
end

function script.windowMain(dt)
  dt = clamp(dt or 0, 0, 0.05)
  local car = getPlayerCar()
  local p = ui.windowPos()
  local w, h = ui.windowWidth(), ui.windowHeight()
  local left, top = p.x, p.y

  local cyan = color(0.16, 0.91, 0.96, 1)
  local amber = color(1, 0.66, 0.22, 1)
  local red = color(1, 0.22, 0.20, 1)
  local white = color(0.92, 0.97, 1, 1)
  local muted = color(0.48, 0.63, 0.68, 1)
  local dim = color(0.10, 0.20, 0.23, 0.92)

  state.pulse = state.pulse + dt * 5

  -- Branding floats above the instrument; there is deliberately no panel fill.
  textAt(left + 28, top + 14, "JP'S AC HUD", white)
  textAt(left + w - 112, top + 14, "HALO  /  LIVE", muted)

  if not car then
    textAt(left + 28, top + 132, "WAITING FOR PLAYER CAR", white)
    return
  end

  local speed = math.max(0, car.speedKmh or 0)
  local rpm = math.max(0, car.rpm or 0)
  local gear = gearLabel(car.gear)
  local rpmMax = math.max(car.rpmLimiter or 10000, 1)
  local rpmRatio = clamp(rpm / rpmMax, 0, 1)
  local gas = clamp(car.gas or 0, 0, 1)
  local brake = clamp(car.brake or 0, 0, 1)

  state.smoothSpeed = smooth(state.smoothSpeed, speed, dt, 11)
  state.smoothRPM = smooth(state.smoothRPM, rpmRatio, dt, 15)
  state.smoothGas = smooth(state.smoothGas, gas, dt, 19)
  state.smoothBrake = smooth(state.smoothBrake, brake, dt, 19)

  if state.lastGear ~= gear then
    if state.lastGear ~= nil then state.gearFlash = 1 end
    state.lastGear = gear
  end
  state.gearFlash = math.max(0, state.gearFlash - dt * 2.6)

  local cx, cy = left + w * 0.5, top + h * 0.79
  if state.showRPM then
    drawHalo(cx, cy, math.min(w * 0.39, 292), h * 0.66, state.smoothRPM,
      state.pulse, cyan, amber, red, dim)
  end

  -- Main readout sits in the open centre of the halo.
  textAt(cx - 42, top + 91, "SPEED", muted)
  textAt(cx - 48, top + 116, string.format("%03d", math.floor(state.smoothSpeed + 0.5)), white)
  textAt(cx - 22, top + 145, "KM/H", cyan)

  if state.showGear then
    local gearTint = state.gearFlash > 0 and cyan or white
    if state.gearFlash > 0 then
      local glow = 0.12 + 0.12 * state.gearFlash
      line(cx - 15, top + 224, cx + 15, top + 224, color(0.10, 0.72, 0.78, glow), 3)
    end
    textAt(cx - 7, top + 190, gear, gearTint)
    textAt(cx - 17, top + 215, "GEAR", muted)
  end

  -- Pedal indicators float as two independent light strokes below the dial.
  if state.showPedals then
    local baseY = top + h - 30
    local wingW = math.min(190, w * 0.27)
    local leftX, rightX = left + 30, left + w - 30 - wingW
    textAt(leftX, baseY - 17, "THROTTLE  " .. string.format("%02d%%", gas * 100), muted)
    textAt(rightX, baseY - 17, "BRAKE  " .. string.format("%02d%%", brake * 100), muted)
    line(leftX, baseY + 2, leftX + wingW, baseY + 2, dim, 3)
    line(rightX, baseY + 2, rightX + wingW, baseY + 2, dim, 3)
    if state.smoothGas > 0.002 then
      line(leftX, baseY + 2, leftX + wingW * state.smoothGas, baseY + 2, cyan, 3)
    end
    if state.smoothBrake > 0.002 then
      line(rightX, baseY + 2, rightX + wingW * state.smoothBrake, baseY + 2, red, 3)
    end
  end

  textAt(left + 28, top + h - 23, "RPM  " .. tostring(math.floor(rpm)), muted)
  textAt(left + w - 95, top + h - 23, string.format("%02d%%", rpmRatio * 100),
    rpmRatio > 0.90 and red or cyan)
end

function script.windowSettings(dt)
  ui.text("JP'S AC HUD  /  HALO HUD")
  ui.separator()
  if ui.checkbox("Show RPM halo", state.showRPM) then state.showRPM = not state.showRPM end
  if ui.checkbox("Show gear readout", state.showGear) then state.showGear = not state.showGear end
  if ui.checkbox("Show throttle and brake", state.showPedals) then state.showPedals = not state.showPedals end
  ui.separator()
  ui.text("Floating Halo instrument with smoothed telemetry and animated shift lights.")
end
