# Manual validation checklist

## Startup

- Start with `ox_lib` running.
- Confirm the resource initializes without Lua errors.
- Confirm `GlobalState.dexWeather`, `dexTime`, and `dexBlackout` exist.
- Confirm `/weatherdebug` shows matching server and client values.

## Weather queue

- Open `/weather` and inspect the forecast.
- Edit the active weather and verify it applies immediately.
- Remove the active event and verify exactly one next event becomes active.
- Disable both sequence and static generation temporarily and verify fallback weather is created.
- Set snow/XMAS and verify particles, trails, footsteps, and cleanup.

## Time

- Set time, freeze, unfreeze, and change scale.
- Reconnect and confirm the authoritative time applies.
- Restart the resource with players online and confirm time reapplies.

## Lifecycle

- Test ESX multicharacter logout/login.
- Test QBCore/Qbox unload/load.
- Call DisableSync from two owners, enable one, and verify the second still blocks restoration.
- Remove the final blocker and verify global state reapplies.

## Blackout

- Enable global blackout.
- Set player blackout false and verify global blackout remains active.
- Disable global blackout and enable player blackout for one target.
- Reconnect the target and verify state replication.

## Compatibility

- Exercise every qb-weathersync export.
- Trigger qb client DisableSync and EnableSync.
- Call cd_easytime GetWeather.
- Trigger cd_easytime PauseSync.

## Buckets

- Enable bucket configuration.
- Move a player through `SetPlayerBucket`.
- Verify no weather/time leakage between global and custom bucket states.
