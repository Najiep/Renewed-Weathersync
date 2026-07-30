return {
    enabled = false,
    autoDetectInterval = 0, -- 0 disables polling. Prefer exports when another resource changes buckets.

    buckets = {
        [0] = {
            inheritGlobal = true,
        },

        -- Example:
        -- [2] = {
        --     inheritGlobal = false,
        --     weather = {
        --         weather = 'THUNDER',
        --         transition = 5,
        --         windSpeed = 4.0,
        --         windDirection = 180.0,
        --         rainLevel = 1.0,
        --         hasSnow = false,
        --     },
        --     time = {
        --         hour = 23,
        --         minute = 0,
        --         scale = 99999999,
        --         frozen = true,
        --     },
        -- },
    },
}
