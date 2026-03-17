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
M.skip_next = api.skip_next
M.skip_prev = api.skip_prev
M.toggle_play_pause = api.toggle_play_pause
M.refresh_token = api.refresh_token
M.save_token = api.save_token

function M.get_current_playing()
    local result, error = api.get_current_playing()

    if error ~= "" or result == nil or result.item == nil then
        print(error ~= nil and error or "Nothing playing")
        return
    end

    local item = result.item
    local artists = {}
    for _, artist in ipairs(item.artists or {}) do
        table.insert(artists, artist.name)
    end


    local artist_str = table.concat(artists, ", ")

    local song_str = ""
    if item.album and item.album.name then
        song_str = string.format("%s (%s)", item.name, item.album.name)
    else
        song_str = string.format("%s", item.name)
    end

    local final = string.format("%s\n%s", song_str, artist_str)

    local pcall_ok, fidget = pcall(require, "fidget")

    if pcall_ok then
        fidget.notify(final)
    else
        print(final)
    end
end

return M
