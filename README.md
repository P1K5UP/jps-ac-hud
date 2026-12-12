# JPS AC HUD

A Halo HUD for Assetto Corsa.

The goal is to put a clean, readable telemetry display in the cockpit: speed, gear, RPM, shift lights and pedal inputs. It runs as a CSP Lua app and should be usable across different cars, with car-specific placement profiles added as we test.

## Test cars

- **Formula RSS Supreme** — open-wheel cockpit.
- **Mazda 787B** — closed-cockpit prototype.

## Status

Early build. The current version has a movable, resizable telemetry window with live speed, gear, RPM and pedal readouts. Cockpit positioning and per-car profiles are still being worked on.

## Install

1. Enable Lua apps in Custom Shaders Patch.
2. Copy `apps/lua/jps_ac_hud/` into your Assetto Corsa `apps/lua/` folder.
3. Enable **JPS AC HUD** in Content Manager.
4. Start a session and open **Halo HUD** from the app sidebar.

## Contributing

Issues, screenshots and pull requests are welcome. For placement bugs, include the car, resolution and CSP version.

## Licence

The code is licensed under [PolyForm Noncommercial 1.0.0](LICENSE). You can use, modify and share it for non-commercial purposes; commercial use is not permitted.

This is source-available, not OSI-approved open source, because the licence restricts commercial use.

JPS AC HUD is an independent community project and is not affiliated with Assetto Corsa, CSP, Formula 1 or any racing team.
