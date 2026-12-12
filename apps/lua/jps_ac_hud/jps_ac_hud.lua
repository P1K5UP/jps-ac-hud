-- JPS AC HUD | Assetto Corsa + CSP Lua
-- Early telemetry prototype. Keep the UI lightweight and guard missing car state.

local state = {
  showPedals = true,
  showCarInfo = true
}

local function clamp(value, low, high)
  return math.max(low, math.min(high, value or 0))
end

local function gearLabel(gear)
  if gear == nil then return "—" end
  if gear < 0 then return "R" end
  if gear == 0 then return "N" end
  return tostring(gear)
end

local function bar(value, width)
  local amount = math.floor(clamp(value, 0, 1) * width + 0.5)
  return "[" .. string.rep("#", amount) .. string.rep("-", width - amount) .. "]"
end

local function getPlayerCar()
  if not ac or not ac.getCar then return nil end
  return ac.getCar(0)
end

local function getProfileClass(car)
  -- CSP exposes isOpenWheeler as a car-tag classification.
  -- Exact per-car IDs and calibrated offsets will be added after local testing.
  if car.isOpenWheeler then return "OPEN-WHEEL BASELINE" end
  return "CLOSED-COCKPIT BASELINE"
end

function script.update(dt)
  -- The HUD reads current telemetry in its visible window callback.
end

function script.windowMain(dt)
  local car = getPlayerCar()
  if not car then
    ui.text("JPS AC HUD")
    ui.separator()
    ui.text("Waiting for player car telemetry…")
    return
  end

  local speed = math.floor((car.speedKmh or 0) + 0.5)
  local rpm = math.floor(car.rpm or 0)
  local gear = gearLabel(car.gear)
  local rpmLimit = car.rpmLimiter or 10000
  local rpmRatio = clamp(rpm / math.max(rpmLimit, 1), 0, 1)

  ui.text("JPS  /  HALO TELEMETRY")
  ui.separator()
  ui.text(string.format("%03d km/h       GEAR  %s       %05d RPM", speed, gear, rpm))
  ui.text("RPM  " .. bar(rpmRatio, 24))

  if state.showPedals then
    ui.separator()
    ui.text(string.format("THROTTLE  %s  %3.0f%%", bar(car.gas or 0, 16), clamp(car.gas, 0, 1) * 100))
    ui.text(string.format("BRAKE     %s  %3.0f%%", bar(car.brake or 0, 16), clamp(car.brake, 0, 1) * 100))
  end

  if state.showCarInfo then
    ui.separator()
    ui.text("PROFILE CLASS  /  " .. getProfileClass(car))
    ui.text("Car-specific placement calibration: pending in-game test.")
  end
end

function script.windowSettings(dt)
  ui.text("JPS AC HUD  |  Prototype settings")
  ui.separator()
  if ui.button(state.showPedals and "Hide pedal bars" or "Show pedal bars") then
    state.showPedals = not state.showPedals
  end
  if ui.button(state.showCarInfo and "Hide profile info" or "Show profile info") then
    state.showCarInfo = not state.showCarInfo
  end
  ui.separator()
  ui.text("Live speed, gear, RPM and pedal telemetry.")
  ui.text("Open-wheel / closed-cockpit class detection is active.")
  ui.text("Exact car profiles and cockpit anchoring are next.")
end
