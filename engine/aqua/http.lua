-- Offline fork: all outbound HTTP is disabled. Callers already treat a nil
-- result as a failed request, so online features fail closed instead of
-- silently reaching the network.
local http = {}

---@param url string|table
---@param body string?
---@return nil
---@return string
function http.request(url, body)
	return nil, "network disabled (offline build)"
end

return http
