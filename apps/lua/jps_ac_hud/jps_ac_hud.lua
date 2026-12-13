-- JP's AC HUD | Integrated Halo
-- A structural halo instrument: RPM across the crown, throttle on the left
-- upright, brake on the right upright. Motion is driven by actual car events.

local state = {
  showPedals = true, showRPM = true, showGear = true,
  smoothSpeed = 0, smoothRPM = 0, smoothGas = 0, smoothBrake = 0,
  lastGear = nil, shiftFlash = 0, gasKick = 0, brakeKick = 0,
  rpmKick = 0, speedKick = 0, prevGas = 0, prevBrake = 0,
  prevRPM = 0, prevSpeed = 0, initialized = false,
  previousGear = nil, gearChangeTimer = 0, previousSpeedText = nil,
  speedChangeTimer = 0, currentSpeedText = nil, loadPulse = 0, brakePulse = 0
}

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

local function line(x1, y1, x2, y2, tint, thickness)
  ui.drawLine(vec2(x1, y1), vec2(x2, y2), tint, thickness or 1)
end

local function centeredText(x, y, width, height, value, tint, font)
  ui.setCursor(vec2(x, y))
  if tint then ui.pushStyleColor(ui.StyleColor.Text, tint) end
  if font then ui.pushFont(font) end
  ui.textAligned(tostring(value), vec2(0.5, 0.5), vec2(width, height))
  if font then ui.popFont() end
  if tint then ui.popStyleColor() end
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

local function point(cx, cy, rx, ry, angle)
  return cx + math.cos(angle) * rx, cy + math.sin(angle) * ry
end

local function arc(cx, cy, rx, ry, a1, a2, segments, tint, thickness)
  for i = 0, segments - 1 do
    local f1, f2 = i / segments, (i + 1.02) / segments
    local x1, y1 = point(cx, cy, rx, ry, mix(a1, a2, f1))
    local x2, y2 = point(cx, cy, rx, ry, mix(a1, a2, f2))
    line(x1, y1, x2, y2, tint, thickness)
  end
end

local function drawCurvedMeter(cx, cy, rx, ry, a1, a2, value, tint, palette, kick)
  -- A wide dark channel, fine metallic edge and live illuminated inner stroke.
  arc(cx, cy, rx + 7, ry + 6, a1, a2, 48, palette.rail, 10)
  arc(cx, cy, rx + 13, ry + 11, a1, a2, 48, palette.edge, 1.2)
  arc(cx, cy, rx + 1, ry + 1, a1, a2, 48, palette.inner, 1)

  local segments = 28
  for i = 1, segments do
    local f1, f2 = (i - 1) / segments, (i - 0.18) / segments
    local p1, p2 = mix(a1, a2, f1), mix(a1, a2, f2)
    local x1, y1 = point(cx, cy, rx, ry, p1)
    local x2, y2 = point(cx, cy, rx, ry, p2)
    local active = value >= f1
    line(x1, y1, x2, y2, active and tint or palette.inactive, active and 4.2 or 2.2)
    if active and kick > 0.02 and f1 > math.max(0, value - 0.16) then
      line(x1, y1, x2, y2, color(tint.r, tint.g, tint.b, kick * 0.42), 8)
    end
  end

  -- A crisp endpoint marker makes the current pedal position instantly readable.
  if value > 0.015 then
    local a = mix(a1, a2, value)
    local x1, y1 = point(cx, cy, rx - 7, ry - 6, a)
    local x2, y2 = point(cx, cy, rx + 9, ry + 8, a)
    line(x1, y1, x2, y2, palette.white, 1.8)
  end
end

