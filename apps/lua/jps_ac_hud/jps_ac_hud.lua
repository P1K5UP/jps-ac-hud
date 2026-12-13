-- JP's AC HUD | Halo HUD — liquid-glass motion redesign
-- Window-local drawing only. The instrument is an open, curved composition,
-- designed to sit around the driver's halo rather than inside a dashboard box.

local state = {
  showPedals = true, showRPM = true, showGear = true,
  smoothSpeed = 0, smoothRPM = 0, smoothGas = 0, smoothBrake = 0,
  lastGear = nil, previousGear = nil,
  gearFlash = 0, gearMotion = 0, shiftPulse = 0,
  pulse = 0, tracer = 0, speedKick = 0, initialized = false
}

local TAU = math.pi * 2

local function clamp(v, lo, hi)
  return math.max(lo, math.min(hi, v or 0))
end

local function color(r, g, b, a)
  return rgbm(r, g, b, a == nil and 1 or a)
end

local function mix(a, b, t)
  return a + (b - a) * clamp(t, 0, 1)
end

local function smooth(current, target, dt, response)
  return mix(current, target, 1 - math.exp(-math.max(dt or 0, 0) * response))
end

local function textAt(x, y, value, tint, font)
  ui.setCursor(vec2(x, y))
  if tint then ui.pushStyleColor(ui.StyleColor.Text, tint) end
  if font then ui.pushFont(font) end
  ui.text(tostring(value))
  if font then ui.popFont() end
  if tint then ui.popStyleColor() end
end

local function line(x1, y1, x2, y2, tint, thickness)
  ui.drawLine(vec2(x1, y1), vec2(x2, y2), tint, thickness or 1)
end

local function point(cx, cy, rx, ry, angle, offset)
  local r = offset or 0
  return cx + math.cos(angle) * (rx + r), cy + math.sin(angle) * (ry + r)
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

local function strokeArc(cx, cy, rx, ry, a1, a2, segments, tint, thickness)
  for i = 0, segments - 1 do
    local f1, f2 = i / segments, (i + 1.12) / segments
    local x1, y1 = point(cx, cy, rx, ry, mix(a1, a2, f1))
    local x2, y2 = point(cx, cy, rx, ry, mix(a1, a2, f2))
    line(x1, y1, x2, y2, tint, thickness)
  end
end

local function drawGlassArc(cx, cy, rx, ry, a1, a2, tint, strength)
  -- Three restrained edge layers create a polished, refractive glass rim.
  strokeArc(cx, cy, rx, ry, a1, a2, 72, color(tint.r, tint.g, tint.b, 0.045 * strength), 12)
  strokeArc(cx, cy, rx, ry, a1, a2, 72, color(tint.r, tint.g, tint.b, 0.10 * strength), 5)
  strokeArc(cx, cy, rx, ry, a1, a2, 72, color(0.78, 0.97, 1.0, 0.36 * strength), 1.15)
  -- A second fine line sits just inside the glass edge.
  strokeArc(cx, cy, rx - 5, ry - 4, a1, a2, 64,
    color(0.36, 0.82, 0.88, 0.16 * strength), 1)
end

local function drawRpmTrack(cx, cy, rx, ry, ratio, pulse, cyan, amber, red, dim)
  local first, last, count = math.rad(145), math.rad(395), 84
  for i = 1, count do
    local f1 = (i - 1) / count
    local f2 = (i - 0.20) / count
    local a1, a2 = mix(first, last, f1), mix(first, last, f2)
    local active = ratio >= f1
    local tint = f1 > 0.86 and red or (f1 > 0.70 and amber or cyan)
    if active then
      local flicker = f1 > 0.86 and (0.72 + 0.28 * math.sin(pulse * 2.2 + i * 0.12)) or 1
      local alpha = 0.94 * flicker
      local x1, y1 = point(cx, cy, rx, ry, a1)
      local x2, y2 = point(cx, cy, rx, ry, a2)
      line(x1, y1, x2, y2, color(tint.r, tint.g, tint.b, alpha), 3.2)
      if f1 > 0.86 then
        line(x1, y1, x2, y2, color(tint.r, tint.g, tint.b, 0.15 * flicker), 8)
      end
    else
      local x1, y1 = point(cx, cy, rx, ry, a1)
      local x2, y2 = point(cx, cy, rx, ry, a2)
      line(x1, y1, x2, y2, dim, 2.1)
    end
  end

  -- Moving light bead: gives the RPM sweep a continuous, living quality.
  local bead = first + (last - first) * (0.10 + 0.90 * ((pulse * 0.105) % 1))
  local bx1, by1 = point(cx, cy, rx, ry, bead - 0.025)
  local bx2, by2 = point(cx, cy, rx, ry, bead + 0.025)
  line(bx1, by1, bx2, by2, color(0.72, 0.98, 1, 0.72), 5)
