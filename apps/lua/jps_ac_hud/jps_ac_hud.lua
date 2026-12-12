-- JP's Speedometer | Assetto Corsa + CSP Lua
-- Lightweight animated telemetry display. All animation is time-based and frame-rate independent.

local state = {
  showPedals = true,
  showRPM = true,
  showGear = true,
  smoothSpeed = 0,
  smoothRPM = 0,
  smoothGas = 0,
  smoothBrake = 0,
  gearFlash = 0,
  lastGear = nil,
  pulse = 0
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
  local t = 1 - math.exp(-math.max(dt or 0, 0) * response)
  return mix(current, target, t)
end

local function textAt(x, y, value, tint)
  ui.setCursorScreenPos(vec2(x, y))
  if tint then ui.pushStyleColor(ui.StyleColor.Text, tint) end
  ui.text(tostring(value))
  if tint then ui.popStyleColor() end
end

local function rect(x1, y1, x2, y2, fill, rounding, outline)
  ui.drawRectFilled(vec2(x1, y1), vec2(x2, y2), fill, rounding or 4)
  if outline then
    ui.drawRect(vec2(x1, y1), vec2(x2, y2), outline, rounding or 4, ui.CornerFlags.All, 1)
  end
end

local function bar(x, y, w, h, value, tint, bg)
  local v = clamp(value, 0, 1)
  rect(x, y, x + w, y + h, bg or color(0.10, 0.14, 0.17, 1), 3)
  if v > 0.002 then
    rect(x, y, x + math.max(2, w * v), y + h, tint, 3)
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
  dt = clamp(dt or 0, 0, 0.05)
  local car = getPlayerCar()
  local p = ui.windowPos()
  local w, h = ui.windowWidth(), ui.windowHeight()
  local left, top = p.x, p.y

  local cyan = color(0.12, 0.88, 0.92, 1)
  local cyanSoft = color(0.12, 0.72, 0.78, 1)
  local white = color(0.92, 0.97, 1, 1)
  local muted = color(0.48, 0.59, 0.64, 1)
  local red = color(1, 0.25, 0.22, 1)
  local amber = color(1, 0.66, 0.20, 1)

  state.pulse = state.pulse + dt * 5

  -- Dark glass chassis, fine edge and restrained top highlight.
  rect(left, top, left + w, top + h, color(0.018, 0.028, 0.038, 0.97), 8,
    color(0.20, 0.31, 0.36, 0.95))
  rect(left + 12, top + 8, left + w - 12, top + 10, color(0.12, 0.65, 0.70, 0.75), 1)

  textAt(left + 17, top + 16, "JP'S SPEEDOMETER", white)
  textAt(left + w - 112, top + 16, "LIVE  /  TELEMETRY", muted)

  if not car then
    textAt(left + 18, top + 72, "WAITING FOR PLAYER CAR", white)
    textAt(left + 18, top + 98, "Telemetry will appear when a session starts.", muted)
    return
  end

  local speed = math.max(0, car.speedKmh or 0)
  local rpm = math.max(0, car.rpm or 0)
  local gear = gearLabel(car.gear)
  local rpmMax = math.max(car.rpmLimiter or 10000, 1)
  local rpmRatio = clamp(rpm / rpmMax, 0, 1)
  local gas = clamp(car.gas or 0, 0, 1)
  local brake = clamp(car.brake or 0, 0, 1)

  state.smoothSpeed = smooth(state.smoothSpeed, speed, dt, 12)
  state.smoothRPM = smooth(state.smoothRPM, rpmRatio, dt, 16)
  state.smoothGas = smooth(state.smoothGas, gas, dt, 20)
  state.smoothBrake = smooth(state.smoothBrake, brake, dt, 20)

  if state.lastGear ~= gear then
    if state.lastGear ~= nil then state.gearFlash = 1 end
    state.lastGear = gear
  end
  state.gearFlash = math.max(0, state.gearFlash - dt * 2.8)

  -- RPM light bar: smooth fill, progressive amber/red shift warning.
  if state.showRPM then
    local rx, ry = left + 18, top + 43
    local rw = w - 36
    textAt(rx, ry, "ENGINE SPEED", muted)
    textAt(left + w - 88, ry, string.format("%02d%%", rpmRatio * 100), rpmRatio > 0.92 and red or cyan)
    local segments, gap = 24, 3
    local sw = (rw - (segments - 1) * gap) / segments
    for i = 1, segments do
      local threshold = i / segments
      local active = state.smoothRPM >= threshold - 0.012
      local tint = i > 21 and red or (i > 17 and amber or cyan)
      local alpha = active and 1 or 0.20
      if active and i > 21 then
        alpha = 0.68 + 0.32 * (0.5 + 0.5 * math.sin(state.pulse))
      end
      rect(rx + (i - 1) * (sw + gap), ry + 18,
        rx + (i - 1) * (sw + gap) + sw, ry + 27,
        active and color(tint.r, tint.g, tint.b, alpha) or color(0.10, 0.16, 0.19, 1), 2)
    end
  end

  -- Three instrument zones.
  local zoneTop = top + 83
  local zoneBottom = top + h - (state.showPedals and 51 or 15)
  local zoneH = math.max(48, zoneBottom - zoneTop)
  local speedW = w * 0.43
  local gearW = w * 0.19
  local gap = 8
  local speedX = left + 14
  local gearX = speedX + speedW + gap
  local infoX = gearX + gearW + gap

  rect(speedX, zoneTop, speedX + speedW, zoneBottom,
    color(0.045, 0.075, 0.087, 0.98), 6, color(0.12, 0.25, 0.29, 0.85))
  textAt(speedX + 13, zoneTop + 8, "SPEED", muted)
  textAt(speedX + 13, zoneTop + 27, string.format("%03d", math.floor(state.smoothSpeed + 0.5)), white)
  textAt(speedX + 14, zoneBottom - 17, "KM/H", cyan)

  if state.showGear then
    rect(gearX, zoneTop, gearX + gearW, zoneBottom,
      color(0.045, 0.075, 0.087, 0.98), 6, color(0.12, 0.25, 0.29, 0.85))
    if state.gearFlash > 0 then
      rect(gearX + 2, zoneTop + 2, gearX + gearW - 2, zoneBottom - 2,
        color(0.12, 0.78, 0.82, state.gearFlash * 0.13), 5)
    end
    textAt(gearX + 10, zoneTop + 8, "GEAR", muted)
    textAt(gearX + 13, zoneTop + 27, gear, state.gearFlash > 0 and cyan or white)
  end

  -- Pedal bars use smoothed inputs to avoid visual chatter.
  if state.showPedals then
    local py = top + h - 40
    local bx = left + 18
    local bw = w - 36
    local half = (bw - 18) / 2
    textAt(bx, py - 15, "THROTTLE", muted)
    textAt(bx + half - 30, py - 15, string.format("%02d%%", gas * 100), white)
    textAt(bx + half + 18, py - 15, "BRAKE", muted)
    textAt(bx + bw - 30, py - 15, string.format("%02d%%", brake * 100), white)
    bar(bx, py + 2, half, 7, state.smoothGas, cyan, color(0.10, 0.15, 0.18, 1))
    bar(bx + half + 18, py + 2, half, 7, state.smoothBrake, red, color(0.10, 0.15, 0.18, 1))
  end
end

function script.windowSettings(dt)
  ui.text("JP'S SPEEDOMETER  /  SETTINGS")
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
  ui.text("Move and resize the instrument in-game.")
  ui.text("Telemetry animations are smoothed and frame-rate independent.")
end
