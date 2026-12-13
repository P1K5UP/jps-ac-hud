-- JP's AC HUD | Precision Halo
-- A restrained, high-visibility racing instrument. Motion is event/data-driven:
-- no idle pulsing, breathing, drifting tracers or decorative animation.

local state = {
  showPedals = true, showRPM = true, showGear = true,
  smoothSpeed = 0, smoothRPM = 0, smoothGas = 0, smoothBrake = 0,
  lastGear = nil, shiftFlash = 0, initialized = false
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

local function textAt(x, y, value, tint, font)
  ui.setCursor(vec2(x, y))
  if tint then ui.pushStyleColor(ui.StyleColor.Text, tint) end
  if font then ui.pushFont(font) end
  ui.text(tostring(value))
  if font then ui.popFont() end
  if tint then ui.popStyleColor() end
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

local function drawHalo(cx, cy, rx, ry, ratio, palette)
  local first, last = math.rad(145), math.rad(395)

  -- A clean dark rail gives the lit scale a precise, machined edge.
  arc(cx, cy, rx + 7, ry + 6, first, last, 96, palette.rail, 5)
  arc(cx, cy, rx + 10, ry + 8, first, last, 96, palette.edge, 1)
  arc(cx, cy, rx - 5, ry - 4, first, last, 96, palette.inner, 1)

  -- Fine calibration ticks follow the halo's actual curvature.
  for i = 0, 40 do
    local a = first + i / 40 * (last - first)
    local major = i % 4 == 0
    local x1, y1 = point(cx, cy, rx + 13, ry + 10, a)
    local x2, y2 = point(cx, cy, rx + (major and 23 or 18), ry + (major and 18 or 14), a)
    line(x1, y1, x2, y2, major and palette.tickMajor or palette.tickMinor, major and 1.4 or 0.8)
  end

  -- RPM segments: fixed, quiet inactive marks; only telemetry changes their state.
  local count = 72
  for i = 1, count do
    local f1 = (i - 1) / count
    local f2 = (i - 0.22) / count
    local a1, a2 = mix(first, last, f1), mix(first, last, f2)
    local x1, y1 = point(cx, cy, rx, ry, a1)
    local x2, y2 = point(cx, cy, rx, ry, a2)
    local tint = f1 >= 0.88 and palette.red or (f1 >= 0.72 and palette.amber or palette.cyan)
    line(x1, y1, x2, y2, ratio >= f1 and tint or palette.inactive, ratio >= f1 and 3.2 or 2.0)
  end
end

local function drawPedal(cx, y, width, value, label, tint, palette)
  local x1, x2 = cx - width * 0.5, cx + width * 0.5
  textAt(x1, y - 25, label, palette.label, ui.Font.Small)
  line(x1, y, x2, y, palette.rail, 3)
  if value > 0.002 then
    local px = x1 + width * value
    line(x1, y, px, y, tint, 3)
    line(px, y - 6, px, y + 6, palette.white, 1.5)
  end
  -- Small end caps make the input scale feel like a finished instrument.
  line(x1, y - 3, x1, y + 3, palette.tickMajor, 1)
  line(x2, y - 3, x2, y + 3, palette.tickMajor, 1)
end

function script.windowMain(dt)
  dt = clamp(dt or 0, 0, 0.05)
  local car = getPlayerCar()
  local w, h = ui.windowWidth(), ui.windowHeight()
  local cx = w * 0.5

  local palette = {
    cyan = color(0.24, 0.88, 0.96, 1),
    amber = color(1.00, 0.62, 0.18, 1),
    red = color(1.00, 0.22, 0.18, 1),
    white = color(0.96, 0.985, 1.00, 1),
    label = color(0.66, 0.77, 0.82, 1),
    rail = color(0.12, 0.20, 0.24, 0.82),
    edge = color(0.48, 0.73, 0.78, 0.50),
    inner = color(0.32, 0.55, 0.60, 0.24),
    tickMajor = color(0.62, 0.79, 0.83, 0.72),
    tickMinor = color(0.45, 0.64, 0.68, 0.30),
    inactive = color(0.20, 0.31, 0.35, 0.78)
  }

  if not car then
    centeredText(0, h * 0.46, w, 34, "WAITING FOR CAR", palette.label, ui.Font.Title)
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

  -- Short, responsive filtering only; no autonomous animation.
  state.smoothSpeed = smooth(state.smoothSpeed, speed, dt, 18)
  state.smoothRPM = smooth(state.smoothRPM, rpmRatio, dt, 22)
  state.smoothGas = smooth(state.smoothGas, gas, dt, 25)
  state.smoothBrake = smooth(state.smoothBrake, brake, dt, 25)

  if state.lastGear ~= gear then
    if state.lastGear ~= nil then state.shiftFlash = 1 end
    state.lastGear = gear
  end
  state.shiftFlash = math.max(0, state.shiftFlash - dt * 3.5)

  -- Layout is designed for the larger 960 × 440 instrument window.
  local cy = h * 0.625
  local rx = math.min(w * 0.405, 390)
  local ry = h * 0.49

  if state.showRPM then
    drawHalo(cx, cy, rx, ry, state.smoothRPM, palette)
  end

  -- Clear central hierarchy: speed first, gear second, with dedicated lanes.
  centeredText(cx - 145, h * 0.135, 290, 22, "VELOCITY  /  KM/H", palette.label, ui.Font.Small)
  centeredText(cx - 190, h * 0.185, 380, 72,
    string.format("%03d", math.floor(state.smoothSpeed + 0.5)), palette.white, ui.Font.Title)

  if state.showGear then
    -- A single crisp shift flash is tied to a real gear change only.
    if state.shiftFlash > 0.01 then
      line(cx - 46, h * 0.495, cx + 46, h * 0.495,
        color(0.34, 0.91, 0.98, state.shiftFlash * 0.65), 2)
    end
    centeredText(cx - 100, h * 0.455, 200, 104, gear,
      state.shiftFlash > 0.01 and palette.cyan or palette.white, ui.Font.Title)
    centeredText(cx - 70, h * 0.585, 140, 18, "GEAR", palette.label, ui.Font.Small)
  end

  if state.showRPM then
    centeredText(cx - 110, h * 0.675, 220, 22, "ENGINE  /  RPM", palette.label, ui.Font.Small)
    centeredText(cx - 110, h * 0.72, 220, 30, tostring(math.floor(rpm)), 
      rpmRatio >= 0.90 and palette.red or palette.cyan, ui.Font.Title)
  end

  if state.showPedals then
    drawPedal(w * 0.205, h * 0.865, math.min(150, w * 0.17),
      state.smoothGas, "THROTTLE", palette.cyan, palette)
    drawPedal(w * 0.795, h * 0.865, math.min(150, w * 0.17),
      state.smoothBrake, "BRAKE", palette.red, palette)
  end
end

function script.windowSettings(dt)
  ui.text("JP'S AC HUD  /  PRECISION HALO")
  ui.separator()
  if ui.checkbox("Show RPM halo", state.showRPM) then state.showRPM = not state.showRPM end
  if ui.checkbox("Show gear readout", state.showGear) then state.showGear = not state.showGear end
  if ui.checkbox("Show throttle and brake", state.showPedals) then state.showPedals = not state.showPedals end
  ui.separator()
  ui.text("High-contrast racing telemetry. Motion is limited to live data and gear-change feedback.")
end
