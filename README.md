# JPS AC HUD

A custom F1-inspired HUD for Assetto Corsa.

The idea is simple: bring the look and useful information of a modern Formula 1 halo display into AC. The first design takes cues from the 2020 McLaren dash, with speed, gear, RPM and pedal inputs in a compact layout.

We're building this as a free community mod for Assetto Corsa and CSP. No paid version, no locked features.

## The plan

First up are two cars to test different cockpit layouts:

- **Formula RSS Supreme** — open-wheel cockpit and halo-style placement.
- **Mazda 787B** — closed cockpit, with a very different dashboard and sightline.

The HUD will have a movable on-screen version as a fallback, plus cockpit-oriented placement where the car allows it. More cars and profiles can be added as we go.

## Status

Early prototype. The repository currently contains the CSP app skeleton and a basic live telemetry readout. The finished graphics, positioning controls and per-car calibration are still in progress.

## Install

For now, this is a development build:

1. Make sure Assetto Corsa (PC) and CSP Lua apps are enabled.
2. Copy `apps/lua/jps_ac_hud/` into your Assetto Corsa `apps/lua/` folder.
3. Enable **JPS AC HUD** in Content Manager's Lua apps.
4. Start a session and open it from the CSP app sidebar.

## Help out

Suggestions, bug reports and cockpit screenshots are welcome. If something looks off, tell us which car you're using, your resolution and CSP version.

## Licence

The code is under [PolyForm Noncommercial 1.0.0](LICENSE). You can use, change and share it for non-commercial purposes. Commercial use isn't allowed.

This is a non-commercial, source-available project; it isn't OSI-approved open source because the licence restricts commercial use.

JPS AC HUD is an independent fan project, not affiliated with Formula 1, McLaren, Assetto Corsa, Race Sim Studio or CSP.
