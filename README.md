# JP's AC HUD

A lightweight, animated telemetry HUD for Assetto Corsa, powered by CSP Lua.

The Halo HUD is designed as a cockpit-spanning optical instrument rather than a conventional speedometer. Its curved RPM crown and illuminated uprights follow the halo silhouette, while open-ended glass traces and peripheral telemetry wings extend the interface across the driver's field of view. The window stays transparent so the cockpit remains visible beneath the holographic layers.

Speed and gear remain the primary focal points. Throttle and brake are shown both as halo-integrated side meters and as large peripheral percentage readouts. Secondary labels and fine structural marks are deliberately quieter.

Motion responds to the car: engine load drives a restrained halo-edge response, pedal application energizes the corresponding side, acceleration accents the speed readout, speed digits transition when their value changes, and gear changes briefly show the previous-to-next gear sequence. Effects are data-driven rather than continuous idle decoration.

## Test cars

- **Formula RSS Supreme** — open-wheel cockpit.
- **Mazda 787B** — closed-cockpit prototype.

## Status

Version 0.9.0. Live speed, gear, RPM, throttle and brake telemetry are implemented. The current redesign expands the visual field across the halo with transparent optical traces, reactive load/brake accents, peripheral pedal readouts, animated speed changes and previous-to-next gear feedback. The app window remains transparent and zero-padding.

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
