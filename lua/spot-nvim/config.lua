local M = {}

M.client_id = ""
M.client_secret = ""

function M.setup(opts)
    for k, v in pairs(opts or {}) do
        M[k] = v
    end
end

return M
