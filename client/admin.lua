local WEATHER_OPTIONS = {
    { label = 'Blizzard', value = 'BLIZZARD' },
    { label = 'Clear', value = 'CLEAR' },
    { label = 'Clearing', value = 'CLEARING' },
    { label = 'Clouds', value = 'CLOUDS' },
    { label = 'Extra Sunny', value = 'EXTRASUNNY' },
    { label = 'Foggy', value = 'FOGGY' },
    { label = 'Halloween', value = 'HALLOWEEN' },
    { label = 'Neutral', value = 'NEUTRAL' },
    { label = 'Overcast', value = 'OVERCAST' },
    { label = 'Rain', value = 'RAIN' },
    { label = 'Smog', value = 'SMOG' },
    { label = 'Snow', value = 'SNOW' },
    { label = 'Snow Light', value = 'SNOWLIGHT' },
    { label = 'Thunder', value = 'THUNDER' },
    { label = 'XMAS', value = 'XMAS' },
}

local function notify(success, message)
    lib.notify({
        type = success and 'success' or 'error',
        description = message,
    })
end

local function fetchSnapshot()
    return lib.callback.await('Renewed-Weathersync:server:getSnapshot', false)
end

local openAdmin
local openForecast

local function openQueueEvent(index, event)
    lib.registerContext({
        id = 'renewed_weather_queue_event',
        title = ('Weather Event #%s'):format(index),
        menu = 'renewed_weather_forecast',
        options = {
            {
                title = event.weather,
                icon = 'cloud',
                readOnly = true,
                metadata = {
                    { label = 'Duration', value = ('%s minutes'):format(event.duration) },
                    { label = 'Wind', value = tostring(event.windSpeed or 0.0) },
                    { label = 'Direction', value = tostring(event.windDirection or 0.0) },
                    { label = 'Snow', value = event.hasSnow and 'Yes' or 'No' },
                },
            },
            {
                title = 'Edit weather type',
                icon = 'cloud-arrow-up',
                onSelect = function()
                    local input = lib.inputDialog('Edit Weather Event', {
                        {
                            type = 'select',
                            label = 'Weather',
                            required = true,
                            default = event.weather,
                            options = WEATHER_OPTIONS,
                        },
                    })

                    if not input then return end

                    local result = lib.callback.await(
                        'Renewed-Weathersync:server:updateQueue',
                        false,
                        index,
                        { weather = input[1] }
                    )

                    notify(result ~= false, result and 'Weather event updated.' or 'Unable to update event.')
                    if result then openForecast(fetchSnapshot().forecast) end
                end,
            },
            {
                title = 'Edit duration',
                icon = 'hourglass-half',
                onSelect = function()
                    local input = lib.inputDialog('Edit Event Duration', {
                        {
                            type = 'number',
                            label = 'Minutes',
                            required = true,
                            min = 1,
                            max = 1440,
                            default = event.duration,
                        },
                    })

                    if not input then return end

                    local result = lib.callback.await(
                        'Renewed-Weathersync:server:updateQueue',
                        false,
                        index,
                        { duration = input[1] }
                    )

                    notify(result ~= false, result and 'Duration updated.' or 'Unable to update duration.')
                    if result then openForecast(fetchSnapshot().forecast) end
                end,
            },
            {
                title = 'Remove event',
                icon = 'trash',
                iconColor = '#ef4444',
                onSelect = function()
                    local confirmed = lib.alertDialog({
                        header = 'Remove weather event?',
                        content = 'The queue will safely advance when the active event is removed.',
                        centered = true,
                        cancel = true,
                    })

                    if confirmed ~= 'confirm' then return end

                    local result = lib.callback.await(
                        'Renewed-Weathersync:server:removeQueueEvent',
                        false,
                        index
                    )

                    notify(result == true, result and 'Event removed.' or 'Unable to remove event.')
                    if result then openForecast(fetchSnapshot().forecast) end
                end,
            },
        },
    })

    lib.showContext('renewed_weather_queue_event')
end

openForecast = function(forecast)
    forecast = forecast or {}
    local events = forecast.events or {}
    local options = {}

    for i = 1, #events do
        local index = i
        local event = events[i]

        options[#options + 1] = {
            title = index == 1
                and ('Current: %s'):format(event.weather)
                or ('Upcoming: %s'):format(event.weather),
            description = ('%s minutes · wind %.2f'):format(event.duration, event.windSpeed or 0.0),
            icon = index == 1 and 'cloud-sun' or 'cloud-arrow-up',
            arrow = true,
            onSelect = function()
                openQueueEvent(index, event)
            end,
        }
    end

    if #options == 0 then
        options[1] = {
            title = 'Forecast unavailable',
            icon = 'triangle-exclamation',
            readOnly = true,
        }
    end

    lib.registerContext({
        id = 'renewed_weather_forecast',
        title = forecast.dynamic and 'Dynamic Forecast' or 'Static Forecast',
        menu = 'renewed_weather_admin',
        options = options,
    })

    lib.showContext('renewed_weather_forecast')
end

