local M = {}

M.client_id = ""
M.client_secret = ""
-- "auto" picks the browser flow locally and the manual paste flow over SSH.
-- Force a specific flow with "browser" or "manual".
M.auth_method = "auto"

function M.setup(opts)
    for k, v in pairs(opts or {}) do
        M[k] = v
    end
end

return M