local function drawRpmCrown(cx, cy, rx, ry, ratio, palette, rpmKick)
  local first, last = math.rad(205), math.rad(335)
  -- Crown is the top cross-member of the halo, not a detached gauge.
  arc(cx, cy, rx + 7, ry + 6, first, last, 80, palette.rail, 9)
  arc(cx, cy, rx + 13, ry + 11, first, last, 80, palette.edge, 1.2)
  arc(cx, cy, rx - 1, ry - 1, first, last, 80, palette.inner, 1)

  if rpmKick > 0.02 then
    arc(cx, cy, rx + 11, ry + 9, first, last, 72,
      color(0.26, 0.88, 1, rpmKick * 0.42), 7)
  end

  local count = 64
  for i = 1, count do
    local f1, f2 = (i - 1) / count, (i - 0.20) / count
    local a1, a2 = mix(first, last, f1), mix(first, last, f2)
    local x1, y1 = point(cx, cy, rx, ry, a1)
    local x2, y2 = point(cx, cy, rx, ry, a2)
    local tint = f1 >= 0.88 and palette.red or (f1 >= 0.72 and palette.amber or palette.cyan)
    line(x1, y1, x2, y2, ratio >= f1 and tint or palette.inactive, ratio >= f1 and 3.4 or 2.0)
  end

  -- Graduated index cuts are aligned to the crown curvature.
  for i = 0, 32 do
    local a = mix(first, last, i / 32)
    local major = i % 4 == 0
    local x1, y1 = point(cx, cy, rx + 14, ry + 12, a)
    local x2, y2 = point(cx, cy, rx + (major and 23 or 18), ry + (major and 20 or 15), a)
    line(x1, y1, x2, y2, major and palette.tickMajor or palette.tickMinor, major and 1.25 or 0.8)
  end
end

local function drawHaloFrame(cx, cy, rx, ry, gas, brake, rpm, palette, gasKick, brakeKick, rpmKick, shiftFlash)
  -- Continuous outer silhouette: crown plus both curved uprights form one halo.
  local leftStart, leftEnd = math.rad(135), math.rad(205)
  local rightStart, rightEnd = math.rad(335), math.rad(405)

  -- Outer structural contour joins the crown and side rails as a single cage.
  arc(cx, cy, rx + 19, ry + 17, leftStart, leftEnd, 28, palette.frame, 3.2)
  arc(cx, cy, rx + 19, ry + 17, rightStart, rightEnd, 28, palette.frame, 3.2)
  arc(cx, cy, rx + 19, ry + 17, math.rad(205), math.rad(335), 80, palette.frame, 3.2)

  drawRpmCrown(cx, cy, rx, ry, rpm, palette, rpmKick)
  drawCurvedMeter(cx, cy, rx, ry, leftStart, leftEnd, gas, palette.green, palette, gasKick)
  drawCurvedMeter(cx, cy, rx, ry, rightStart, rightEnd, brake, palette.red, palette, brakeKick)

  -- Small structural feet visually anchor the halo to its cockpit mounting points.
  local lx, ly = point(cx, cy, rx + 19, ry + 17, leftStart)
  local rxp, ryp = point(cx, cy, rx + 19, ry + 17, rightEnd)
  line(lx - 3, ly + 1, lx + 16, ly + 9, palette.frame, 2)
  line(rxp - 16, ryp + 9, rxp + 3, ryp + 1, palette.frame, 2)

  -- Shift feedback is a short halo-wide event, never an idle pulse.
  if shiftFlash > 0.01 then
    arc(cx, cy, rx + 16, ry + 14, math.rad(205), math.rad(335), 64,
      color(0.58, 0.95, 1, shiftFlash * 0.72), 2.4)
  end
end


