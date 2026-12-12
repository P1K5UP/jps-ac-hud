# JPS AC HUD

**A little Formula One DNA for Assetto Corsa.**

JPS AC HUD is a free, car-adaptive cockpit telemetry HUD for Assetto Corsa (PC) and Custom Shaders Patch. Inspired by the clean, wraparound halo display of the 2020 McLaren.

## What we're building

- A crisp halo-style dashboard: speed, gear, RPM and pedal inputs.
- Floating and cockpit-oriented layouts, with per-car positioning profiles.
- Car-aware sizing and placement, so one layout does not have to fit every cockpit.
- A lightweight CSP Lua app, with no paid features or unlocks.

## First test cars

| Car | What it helps us test |
| --- | --- |
| Formula RSS Supreme | Open-wheel cockpit, halo-style placement and compact F1 layout |
| Mazda 787B | Closed-cockpit Group C prototype, alternate sightlines and dashboard clearance |

These are our first calibration targets, not a promise that every car is already supported. Exact car-folder IDs and cockpit placement will be confirmed during in-game testing.

## Install (development)

1. Make sure Assetto Corsa for PC and CSP Lua apps are enabled.
2. Copy `apps/lua/jps_ac_hud/` into your Assetto Corsa `apps/lua/` folder.
3. In Content Manager, enable **JPS AC HUD** under Lua apps.
4. Launch a session and open the HUD from the CSP app sidebar.

## Compatibility

- Assetto Corsa (original, PC)
- Custom Shaders Patch with Lua apps enabled

## Contributing

Bug reports, car-specific screenshots, layout suggestions and pull requests are welcome. When reporting a placement issue, include the car, car-folder ID, CSP version, resolution and a cockpit screenshot.

## License & project promise

The software in this repository is licensed under **PolyForm Noncommercial 1.0.0**. You may use, modify and share it for non-commercial purposes; commercial use is not permitted by this licence. See [LICENSE](LICENSE).

This is source-available and community-driven, but **not OSI-approved open-source**, because the non-commercial restriction is incompatible with the Open Source Definition. No paid editions, feature gates or commercial distribution are part of this project.

JPS AC HUD is an independent community project and is not affiliated with, endorsed by, or sponsored by Formula 1, McLaren, Assetto Corsa, Race Sim Studio or CSP. Names are used only to identify compatible software or describe visual inspiration.
