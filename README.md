# JP's AC HUD

A lightweight, animated telemetry HUD for Assetto Corsa, powered by CSP Lua.

The Halo HUD instrument brings speed, gear, RPM shift lights and pedal inputs together in a floating cockpit display. The project focuses on clean motorsport styling, smooth frame-rate-independent animation and adaptable positioning across different cars.

## Test cars

- **Formula RSS Supreme** — open-wheel cockpit.
- **Mazda 787B** — closed-cockpit prototype.

## Status

Version 0.5.1. Live speed, gear, RPM, throttle and brake telemetry are working. The current build uses a transparent, zero-padding app window so the floating instrument is not trapped inside a default ImGui panel. The current focus is Halo HUD visual design, animation tuning and cockpit placement.

## Install

1. Enable Lua apps in Custom Shaders Patch.
2. Copy `apps/lua/jps_ac_hud/` into your Assetto Corsa `apps/lua/` folder.
3. Enable **JP's AC HUD** in Content Manager.
4. Start a session and open **JP's AC HUD** from the in-game app sidebar.

## Contributing

Issues, screenshots and pull requests are welcome. For visual or placement bugs, include the car, resolution and CSP version.

## Licence

The code is licensed under [PolyForm Noncommercial 1.0.0](LICENSE). You can use, modify and share it for non-commercial purposes; commercial use is not permitted.

This is source-available, not OSI-approved open source, because the licence restricts commercial use.

JP's AC HUD is an independent community project and is not affiliated with Assetto Corsa, CSP, Formula 1 or any racing team.