local function drawGlassWing(x, y, width, heading, value, suffix, tint, palette, intensity, alignRight)
  local sign = alignRight and -1 or 1
  local edgeX = alignRight and (x + width) or x
  local innerX = edgeX + sign * 12
  local outerX = alignRight and x or (x + width)
  local alpha = 0.34 + intensity * 0.28
  -- Layered, open-ended glass contours: no opaque card obscures the cockpit.
  line(outerX, y, edgeX, y, color(0.55, 0.78, 0.84, 0.34), 1)
  line(outerX, y + 3, outerX + sign * 15, y + 15, color(0.55, 0.78, 0.84, 0.22), 1)
  line(outerX + sign * 15, y + 15, edgeX, y + 15, color(0.55, 0.78, 0.84, 0.18), 1)
  line(innerX, y + 23, innerX + sign * 18, y + 23, tint, 2.2)
  local tx = alignRight and (x - 8) or (x + 8)
  local tw = width - 18
  centeredText(tx, y + 25, tw, 18, heading, palette.label, ui.Font.Small)
  centeredText(tx, y + 43, tw, 43, tostring(value) .. suffix, color(tint.r, tint.g, tint.b, alpha + 0.42), ui.Font.Title)
  -- A live micro-bar is a glanceable secondary cue, not another dial.
  line(outerX + sign * 4, y + 91, edgeX - sign * 4, y + 91, palette.inactive, 2)
  line(outerX + sign * 4, y + 91, mix(outerX + sign * 4, edgeX - sign * 4, clamp(intensity, 0, 1)), y + 91, tint, 2.8)
end

local function drawHaloGlass(cx, cy, rx, ry, palette, load, brake, shift)
  -- Broad optical traces extend the interface into the full cockpit field.
  local left = cx - rx - 8
  local right = cx + rx + 8
  local y = cy + ry * 0.12
  line(left - 24, y, left + 36, y, color(0.55, 0.82, 0.89, 0.34), 1)
  line(right - 36, y, right + 24, y, color(0.55, 0.82, 0.89, 0.34), 1)
  line(cx - 260, cy + ry * 0.50, cx - 178, cy + ry * 0.50, color(0.52, 0.78, 0.85, 0.22), 1)
  line(cx + 178, cy + ry * 0.50, cx + 260, cy + ry * 0.50, color(0.52, 0.78, 0.85, 0.22), 1)
  -- The edge light responds to engine load and deceleration, not elapsed time.
  if load > 0.02 then
    arc(cx, cy, rx + 23, ry + 21, math.rad(205), math.rad(335), 72,
      color(0.30, 0.88, 1, load * 0.34), 2 + load * 1.4)
  end
  if brake > 0.02 then
    arc(cx, cy, rx + 23, ry + 21, math.rad(135), math.rad(205), 30,
      color(1, 0.25, 0.20, brake * 0.42), 2 + brake * 1.5)
    arc(cx, cy, rx + 23, ry + 21, math.rad(335), math.rad(405), 30,
      color(1, 0.25, 0.20, brake * 0.42), 2 + brake * 1.5)
  end
  if shift > 0.02 then
    line(cx - 170, cy + ry * 0.50, cx + 170, cy + ry * 0.50,
      color(0.38, 0.91, 1, shift * 0.62), 2)
  end
end

