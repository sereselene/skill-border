local config = require("node_modules/@sereselene/ci/lua/luacheck")

config.files = {
    ["spec"] = {
        std = "+busted",
    },
}

return config
