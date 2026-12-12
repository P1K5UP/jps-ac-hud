-- JPS AC HUD | Assetto Corsa + CSP Lua
-- Early telemetry prototype. Keep the UI lightweight and guard missing car state.

local state = {
  compact = false,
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

function script.update(dt)
  -- Sampling is intentionally minimal. Rendering reads the latest live car state.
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
  local rpmBars = bar(rpmRatio, 24)

  ui.text("JPS  /  HALO TELEMETRY")
  ui.separator()
  ui.text(string.format("%03d km/h       GEAR  %s       %05d RPM", speed, gear, rpm))
  ui.text("RPM  " .. rpmBars)

  if state.showPedals then
    ui.separator()
    ui.text(string.format("THROTTLE  %s  %3.0f%%", bar(car.gas or 0, 16), clamp(car.gas, 0, 1) * 100))
    ui.text(string.format("BRAKE     %s  %3.0f%%", bar(car.brake or 0, 16), clamp(car.brake, 0, 1) * 100))
  end

  if state.showCarInfo then
    ui.separator()
    local carID = car.id or (ac.getCarID and ac.getCarID(0)) or "Unknown car"
    ui.text("CAR PROFILE  /  " .. tostring(carID))
    ui.text("Cockpit placement: use CSP window positioning; per-car calibration is next.")
  end
end

function script.windowSettings(dt)
  ui.text("JPS AC HUD  |  Prototype settings")
  ui.separator()
  ui.text("Display")
  if ui.button(state.showPedals and "Hide pedal bars" or "Show pedal bars") then
    state.showPedals = not state.showPedals
  end
  if ui.button(state.showCarInfo and "Hide car information" or "Show car information") then
    state.showCarInfo = not state.showCarInfo
  end
  ui.separator()
  ui.text("The current build reads live AC telemetry.")
  ui.text("Car-specific placement profiles are planned next.")
  ui.text("Move/resize the HUD window with CSP to test placement.")
end
