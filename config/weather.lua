return {
    dynamic = true,
    serverDuration = 14,
    weatherCycleMinutes = 30,
    transitionSeconds = 60,

    useScheduledWeather = true,

    rain = {
        minimumMinutesBetween = 180,
        delayAfterRestart = 60,
    },

    seasonal = {
        decemberSnow = true,
    },

    builder = {
        useStaticWeather = true,
        useSequences = true,
        sequenceChance = 0.55,
        maximumAttempts = 1000,
        fallbackWeather = 'EXTRASUNNY',
        minimumDuration = 1,
        maximumDuration = 1440,
    },

    staticWeather = {
        BLIZZARD = 0,
        CLEAR = 12,
        CLEARING = 8,
        CLOUDS = 12,
        EXTRASUNNY = 30,
        FOGGY = 6,
        NEUTRAL = 2,
        OVERCAST = 10,
        RAIN = 5,
        SMOG = 8,
        SNOW = 0,
        SNOWLIGHT = 0,
        THUNDER = 2,
        XMAS = 0,
    },

    sequences = {
        {
            name = 'sunny',
            weight = 25,
            events = {
                { weather = 'SMOG', duration = { 3, 8 }, windSpeed = 0.05 },
                { weather = 'CLEAR', duration = { 5, 10 }, windSpeed = 0.10 },
                { weather = 'EXTRASUNNY', duration = { 8, 15 }, windSpeed = 0.05 },
            },
        },
        {
            name = 'cloudy',
            weight = 20,
            events = {
                { weather = 'OVERCAST', duration = { 5, 10 }, windSpeed = 0.30 },
                { weather = 'CLOUDS', duration = { 8, 15 }, windSpeed = 0.10 },
            },
        },
        {
            name = 'rain-shower',
            weight = 12,
            windDirection = 240.0,
            containsRain = true,
            events = {
                { weather = 'CLOUDS', duration = { 3, 7 }, windSpeed = 0.50 },
                { weather = 'OVERCAST', duration = { 3, 7 }, windSpeed = 1.00 },
                { weather = 'RAIN', duration = { 5, 10 }, windSpeed = 2.00, rainLevel = 0.65 },
                { weather = 'CLEARING', duration = { 3, 7 }, windSpeed = 1.00 },
                { weather = 'EXTRASUNNY', duration = { 5, 10 }, windSpeed = 0.00 },
            },
        },
        {
            name = 'storm',
            weight = 6,
            windDirection = 180.0,
            containsRain = true,
            events = {
                { weather = 'OVERCAST', duration = { 3, 7 }, windSpeed = 2.00 },
                { weather = 'RAIN', duration = { 3, 7 }, windSpeed = 5.00, rainLevel = 0.80 },
                { weather = 'THUNDER', duration = { 3, 7 }, windSpeed = 8.00, rainLevel = 1.00 },
                { weather = 'CLEARING', duration = { 3, 7 }, windSpeed = 2.00 },
            },
        },
        {
            name = 'snow',
            weight = 30,
            month = 12,
            hasSnow = true,
            events = {
                { weather = 'OVERCAST', duration = { 5, 10 }, windSpeed = 0.50 },
                { weather = 'SNOWLIGHT', duration = { 5, 10 }, windSpeed = 1.00 },
                { weather = 'SNOW', duration = { 8, 15 }, windSpeed = 2.00 },
                { weather = 'BLIZZARD', duration = { 5, 10 }, windSpeed = 4.00 },
                { weather = 'CLEARING', duration = { 5, 10 }, windSpeed = 0.50 },
            },
        },
    },
}