end

local function drawHalo(cx, cy, rx, ry, ratio, pulse, cyan, amber, red, dim, shift)
  local first, last = math.rad(145), math.rad(395)
  local breathe = 0.82 + 0.18 * math.sin(pulse * 0.72)
  drawGlassArc(cx, cy, rx + 7, ry + 5, first, last, cyan, breathe)
  drawRpmTrack(cx, cy, rx, ry, ratio, pulse, cyan, amber, red, dim)

  -- Halo's inner contour follows the same wrap, leaving the central readouts open.
  strokeArc(cx, cy, rx - 18, ry - 14, math.rad(151), math.rad(389), 70,
    color(0.28, 0.70, 0.77, 0.20), 1)
  -- Curved upper lens glint: a soft highlight, not a flat panel.
  strokeArc(cx, cy + 2, rx - 42, ry - 30, math.rad(218), math.rad(322), 42,
    color(0.82, 0.98, 1, 0.25 + 0.12 * breathe), 1.4)

  -- Radial index marks are cut into the rim at measured intervals.
  for i = 0, 40 do
    local a = first + i / 40 * (last - first)
    local major = i % 4 == 0
    local x1, y1 = point(cx, cy, rx + 11, ry + 8, a)
    local x2, y2 = point(cx, cy, rx + (major and 20 or 15), ry + (major and 16 or 12), a)
    line(x1, y1, x2, y2, color(0.55, 0.85, 0.89, major and 0.55 or 0.22), major and 1.35 or 0.8)
  end

  -- A shift event briefly illuminates the complete halo rim.
  if shift > 0.01 then
    strokeArc(cx, cy, rx + 12, ry + 10, first, last, 72,
      color(0.62, 0.96, 1, shift * 0.30), 2 + shift * 2)
  end
end

local function drawPedal(cx, y, width, value, label, tint, dim, pulse)
  local x1, x2 = cx - width * 0.5, cx + width * 0.5
  textAt(x1, y - 18, label, color(0.65, 0.82, 0.86, 0.88), ui.Font.Small)
  line(x1, y, x2, y, color(dim.r, dim.g, dim.b, 0.85), 3)
  -- Soft illuminated channel under the live fill.
  if value > 0.002 then
    local px = x1 + width * value
    line(x1, y, px, y, color(tint.r, tint.g, tint.b, 0.18), 8)
    line(x1, y, px, y, color(tint.r, tint.g, tint.b, 0.96), 2.6)
    line(px, y - 5, px, y + 5, color(0.86, 0.99, 1, 0.85), 1.4)
    line(px - 3, y - 3, px + 3, y + 3, color(tint.r, tint.g, tint.b, 0.75), 1)
  end
  local breathe = 0.5 + 0.5 * math.sin(pulse * 1.4)
  line(x1, y + 5, x2, y + 5, color(0.42, 0.70, 0.75, 0.07 + breathe * 0.035), 1)
end

