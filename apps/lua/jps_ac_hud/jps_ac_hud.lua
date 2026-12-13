-- JP's AC HUD | McLaren-inspired Halo telemetry
-- A curved, open instrument arc wraps around the central speed and gear readouts.
-- No rectangular panel or enclosing chassis is drawn.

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

local function textAt(x, y, value, tint, size)
  ui.setCursor(vec2(x, y))
  if tint then ui.pushStyleColor(ui.StyleColor.Text, tint) end
  if size then ui.pushFont(ui.Font.Small) end
  ui.text(tostring(value))
  if size then ui.popFont() end
  if tint then ui.popStyleColor() end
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

local function point(cx, cy, rx, ry, angle, radiusOffset)
  local r = radiusOffset or 0
  return cx + math.cos(angle) * (rx + r), cy + math.sin(angle) * (ry + r)
end

local function drawArc(cx, cy, rx, ry, startAngle, endAngle, count, ratio, pulse, dim, cyan, amber, red, thickness)
  for i = 1, count do
    local f1 = (i - 1) / count
    local f2 = (i - 0.16) / count
    local a1 = startAngle + f1 * (endAngle - startAngle)
    local a2 = startAngle + f2 * (endAngle - startAngle)
    local active = ratio >= f1 + 0.012
    local tint = f1 > 0.84 and red or (f1 > 0.68 and amber or cyan)
    local alpha = active and 0.98 or 0.16
    if active and f1 > 0.84 then
      alpha = 0.62 + 0.38 * (0.5 + 0.5 * math.sin(pulse))
    end
    local x1, y1 = point(cx, cy, rx, ry, a1)
    local x2, y2 = point(cx, cy, rx, ry, a2)
    line(x1, y1, x2, y2, active and color(tint.r, tint.g, tint.b, alpha) or dim,
      active and thickness or math.max(1.5, thickness - 0.5))
  end
end

local function drawHalo(cx, cy, rx, ry, ratio, pulse, cyan, amber, red, dim)
  -- 250-degree open arc: it crowns the readout and sweeps down both sides.
  local first, last = math.rad(145), math.rad(395)
  drawArc(cx, cy, rx, ry, first, last, 64, ratio, pulse, dim, cyan, amber, red, 4)

  -- Fine outer guide and short radial index marks keep the silhouette precise.
  for i = 0, 32 do
    local a = first + i / 32 * (last - first)
    local x1, y1 = point(cx, cy, rx, ry, a, 7)
    local x2, y2 = point(cx, cy, rx, ry, a, i % 4 == 0 and 15 or 10)
    line(x1, y1, x2, y2, color(0.30, 0.66, 0.70, i % 4 == 0 and 0.58 or 0.25), 1)
  end

  -- A restrained inner echo makes the telemetry feel nested in the halo.
  drawArc(cx, cy, rx - 13, ry - 10, math.rad(218), math.rad(322), 22,
    ratio, pulse, color(0.10, 0.23, 0.25, 0.32), cyan, amber, red, 1.5)
end

local function drawPedal(cx, y, width, value, label, tint, dim)
  local x1, x2 = cx - width * 0.5, cx + width * 0.5
  textAt(x1, y - 19, label, color(0.52, 0.69, 0.72, 0.95))
  line(x1, y, x2, y, dim, 2)
  if value > 0.002 then
    line(x1, y, x1 + width * value, y, tint, 3)
    local px = x1 + width * value
    line(px, y - 4, px, y + 4, tint, 1.5)
  end
end

function script.windowMain(dt)
  dt = clamp(dt or 0, 0, 0.05)
  local car = getPlayerCar()
  -- All geometry is in this window's local ImGui coordinate space.
  -- Never add ui.windowPos(): draw primitives and cursor positions are local here.
  local w, h = ui.windowWidth(), ui.windowHeight()
  local left, top = 0, 0

  local cyan = color(0.12, 0.88, 0.94, 1)
  local amber = color(1.00, 0.62, 0.19, 1)
  local red = color(1.00, 0.20, 0.17, 1)
  local white = color(0.91, 0.97, 1.00, 1)
  local muted = color(0.47, 0.65, 0.69, 1)
  local dim = color(0.09, 0.20, 0.23, 0.90)

  state.pulse = state.pulse + dt * 5

  if not car then
    textAt(left + w * 0.5 - 72, top + h * 0.5, "WAITING FOR CAR", muted)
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

  -- The whole composition is organized around one curved halo, not a panel.
  local cx, cy = left + w * 0.5, top + h * 0.64
  local rx, ry = math.min(w * 0.405, 306), h * 0.535

  if state.showRPM then
    drawHalo(cx, cy, rx, ry, state.smoothRPM, state.pulse, cyan, amber, red, dim)
  end

  -- Central instrument: speed is dominant; gear is directly beneath it.
  textAt(cx - 25, top + h * 0.315, "KM/H", muted)
  textAt(cx - 47, top + h * 0.385, string.format("%03d", math.floor(state.smoothSpeed + 0.5)), white)
  if state.showGear then
    local gearTint = state.gearFlash > 0 and cyan or white
    textAt(cx - 9, top + h * 0.565, gear, gearTint)
    textAt(cx - 16, top + h * 0.665, "GEAR", muted)
  end

  -- RPM figures sit in the open lower centre of the arc.
  textAt(cx - 43, top + h * 0.765, "RPM", muted)
  textAt(cx - 8, top + h * 0.765, tostring(math.floor(rpm)), rpmRatio > 0.90 and red or cyan)

  -- Pedal telemetry occupies the two lower wings of the open halo.
  if state.showPedals then
    drawPedal(left + w * 0.205, top + h * 0.88, math.min(118, w * 0.17),
      state.smoothGas, "THROTTLE", cyan, dim)
    drawPedal(left + w * 0.795, top + h * 0.88, math.min(118, w * 0.17),
      state.smoothBrake, "BRAKE", red, dim)
  end

  -- Tiny shift cue at the crown; no rectangular header or background.
  if state.smoothRPM > 0.92 then
    local glow = 0.35 + 0.65 * (0.5 + 0.5 * math.sin(state.pulse * 1.8))
    line(cx - 22, top + 13, cx + 22, top + 13, color(1, 0.20, 0.16, glow), 2)
  end
end

function script.windowSettings(dt)
  ui.text("JP'S AC HUD  /  HALO TELEMETRY")
  ui.separator()
  if ui.checkbox("Show RPM halo", state.showRPM) then state.showRPM = not state.showRPM end
  if ui.checkbox("Show gear readout", state.showGear) then state.showGear = not state.showGear end
  if ui.checkbox("Show throttle and brake", state.showPedals) then state.showPedals = not state.showPedals end
  ui.separator()
  ui.text("Curved, open halo instrument with live RPM, speed, gear and pedal telemetry.")
end
