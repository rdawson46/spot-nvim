local M = {}

local uv = vim.loop
local config = require("spot-nvim.config")
local api = require("spot-nvim.api")

local PORT = 8888
local REDIRECT_URI = "http://127.0.0.1:" .. PORT .. "/callback"
local SCOPES = "user-read-playback-state user-modify-playback-state"

local function is_empty(s)
    return s == nil or s == ""
end

local function urlencode(s)
    return (tostring(s):gsub("[^%w%-_%.~]", function(c)
        return string.format("%%%02X", c:byte())
    end))
end

local function build_auth_url()
    return string.format(
        "https://accounts.spotify.com/authorize?client_id=%s&response_type=code&redirect_uri=%s&scope=%s",
        urlencode(config.client_id),
        urlencode(REDIRECT_URI),
        urlencode(SCOPES)
    )
end

local function is_ssh_session()
    return not is_empty(vim.env.SSH_CONNECTION) or not is_empty(vim.env.SSH_CLIENT)
end

local function has_credentials()
    if is_empty(config.client_id) or is_empty(config.client_secret) then
        print("Error: Missing client_id or client_secret in spot-nvim configuration.")
        return false
    end
    return true
end

local function extract_code(input)
    if is_empty(input) then
        return nil
    end
    local trimmed = vim.trim(input)
    local code = trimmed:match("[?&]code=([^&%s]+)")
    if code then
        return code
    end
    if trimmed:match("^[%w%-_%.~]+$") then
        return trimmed
    end
    return nil
end

local function finish_auth(code)
    local success, err_msg = api.exchange_code(code)
    if success then
        print("spot-nvim: Authentication successful!")
    else
        print("spot-nvim: Authentication failed: " .. (err_msg or "Unknown error"))
    end
end

function M.manual_authenticate()
    if not has_credentials() then
        return
    end

    local auth_url = build_auth_url()

    if is_ssh_session() then
        print("spot-nvim: SSH session detected, using manual authentication.")
    else
        print("spot-nvim: Using manual authentication.")
    end
    print("spot-nvim: 1. Open this URL in a browser on your local machine:")
    print(auth_url)
    print("spot-nvim: 2. Authorize, then copy the redirect URL from the browser's address bar.")
    print("spot-nvim:    The page will fail to load (nothing listens on 127.0.0.1:" .. PORT .. " here) — that's expected, the code is still in the address bar.")

    local handle = function(input)
        if is_empty(input) then
            print("spot-nvim: Authentication cancelled.")
            return
        end
        local code = extract_code(input)
        if not code then
            print("spot-nvim: Could not find an authorization code in that input.")
            return
        end
        finish_auth(code)
    end

    if vim.ui and vim.ui.input then
        vim.ui.input({ prompt = "Paste redirect URL or code: " }, handle)
    else
        handle(vim.fn.input("Paste redirect URL or code: "))
    end
end

function M.browser_authenticate()
    if not has_credentials() then
        return
    end

    local server = uv.new_tcp()

    if server == nil then
        print("Couldn't create new tcp")
        return
    end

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
                        finish_auth(code)
                    end)
                end
            end
        end)
    end)

    print("Opening browser for Spotify authentication...")
    -- Use vim.ui.open (if available, added in Neovim 0.10) or fall back to OS commands
    local auth_url = build_auth_url()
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

function M.authenticate()
    local method = config.auth_method
    if is_empty(method) then
        method = "auto"
    end
    if method == "manual" then
        M.manual_authenticate()
    elseif method == "browser" then
        M.browser_authenticate()
    elseif method == "auto" then
        if is_ssh_session() then
            M.manual_authenticate()
        else
            M.browser_authenticate()
        end
    else
        print("spot-nvim: Invalid auth_method '" .. tostring(method) .. "'. Expected 'auto', 'browser', or 'manual'.")
    end
end

return M