openAdmin = function(snapshot)
    snapshot = snapshot or fetchSnapshot()
    if not snapshot then
        return notify(false, 'Unable to retrieve weather state.')
    end

    local weather = snapshot.weather or {}
    local time = snapshot.time or {}
    local blackout = snapshot.blackout or {}
    local forecast = snapshot.forecast or {}

    lib.registerContext({
        id = 'renewed_weather_admin',
        title = 'WeatherSync Management',
        options = {
            {
                title = ('Current Weather: %s'):format(weather.weather or 'UNKNOWN'),
                icon = 'cloud',
                readOnly = true,
                metadata = {
                    { label = 'Remaining', value = ('%s seconds'):format(weather.remaining or 0) },
                    { label = 'Source', value = weather.source or 'unknown' },
                    { label = 'Snow', value = weather.hasSnow and 'Enabled' or 'Disabled' },
                },
            },
            {
                title = 'Set persistent weather',
                icon = 'cloud-arrow-up',
                onSelect = function()
                    local input = lib.inputDialog('Set Weather', {
                        {
                            type = 'select',
                            label = 'Weather',
                            required = true,
                            options = WEATHER_OPTIONS,
                        },
                        {
                            type = 'number',
                            label = 'Duration in minutes',
                            required = true,
                            min = 1,
                            max = 1440,
                            default = 30,
                        },
                    })

                    if not input then return end

                    local result = lib.callback.await(
                        'Renewed-Weathersync:server:setWeather',
                        false,
                        input[1],
                        {
                            duration = input[2],
                            persistent = true,
                            transition = 10,
                            source = 'admin_ui',
                        }
                    )

                    notify(result ~= false, result and 'Weather updated.' or 'Unable to set weather.')
                    if result then openAdmin(fetchSnapshot()) end
                end,
            },
            {
                title = 'Forecast queue',
                description = ('%s queued events'):format(#(forecast.events or {})),
                icon = 'list',
                arrow = true,
                onSelect = function()
                    openForecast(forecast)
                end,
            },
            {
                title = 'Skip current weather',
                icon = 'forward-step',
                onSelect = function()
                    local result = lib.callback.await('Renewed-Weathersync:server:skipWeather', false)
                    notify(result ~= false, result and 'Weather advanced.' or 'Unable to skip weather.')
                    if result then openAdmin(fetchSnapshot()) end
                end,
            },
            {
                title = forecast.dynamic and 'Disable dynamic weather' or 'Enable dynamic weather',
                icon = forecast.dynamic and 'pause' or 'play',
                onSelect = function()
                    local result = lib.callback.await(
                        'Renewed-Weathersync:server:setDynamic',
                        false,
                        not forecast.dynamic
                    )

                    notify(result ~= false, result ~= false and 'Dynamic mode updated.' or 'Unable to update mode.')
                    openAdmin(fetchSnapshot())
                end,
            },
            {
                title = ('Time: %02d:%02d'):format(time.hour or 0, time.minute or 0),
                description = time.frozen and 'Frozen' or ('Scale: %sms'):format(time.scale or 0),
                icon = 'clock',
                onSelect = function()
                    local input = lib.inputDialog('Set Time', {
                        { type = 'number', label = 'Hour', min = 0, max = 23, required = true, default = time.hour },
                        { type = 'number', label = 'Minute', min = 0, max = 59, required = true, default = time.minute },
                    })

                    if not input then return end

                    local result = lib.callback.await(
                        'Renewed-Weathersync:server:setTime',
                        false,
                        input[1],
                        input[2]
                    )

                    notify(result ~= false, result and 'Time updated.' or 'Unable to update time.')
                    if result then openAdmin(fetchSnapshot()) end
                end,
            },
            {
                title = time.frozen and 'Unfreeze time' or 'Freeze time',
                icon = 'snowflake',
                onSelect = function()
                    local result = lib.callback.await(
                        'Renewed-Weathersync:server:setTimeFrozen',
                        false,
                        not time.frozen
                    )

                    notify(result ~= false, result and 'Freeze state updated.' or 'Unable to update freeze state.')
                    if result then openAdmin(fetchSnapshot()) end
                end,
            },
            {
                title = blackout.enabled and 'Disable blackout' or 'Enable blackout',
                icon = 'lightbulb',
                onSelect = function()
                    local result = lib.callback.await(
                        'Renewed-Weathersync:server:setBlackout',
                        false,
                        not blackout.enabled
                    )

                    notify(result ~= false, result and 'Blackout state updated.' or 'Unable to update blackout.')
                    if result then openAdmin(fetchSnapshot()) end
                end,
            },
        },
    })

    lib.showContext('renewed_weather_admin')
end

RegisterNetEvent('Renewed-Weathersync:client:openAdmin', openAdmin)
RegisterNetEvent('Renewed-Weathersync:client:viewForecast', openForecast)

RegisterNetEvent('Renewed-Weathersync:client:showDebug', function(snapshot)
    local localWeather = DexWeatherSync.Weather:GetEffectiveState() or {}
    local localTime = DexWeatherSync.Time:GetEffectiveState() or {}

    lib.registerContext({
        id = 'renewed_weather_debug',
        title = 'WeatherSync Diagnostics',
        options = {
            {
                title = 'Client State',
                readOnly = true,
                metadata = {
                    { label = 'Framework', value = DexWeatherSync.framework },
                    { label = 'Sync enabled', value = tostring(DexWeatherSync.syncEnabled) },
                    { label = 'Routing bucket', value = tostring(DexWeatherSync.Weather.bucket) },
                    { label = 'Weather', value = localWeather.weather or 'nil' },
                    { label = 'Time', value = ('%02d:%02d'):format(localTime.hour or 0, localTime.minute or 0) },
                },
            },
            {
                title = 'Server State',
                readOnly = true,
                metadata = {
                    { label = 'Weather', value = snapshot.weather and snapshot.weather.weather or 'nil' },
                    { label = 'Dynamic', value = tostring(snapshot.forecast and snapshot.forecast.dynamic) },
                    { label = 'Queue size', value = tostring(snapshot.forecast and #(snapshot.forecast.events or {}) or 0) },
                    { label = 'Blackout', value = tostring(snapshot.blackout and snapshot.blackout.enabled) },
                },
            },
        },
    })

    lib.showContext('renewed_weather_debug')
end)
