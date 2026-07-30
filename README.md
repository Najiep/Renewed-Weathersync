# Renewed WeatherSync 2.0

A full server-authoritative rebuild of Renewed-Weathersync for FiveM.

The resource keeps the original drop-in intent while replacing the old queue, weather payload, time, blackout, multicharacter, and compatibility paths with explicit services.

## Highlights

- Event-driven client synchronization through GlobalState and player state bags
- Explicit weather queue with safe current-event removal
- Protected queue generation with a guaranteed fallback
- Correct snow payload propagation and cleanup
- Correct global plus per-player blackout resolution
- ESX Legacy, QBCore, Qbox, and standalone lifecycle support
- Owner-based local sync overrides for multicharacter, interiors, cutscenes, and FPS modes
- Complete qb-weathersync compatibility exports
- cd_easytime GetWeather and PauseSync compatibility
- Optional routing-bucket weather and time states
- ox_lib admin menus, callbacks, commands, and notifications
- No permanent client Wait(0) synchronization loop

## Requirements

- Recent FiveM artifact
- `ox_lib`
- OneSync is recommended
- ESX Legacy, QBCore, and Qbox are optional

Start order:

```cfg
ensure ox_lib
ensure Renewed-Weathersync
```

## Permissions

The rebuild uses ACE permissions rather than trusting framework groups.

```cfg
add_ace group.admin dexweather.admin allow
add_ace group.admin dexweather.weather allow
add_ace group.admin dexweather.time allow
add_ace group.admin dexweather.blackout allow
add_ace group.admin dexweather.forecast allow
add_ace group.admin dexweather.override allow
```

## Commands

| Command | Description |
| --- | --- |
| `/weather [type] [duration]` | Open management or set persistent weather |
| `/forecast` | View and edit the forecast |
| `/time <hour> [minute]` | Set synchronized time |
| `/freezetime [0/1]` | Toggle or set time freeze |
| `/timescale <milliseconds>` | Set milliseconds per game minute |
| `/blackout [0/1] [player]` | Toggle global or player blackout |
| `/weatherdynamic <0/1>` | Disable or enable the dynamic queue |
| `/weatherdebug` | Show server and client diagnostics |

## Configuration

- `config/shared.lua` — framework detection, permissions, sync delays
- `config/weather.lua` — static weather, sequences, rain rules, seasons
- `config/time.lua` — real time, scaling, night scaling, corrections
- `config/buckets.lua` — optional bucket-specific weather and time
- `config/compatibility.lua` — legacy compatibility switches

All weather inputs are normalized and validated server-side.

## Server exports

```lua
exports['Renewed-Weathersync']:GetWeather()
exports['Renewed-Weathersync']:SetWeather('RAIN', {
    duration = 20,
    persistent = true,
    transition = 10,
    source = 'my_resource'
})
exports['Renewed-Weathersync']:ResetWeather()
exports['Renewed-Weathersync']:SkipWeather()
exports['Renewed-Weathersync']:GetForecast()
exports['Renewed-Weathersync']:SetDynamicWeather(true)

exports['Renewed-Weathersync']:GetTime()
exports['Renewed-Weathersync']:SetTime(18, 30, 'my_resource')
exports['Renewed-Weathersync']:SetTimeScale(4000, 'my_resource')
exports['Renewed-Weathersync']:FreezeTime(true, 'my_resource')

exports['Renewed-Weathersync']:SetBlackout(true, false, 'my_resource')
exports['Renewed-Weathersync']:SetPlayerBlackout(source, true, 'my_resource')
```

## Client override exports

Owner-based controls prevent one resource from restoring global sync while another resource still needs an override.

```lua
exports['Renewed-Weathersync']:DisableSync('character_select', {
    priority = 100,
    weather = 'EXTRASUNNY',
    hour = 12,
    minute = 0,
    frozen = true,
})

exports['Renewed-Weathersync']:EnableSync('character_select')
```

Temporary override without disabling global synchronization:

```lua
exports['Renewed-Weathersync']:PushOverride('cutscene', {
    priority = 80,
    weather = 'FOGGY',
    hour = 22,
    minute = 0,
    blackout = true,
})

exports['Renewed-Weathersync']:RemoveOverride('cutscene')
```

## Routing buckets

Enable bucket weather in `config/buckets.lua`.

When another resource changes a player's routing bucket, use:

```lua
exports['Renewed-Weathersync']:SetPlayerBucket(source, bucketId, true)
```

When the bucket was already changed elsewhere:

```lua
exports['Renewed-Weathersync']:RefreshPlayerBucket(source)
```

This publishes `dexRoutingBucket` to the player state bag and makes the client immediately select the correct bucket weather and time.

## qb-weathersync compatibility

The resource provides `qb-weathersync` and implements:

- `nextWeatherStage`
- `setDynamicWeather`
- `setWeather`
- `setTime`
- `setBlackout`
- `setTimeFreeze`
- `getBlackoutState`
- `getTimeFreezeState`
- `getWeatherState`
- `getDynamicWeather`
- `getTime`

Legacy client enable/disable events are also supported.

## cd_easytime compatibility

The resource provides `cd_easytime`, exposes `GetWeather`, and supports `cd_easytime:PauseSync`.

`setr weather_disablecd true` disables the inbound PauseSync compatibility event. The `GetWeather` export stays registered so resources do not detect a provided dependency with a missing export.

## Migration notes

Version 2.0 intentionally removes the old `classes/weather.lua`, `server/weatherbuilder.lua`, and misspelled `compatability` directory.

The old GlobalState keys are still mirrored by default:

- `weather`
- `currentTime`
- `timeScale`
- `freezeTime`
- `blackOut`
- `isNight`

New integrations should use the normalized `dexWeather`, `dexTime`, `dexBlackout`, and `dexBucketWeather` states or the public exports.

## License

This remains licensed under GPL-3.0. The rebuild preserves the upstream license and clearly identifies the modified implementation.
