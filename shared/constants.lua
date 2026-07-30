local Constants = {}

Constants.weatherTypes = {
    BLIZZARD = true,
    CLEAR = true,
    CLEARING = true,
    CLOUDS = true,
    EXTRASUNNY = true,
    FOGGY = true,
    HALLOWEEN = true,
    NEUTRAL = true,
    OVERCAST = true,
    RAIN = true,
    SMOG = true,
    SNOW = true,
    SNOWLIGHT = true,
    THUNDER = true,
    XMAS = true,
}

Constants.rainWeather = {
    RAIN = true,
    THUNDER = true,
}

Constants.snowWeather = {
    BLIZZARD = true,
    SNOW = true,
    SNOWLIGHT = true,
    XMAS = true,
}

Constants.state = {
    weather = 'dexWeather',
    time = 'dexTime',
    blackout = 'dexBlackout',
    bucketWeather = 'dexBucketWeather',
    playerBlackout = 'dexPlayerBlackout',
    playerBucket = 'dexRoutingBucket',
    playerSync = 'dexWeatherSync',
}

return Constants
