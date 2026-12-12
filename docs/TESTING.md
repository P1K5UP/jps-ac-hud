# Initial car test plan

Our first two calibration targets deliberately exercise different cockpit types.

## Formula RSS Supreme

- [ ] Confirm the exact car-folder ID from the local Content Manager installation.
- [ ] Check live speed, gear, RPM, throttle and brake telemetry.
- [ ] Capture a cockpit screenshot at the normal driving camera.
- [ ] Calibrate the compact halo-style layout to avoid steering wheel, mirrors and sightline obstruction.
- [ ] Record resolution, camera/FOV and CSP version.

## Mazda 787B

- [ ] Confirm the exact car-folder ID from the local Content Manager installation.
- [ ] Check the same telemetry fields and verify the open-wheel classifier is false.
- [ ] Capture a cockpit screenshot at the normal driving camera.
- [ ] Calibrate a closed-cockpit placement that clears the dashboard and windscreen view.
- [ ] Record resolution, camera/FOV and CSP version.

## Profile implementation notes

CSP's Lua API exposes live player-car state through `ac.getCar(0)`, including `speedKmh`, `gear`, `rpm`, `gas`, `brake` and the `isOpenWheeler` classification. The prototype uses that classification as a temporary layout family.

Do not guess car IDs or offsets. Confirm the exact folder IDs and calibrate positions in-game before adding named per-car profiles. The first release should retain a movable floating HUD as a fallback for every car.
