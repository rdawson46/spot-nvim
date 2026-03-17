local M = {}

local BASE_URL = "https://api.spotify.com/v1"
local CACHE_DIR = vim.fn.stdpath("cache") .. "/spot-nvim"
local TOKEN_FILE = CACHE_DIR .. "/token.json"

-- Ensure cache directory exists
vim.fn.mkdir(CACHE_DIR, "p")

local function request(method, endpoint, body, is_retry)
    local token_data = M.get_token()
    if not token_data or not token_data.access_token then
        return nil, "Not authenticated"
    end

    local url = (endpoint:match("^http") and "" or BASE_URL) .. endpoint
    local cmd = {
        "curl",
        "-s",
        "-X", method,
        "-H", "Authorization: Bearer " .. token_data.access_token,
        "-H", "Content-Type: application/json",
        url
    }

    if body then
        table.insert(cmd, "-d")
        table.insert(cmd, vim.json.encode(body))
    end

    local result = vim.fn.system(cmd)

    -- Handle unauthorized error (401)
    if result:match("401 Unauthorized") or result:match('"status": 401') then
        if not is_retry and token_data.refresh_token then
            local success = M.refresh_token()
            if success then
                return request(method, endpoint, body, true)
            end
        end
        return nil, "Unauthorized"
    end

    if result == "" then
        return nil, "No response"
    end

    local success, decoded = pcall(vim.json.decode, result)
    if not success then
        -- Some endpoints return empty body on success (204 No Content)
        return { success = true }, ""
    end

    return decoded, ""
end

function M.exchange_code(code)
    local config = require("spot-nvim.config")
    if not config.client_id or not config.client_secret then
        return false, "Missing client_id or client_secret"
    end

    local redirect_uri = "http://127.0.0.1:8888/callback"
    local cmd = {
        "curl",
        "-s",
        "-X", "POST",
        "-H", "Content-Type: application/x-www-form-urlencoded",
        "-d", "grant_type=authorization_code",
        "-d", "code=" .. code,
        "-d", "redirect_uri=" .. redirect_uri,
        "-u", config.client_id .. ":" .. config.client_secret,
        "https://accounts.spotify.com/api/token"
    }

    local result = vim.fn.system(cmd)
    local success, decoded = pcall(vim.json.decode, result)
    if success and decoded.access_token then
        M.save_token(decoded)
        return true
    end

    return false, "Failed to exchange code: " .. result
end

function M.refresh_token()
    local token_data = M.get_token()
    if not token_data or not token_data.refresh_token then
        return false, "No refresh token available"
    end

    local config = require("spot-nvim.config")
    if not config.client_id or not config.client_secret then
        return false, "Missing client_id or client_secret"
    end

    local cmd = {
        "curl",
        "-s",
        "-X", "POST",
        "-H", "Content-Type: application/x-www-form-urlencoded",
        "-d", "grant_type=refresh_token",
        "-d", "refresh_token=" .. token_data.refresh_token,
        "-u", config.client_id .. ":" .. config.client_secret,
        "https://accounts.spotify.com/api/token"
    }

    local result = vim.fn.system(cmd)
    local success, decoded = pcall(vim.json.decode, result)
    if success and decoded.access_token then
        token_data.access_token = decoded.access_token
        if decoded.refresh_token then
            token_data.refresh_token = decoded.refresh_token
        end
        M.save_token(token_data)
        return true
    end

    return false, "Failed to refresh token: " .. result
end

function M.get_token()
    if vim.fn.filereadable(TOKEN_FILE) == 0 then
        return nil
    end
    local content = vim.fn.readfile(TOKEN_FILE)
    return vim.json.decode(table.concat(content, ""))
end

function M.save_token(token_data)
    -- token_data should be a table: { access_token = "...", refresh_token = "...", expires_in = ... }
    vim.fn.writefile({vim.json.encode(token_data)}, TOKEN_FILE)
end

-- Note on Authentication:
-- To get the initial token, you can:
-- 1. Call `require('spot-nvim').authenticate()` which will open your browser.
-- 2. Ensure your Spotify App has `http://127.0.0.1:8888/callback` as a redirect URI.

function M.get_current_playing()
    return request("GET", "/me/player/currently-playing")
end

function M.skip_next()
    return request("POST", "/me/player/next")
end

function M.skip_prev()
    return request("POST", "/me/player/previous")
end

function M.toggle_play_pause()
    local playback = request("GET", "/me/player")
    if not playback then
        return nil, "Could not get playback status"
    end

    if playback.is_playing then
        return request("PUT", "/me/player/pause")
    else
        return request("PUT", "/me/player/play")
    end
end

return M
