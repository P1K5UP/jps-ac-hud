# JP's AC HUD

A lightweight, animated telemetry HUD for Assetto Corsa, powered by CSP Lua.

The Halo HUD is built as a cockpit structure rather than a conventional speedometer: a curved RPM crown forms the top of the halo, with a green throttle meter following the left upright and a red brake meter following the right upright. Speed and gear sit inside the hoop with high-visibility typography.

Animations are event-driven: pedal application, engine surges, acceleration and gear changes produce responsive highlights. There are no autonomous idle pulses, tracers or breathing effects.

## Test cars

- **Formula RSS Supreme** — open-wheel cockpit.
- **Mazda 787B** — closed-cockpit prototype.

## Status

Version 0.8.0. Live speed, gear, RPM, throttle and brake telemetry are implemented. The current layout integrates the curved input meters into the halo uprights, with a segmented RPM crown, structural frame rails and input/shift/acceleration feedback. The app window remains transparent and zero-padding.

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
