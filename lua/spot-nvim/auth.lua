local M = {}

local uv = vim.loop
local config = require("spot-nvim.config")
local api = require("spot-nvim.api")

local PORT = 8888
local REDIRECT_URI = "http://127.0.0.1:" .. PORT .. "/callback"
local SCOPES = "user-read-playback-state user-modify-playback-state"

function M.authenticate()
    if not config.client_id or not config.client_secret then
        print("Error: Missing client_id or client_secret in spot-nvim configuration.")
        return
    end

    local server = uv.new_tcp()
    server:bind("127.0.0.1", PORT)

    server:listen(128, function(err)
        local client = uv.new_tcp()
        server:accept(client)

        client:read_start(function(err, data)
            if data then
                local code = data:match("code=([^%s&]+)")
                if code then
                    local success_msg = "HTTP/1.1 200 OK\r\nContent-Type: text/plain\r\n\r\nAuth successful! You can close this tab and return to Neovim."
                    client:write(success_msg)
                    client:shutdown()
                    client:close()
                    server:close()

                    vim.schedule(function()
                        local success, err_msg = api.exchange_code(code)
                        if success then
                            print("spot-nvim: Authentication successful!")
                        else
                            print("spot-nvim: Authentication failed: " .. (err_msg or "Unknown error"))
                        end
                    end)
                end
            end
        end)
    end)

    local auth_url = string.format(
        "https://accounts.spotify.com/authorize?client_id=%s&response_type=code&redirect_uri=%s&scope=%s",
        config.client_id,
        REDIRECT_URI:gsub(":", "%%3A"):gsub("/", "%%2F"), -- Basic encoding
        SCOPES:gsub(" ", "%%20")
    )

    print("Opening browser for Spotify authentication...")
    -- Use vim.ui.open (if available, added in Neovim 0.10) or fall back to OS commands
    if vim.ui and vim.ui.open then
        vim.ui.open(auth_url)
    else
        local opener
        if vim.fn.has("mac") == 1 then
            opener = "open"
        elseif vim.fn.has("unix") == 1 then
            opener = "xdg-open"
        else
            opener = "start"
        end
        os.execute(opener .. " '" .. auth_url .. "'")
    end
end

return M
