hl.config({
    decoration = {
        rounding       = 30,
        rounding_power = 2,

        blur = {
            enabled           = true,
            size              = 5,
            passes            = 3,
            new_optimizations = true,
        },

        shadow = {
            enabled      = true,
            range        = 4,
            render_power = 3,
            color        = "rgba(1a1a1aee)",
        },
    },
})