function script.windowMain(dt)
  dt = clamp(dt or 0, 0, 0.05)
  local car = getPlayerCar()
  local w, h = ui.windowWidth(), ui.windowHeight()
  local cx, cy = w * 0.5, h * 0.64

  local cyan = color(0.18, 0.91, 0.98, 1)
  local amber = color(1.00, 0.66, 0.24, 1)
  local red = color(1.00, 0.23, 0.20, 1)
  local white = color(0.91, 0.98, 1.00, 1)
  local muted = color(0.55, 0.74, 0.78, 1)
  local dim = color(0.12, 0.27, 0.31, 0.78)

  state.pulse = state.pulse + dt * 5
  state.tracer = state.tracer + dt * 0.8

  if not car then
    textAt(cx - 65, h * 0.5, "WAITING FOR CAR", muted, ui.Font.Small)
    return
  end

  local speed = math.max(0, car.speedKmh or 0)
  local rpm = math.max(0, car.rpm or 0)
  local gear = gearLabel(car.gear)
  local rpmMax = math.max(car.rpmLimiter or 10000, 1)
  local rpmRatio = clamp(rpm / rpmMax, 0, 1)
  local gas = clamp(car.gas or 0, 0, 1)
  local brake = clamp(car.brake or 0, 0, 1)

  if not state.initialized then
    state.smoothSpeed, state.smoothRPM = speed, rpmRatio
    state.smoothGas, state.smoothBrake = gas, brake
    state.initialized = true
  end

  state.smoothSpeed = smooth(state.smoothSpeed, speed, dt, 12)
  state.smoothRPM = smooth(state.smoothRPM, rpmRatio, dt, 17)
  state.smoothGas = smooth(state.smoothGas, gas, dt, 22)
  state.smoothBrake = smooth(state.smoothBrake, brake, dt, 22)

  if state.lastGear ~= gear then
    if state.lastGear ~= nil then
      state.previousGear = state.lastGear
      state.gearFlash = 1
      state.gearMotion = 1
      state.shiftPulse = 1
    end
    state.lastGear = gear
  end
  state.gearFlash = math.max(0, state.gearFlash - dt * 1.8)
  state.gearMotion = math.max(0, state.gearMotion - dt * 2.8)
  state.shiftPulse = math.max(0, state.shiftPulse - dt * 1.35)

  local rx = math.min(w * 0.405, 306)
  local ry = h * 0.535

  if state.showRPM then
    drawHalo(cx, cy, rx, ry, state.smoothRPM, state.pulse, cyan, amber, red, dim, state.shiftPulse)
  end

  -- The central lens is suggested by nested curved highlights, not a rectangle.
  strokeArc(cx, h * 0.49, math.min(116, w * 0.16), h * 0.245,
    math.rad(205), math.rad(335), 42, color(0.42, 0.82, 0.88, 0.13), 1)
  strokeArc(cx, h * 0.49, math.min(108, w * 0.15), h * 0.225,
    math.rad(212), math.rad(328), 42, color(0.88, 0.98, 1, 0.09), 1)

  -- Large, high-contrast speed typography.
  textAt(cx - 57, h * 0.285, "KM/H", muted, ui.Font.Small)
  textAt(cx - 63, h * 0.355, string.format("%03d", math.floor(state.smoothSpeed + 0.5)), white, ui.Font.Title)

  -- Gear is deliberately the strongest element after speed.
  if state.showGear then
    local gearY = h * 0.535 + state.gearMotion * 5
    if state.gearMotion > 0.02 and state.previousGear then
      textAt(cx - 19, gearY - 13 - state.gearMotion * 7, state.previousGear,
        color(0.55, 0.83, 0.88, state.gearMotion * 0.35), ui.Font.Title)
    end
    local gearTint = state.gearFlash > 0
      and color(0.72, 0.97, 1, 0.72 + 0.28 * math.sin(state.pulse * 10))
      or white
    if state.gearFlash > 0.02 then
      strokeArc(cx, h * 0.585, 42, 32, math.rad(205), math.rad(335), 28,
        color(0.28, 0.90, 0.98, state.gearFlash * 0.30), 5)
    end
    textAt(cx - 22, gearY, gear, gearTint, ui.Font.Title)
    textAt(cx - 16, h * 0.665, "GEAR", muted, ui.Font.Small)
  end

  -- RPM remains readable without competing with the gear.
  textAt(cx - 43, h * 0.765, "RPM", muted, ui.Font.Small)
  textAt(cx + 2, h * 0.765, tostring(math.floor(rpm)), rpmRatio > 0.91 and red or cyan, ui.Font.Small)

  if state.showPedals then
    drawPedal(w * 0.205, h * 0.88, math.min(118, w * 0.17),
      state.smoothGas, "THROTTLE", cyan, dim, state.pulse)
    drawPedal(w * 0.795, h * 0.88, math.min(118, w * 0.17),
      state.smoothBrake, "BRAKE", red, dim, state.pulse)
  end

  -- Animated crown light: rises with revs and breathes at the limiter.
  if state.smoothRPM > 0.88 then
    local intensity = (state.smoothRPM - 0.88) / 0.12
    local flicker = 0.42 + 0.58 * (0.5 + 0.5 * math.sin(state.pulse * 2.4))
    line(cx - 27, 13, cx + 27, 13, color(1, 0.22, 0.18, intensity * flicker), 2.5)
    line(cx - 17, 17, cx + 17, 17, color(1, 0.35, 0.25, intensity * flicker * 0.35), 5)
  end
end

function script.windowSettings(dt)
  ui.text("JP'S AC HUD  /  HALO TELEMETRY")
  ui.separator()
  if ui.checkbox("Show RPM halo", state.showRPM) then state.showRPM = not state.showRPM end
  if ui.checkbox("Show gear readout", state.showGear) then state.showGear = not state.showGear end
  if ui.checkbox("Show throttle and brake", state.showPedals) then state.showPedals = not state.showPedals end
  ui.separator()
  ui.text("Liquid-glass halo telemetry with animated RPM, shift, speed and pedal feedback.")
end
