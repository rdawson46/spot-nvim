local M = {}

local config = require("spot-nvim.config")
local api = require("spot-nvim.api")
local auth = require("spot-nvim.auth")

function M.setup(opts)
    opts =  opts or {}
    config.setup(opts)

    vim.api.nvim_create_user_command("SpotifyAuth", function()
        M.authenticate()
    end, { desc = "Authenticate with Spotify" })
end

-- Re-expose API and Auth methods
M.authenticate = auth.authenticate
M.get_current_playing = api.get_current_playing
M.skip_next = api.skip_next
M.skip_prev = api.skip_prev
M.toggle_play_pause = api.toggle_play_pause
M.refresh_token = api.refresh_token
M.save_token = api.save_token

return M