function script.windowMain(dt)
  dt = clamp(dt or 0, 0, 0.05)
  local car = getPlayerCar()
  local w, h = ui.windowWidth(), ui.windowHeight()
  local cx = w * 0.5

  local palette = {
    cyan = color(0.22, 0.86, 0.96, 1),
    green = color(0.24, 0.94, 0.48, 1),
    red = color(1.00, 0.25, 0.22, 1),
    amber = color(1.00, 0.64, 0.20, 1),
    white = color(0.97, 0.99, 1.00, 1),
    label = color(0.72, 0.83, 0.87, 1),
    rail = color(0.08, 0.14, 0.18, 0.96),
    frame = color(0.42, 0.61, 0.67, 0.72),
    edge = color(0.58, 0.79, 0.84, 0.60),
    inner = color(0.27, 0.47, 0.53, 0.48),
    tickMajor = color(0.70, 0.84, 0.88, 0.78),
    tickMinor = color(0.47, 0.64, 0.69, 0.38),
    inactive = color(0.17, 0.26, 0.30, 0.92)
  }

  if not car then
    ui.setCursor(vec2(0, h * 0.46))
    ui.pushStyleColor(ui.StyleColor.Text, palette.label)
    ui.pushFont(ui.Font.Title)
    ui.textAligned("WAITING FOR CAR", vec2(0.5, 0.5), vec2(w, 34))
    ui.popFont()
    ui.popStyleColor()
    return
  end

  local speed = math.max(0, car.speedKmh or 0)
  local rpmValue = math.max(0, car.rpm or 0)
  local gear = gearLabel(car.gear)
  local rpmMax = math.max(car.rpmLimiter or 10000, 1)
  local rpmRatio = clamp(rpmValue / rpmMax, 0, 1)
  local gas = clamp(car.gas or 0, 0, 1)
  local brake = clamp(car.brake or 0, 0, 1)

  if not state.initialized then
    state.smoothSpeed, state.smoothRPM = speed, rpmRatio
    state.smoothGas, state.smoothBrake = gas, brake
    state.prevGas, state.prevBrake = gas, brake
    state.prevRPM, state.prevSpeed = rpmRatio, speed
    state.initialized = true
  end

  state.smoothSpeed = smooth(state.smoothSpeed, speed, dt, 18)
  state.smoothRPM = smooth(state.smoothRPM, rpmRatio, dt, 22)
  state.smoothGas = smooth(state.smoothGas, gas, dt, 24)
  state.smoothBrake = smooth(state.smoothBrake, brake, dt, 24)

  -- Event energy rises only when the driver makes an input or the engine surges.
  local gasRise = math.max(0, gas - state.prevGas)
  local brakeRise = math.max(0, brake - state.prevBrake)
  local rpmRise = math.max(0, rpmRatio - state.prevRPM)
  local speedRise = math.max(0, speed - state.prevSpeed)
  state.gasKick = math.max(state.gasKick - dt * 2.8, clamp(gasRise * 2.8, 0, 1))
  state.brakeKick = math.max(state.brakeKick - dt * 3.2, clamp(brakeRise * 3.2, 0, 1))
  state.rpmKick = math.max(state.rpmKick - dt * 2.0, clamp(rpmRise * 3.4, 0, 1))
  state.speedKick = math.max(state.speedKick - dt * 2.4, clamp(speedRise * 0.035, 0, 1))
  state.prevGas, state.prevBrake = gas, brake
  state.prevRPM, state.prevSpeed = rpmRatio, speed

  if state.lastGear ~= gear then
    if state.lastGear ~= nil then
      state.previousGear = state.lastGear
      state.gearChangeTimer = 1
      state.shiftFlash = 1
    end
    state.lastGear = gear
  end
  state.gearChangeTimer = math.max(0, state.gearChangeTimer - dt * 2.0)
  state.shiftFlash = math.max(0, state.shiftFlash - dt * 2.6)
  state.loadPulse = smooth(state.loadPulse, clamp(gas * 0.58 + rpmRatio * 0.42, 0, 1), dt, 5)
  state.brakePulse = smooth(state.brakePulse, brake, dt, 10)

  -- A broad, low oval makes the structure read as a cockpit halo, not a car dial.
  local cy = h * 0.595
  local rx = math.min(w * 0.445, 430)
  local ry = h * 0.535

  if state.showRPM then
    drawHaloFrame(cx, cy, rx, ry, state.showPedals and state.smoothGas or 0,
      state.showPedals and state.smoothBrake or 0, state.smoothRPM, palette,
      state.gasKick, state.brakeKick, state.rpmKick, state.shiftFlash)
    drawHaloGlass(cx, cy, rx, ry, palette, state.loadPulse, state.brakePulse, state.shiftFlash)
  end

  -- Main readouts sit inside the hoop, on a shared vertical centreline.
  centeredText(cx - 145, h * 0.15, 290, 22, "VELOCITY  /  KM/H", palette.label, ui.Font.Small)
  local speedText = string.format("%03d", math.floor(state.smoothSpeed + 0.5))
  if state.currentSpeedText ~= speedText then
    if state.currentSpeedText ~= nil then
      state.previousSpeedText = state.currentSpeedText
      state.speedChangeTimer = 1
    end
    state.currentSpeedText = speedText
  end
  state.speedChangeTimer = math.max(0, state.speedChangeTimer - dt * 3.8)
  if state.speedChangeTimer > 0.02 then
    centeredText(cx - 210, h * 0.19 - state.speedChangeTimer * 8, 420, 82,
      speedText, color(0.97, 0.99, 1, 1 - state.speedChangeTimer * 0.42), ui.Font.Huge)
    centeredText(cx - 210, h * 0.19 - 12 - state.speedChangeTimer * 9, 420, 82,
      state.previousSpeedText or speedText, color(0.56, 0.78, 0.84, state.speedChangeTimer * 0.22), ui.Font.Huge)
  else
    centeredText(cx - 210, h * 0.19, 420, 82, speedText, palette.white, ui.Font.Huge)
  end
  if state.speedKick > 0.02 then
    line(cx - 58, h * 0.375, cx + 58, h * 0.375,
      color(0.28, 0.90, 0.98, state.speedKick * 0.78), 2.5)
  end

  if state.showGear then
    if state.gearChangeTimer > 0.02 and state.previousGear then
      local t = 1 - state.gearChangeTimer
      centeredText(cx - 115, h * 0.435 - (1 - t) * 13, 230, 82,
        gear, color(0.38, 0.92, 1, 0.35 + t * 0.65), ui.Font.Huge)
      centeredText(cx - 115, h * 0.435 - 28 - (1 - t) * 13, 230, 30,
        state.previousGear .. "  ›  " .. gear, color(0.70, 0.88, 0.93, state.gearChangeTimer * 0.82), ui.Font.Small)
    else
      centeredText(cx - 115, h * 0.435, 230, 82, gear, palette.white, ui.Font.Huge)
    end
    centeredText(cx - 70, h * 0.615, 140, 18, "GEAR", palette.label, ui.Font.Small)
  end

  if state.showRPM then
    centeredText(cx - 110, h * 0.70, 220, 22, "ENGINE  /  RPM", palette.label, ui.Font.Small)
    centeredText(cx - 110, h * 0.745, 220, 34, tostring(math.floor(rpmValue)),
      rpmRatio >= 0.90 and palette.red or palette.cyan, ui.Font.Title)
  end

  -- Peripheral glass readouts use the halo's outer wings to widen the HUD field.
  if state.showPedals then
    drawGlassWing(58, h * 0.445, 174, "THROTTLE", math.floor(state.smoothGas * 100 + 0.5), "%", palette.green, palette, state.smoothGas, false)
    drawGlassWing(w - 232, h * 0.445, 174, "BRAKE", math.floor(state.smoothBrake * 100 + 0.5), "%", palette.red, palette, state.smoothBrake, true)
  end

  -- Labels live near the feet of each curved input rail, not in detached boxes.
  if state.showPedals then
    centeredText(cx - rx * 0.707 - 60, h * 0.87, 120, 22, "THROTTLE", palette.green, ui.Font.Small)
    centeredText(cx + rx * 0.707 - 60, h * 0.87, 120, 22, "BRAKE", palette.red, ui.Font.Small)
  end

  -- Reactive redline warning: only appears near the limiter and follows engine load.
  if state.smoothRPM > 0.93 then
    local warning = clamp((state.smoothRPM - 0.93) / 0.07, 0, 1)
    centeredText(cx - 90, h * 0.80, 180, 18, "SHIFT", color(1, 0.28, 0.22, warning), ui.Font.Small)
  end
end

function script.windowSettings(dt)
  ui.text("JP'S AC HUD  /  INTEGRATED HALO")
  ui.separator()
  if ui.checkbox("Show RPM halo", state.showRPM) then state.showRPM = not state.showRPM end
  if ui.checkbox("Show throttle and brake", state.showPedals) then state.showPedals = not state.showPedals end
  if ui.checkbox("Show gear readout", state.showGear) then state.showGear = not state.showGear end
  ui.separator()
  ui.text("Full-width optical halo with load-reactive glass traces, pedal wings, rolling speed transitions and previous-to-next gear shift feedback.")
end
