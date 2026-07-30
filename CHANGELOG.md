# Changelog

## 2.0.0

- Rebuilt the resource around explicit queue, weather, time, blackout, bucket, lifecycle, and compatibility services.
- Fixed lost `hasSnow` payloads.
- Fixed `blackOut`/`blackout` state mismatch.
- Fixed global and per-player blackout precedence.
- Fixed active-event removal skipping the next queued event.
- Added bounded queue generation and fallback weather.
- Added sequence-level wind and snow inheritance.
- Added ESX, QBCore, and Qbox character lifecycle resynchronization.
- Added owner-based local overrides.
- Added complete qb-weathersync exports.
- Added safe cd_easytime compatibility.
- Added optional routing-bucket weather/time.
- Added ACE-protected ox_lib management and diagnostics.
