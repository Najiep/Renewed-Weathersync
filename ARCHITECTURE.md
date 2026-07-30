# Architecture

## Runtime model

Renewed WeatherSync 2.0 is server-authoritative.

The server owns:

- weather queue and active event
- synchronized time and scale
- global and player blackouts
- dynamic/static mode
- bucket-specific states

Clients only apply replicated state or explicit local overrides.

## Server services

### Queue

`server/queue.lua` normalizes events, builds forecasts, enforces seasonal/rain restrictions, prevents empty generation, and advances current/upcoming events without stale index references.

### Weather

`server/weather.lua` publishes normalized `dexWeather` payloads and advances the queue only when the active event expires.

### Time

`server/time.lua` keeps a base minute plus monotonic tick, lets the GTA client clock advance naturally, and publishes periodic drift corrections.

### Blackout

`server/blackout.lua` separates global and per-player state. The client resolves the effective state with logical OR, preventing a local false value from cancelling a global blackout.

### Buckets

`server/buckets.lua` publishes optional bucket weather/time definitions and mirrors each player's current routing bucket through `dexRoutingBucket`.

## Client controllers

- `client/weather.lua` applies transitions, wind, rain, and bucket selection.
- `client/time.lua` applies synchronized time and scale.
- `client/snow.lua` owns snow particles, trails, footsteps, audio, IPL, and cleanup.
- `client/blackout.lua` resolves global and player state.
- `client/lifecycle.lua` owns multicharacter resync and owner-based overrides.
- `client/admin.lua` is presentation only; every mutation is validated on the server.

## Replicated states

| State | Scope | Purpose |
| --- | --- | --- |
| `dexWeather` | Global | Normalized active weather |
| `dexTime` | Global | Time, scale, freeze, correction |
| `dexBlackout` | Global | Server blackout |
| `dexBucketWeather` | Global | Optional bucket states |
| `dexPlayerBlackout` | Player | Per-player blackout |
| `dexRoutingBucket` | Player | Client bucket selection |
| `dexWeatherSync` | Player | Diagnostic lifecycle state |

## Compatibility boundary

Legacy qb-weathersync and cd_easytime behavior is isolated under `compatibility/`. Legacy GlobalState mirroring can be disabled without changing the core services.

## Performance

The client has no frame loop. State changes apply through state bag handlers. The only client watchdog runs at a slow configurable interval and performs a hash comparison before reapplying weather.

The server uses one one-second expiry check for the global active event and one configurable time-correction timer. No server weather loop runs per player.
