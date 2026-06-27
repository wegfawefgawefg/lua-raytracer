package.path = "./?.lua;./?/init.lua;./src/?.lua;" .. package.path

local socket = require("socket")
local raymarcher = require("src.raymarcher")

local host = os.getenv("HOST") or "127.0.0.1"
local port = tonumber(os.getenv("PORT")) or 8080

local function url_decode(value)
  value = value:gsub("+", " ")
  return value:gsub("%%(%x%x)", function(hex)
    return string.char(tonumber(hex, 16))
  end)
end

local function parse_query(query)
  local params = {}
  if not query then
    return params
  end

  for pair in query:gmatch("[^&]+") do
    local key, value = pair:match("^([^=]*)=?(.*)$")
    params[url_decode(key)] = url_decode(value)
  end

  return params
end

local function split_path(target)
  local path, query = target:match("^([^?]*)%??(.*)$")
  if query == "" then
    query = nil
  end
  return path, parse_query(query)
end

local function escape_html(value)
  return tostring(value)
    :gsub("&", "&amp;")
    :gsub("<", "&lt;")
    :gsub(">", "&gt;")
    :gsub('"', "&quot;")
end

local function json_string(value)
  return '"' .. tostring(value):gsub('\\', '\\\\'):gsub('"', '\\"'):gsub("\n", "\\n") .. '"'
end

local function json_object(values)
  local parts = {}
  for key, value in pairs(values) do
    local encoded
    if type(value) == "number" or type(value) == "boolean" then
      encoded = tostring(value)
    else
      encoded = json_string(value)
    end
    parts[#parts + 1] = json_string(key) .. ":" .. encoded
  end
  table.sort(parts)
  return "{" .. table.concat(parts, ",") .. "}"
end

local function response(status, content_type, body)
  local reason = ({
    [200] = "OK",
    [404] = "Not Found",
    [405] = "Method Not Allowed",
    [500] = "Internal Server Error",
  })[status] or "OK"

  return table.concat({
    string.format("HTTP/1.1 %d %s", status, reason),
    "Server: hereserver.lua",
    "Connection: close",
    "Content-Type: " .. content_type,
    "Content-Length: " .. #body,
    "",
    body,
  }, "\r\n")
end

local routes = {}

routes["/"] = function()
  return response(200, "text/html; charset=utf-8", [[
<!doctype html>
<html>
  <head>
    <meta charset="utf-8">
    <title>hereserver.lua</title>
    <style>
      body { font: 16px/1.45 system-ui, sans-serif; margin: 40px; max-width: 720px; }
      code { background: #eee; padding: 2px 5px; border-radius: 4px; }
      li { margin: 8px 0; }
    </style>
  </head>
  <body>
    <h1>hereserver.lua</h1>
    <p>A tiny LuaSocket HTTP server. No framework, just routes.</p>
    <ul>
      <li><a href="/health"><code>/health</code></a></li>
      <li><a href="/time"><code>/time</code></a></li>
      <li><a href="/echo?name=vega"><code>/echo?name=vega</code></a></li>
      <li><a href="/routes"><code>/routes</code></a></li>
      <li><a href="/color?x=32&y=32&t=0"><code>/color?x=32&amp;y=32&amp;t=0</code></a></li>
    </ul>
  </body>
</html>
]])
end

routes["/health"] = function()
  return response(200, "application/json", json_object({
    ok = true,
    runtime = _VERSION,
  }))
end

routes["/time"] = function()
  return response(200, "application/json", json_object({
    epoch = os.time(),
    utc = os.date("!%Y-%m-%dT%H:%M:%SZ"),
  }))
end

routes["/echo"] = function(request)
  local name = request.query.name or "somebody"
  return response(200, "text/plain; charset=utf-8", "hello, " .. escape_html(name) .. "\n")
end

routes["/routes"] = function()
  local names = {}
  for route in pairs(routes) do
    names[#names + 1] = route
  end
  table.sort(names)
  return response(200, "application/json", json_object({
    routes = table.concat(names, ", "),
  }))
end

routes["/color"] = function(request)
  local width = tonumber(request.query.w) or 64
  local height = tonumber(request.query.h) or 64
  local x = tonumber(request.query.x) or math.floor(width / 2)
  local y = tonumber(request.query.y) or math.floor(height / 2)
  local time = tonumber(request.query.t) or 0.0
  local r, g, b = raymarcher.color_at(width, height, x, y, time)

  return response(200, "application/json", json_object({
    b = b,
    g = g,
    r = r,
    x = x,
    y = y,
  }))
end

local function handle_request(client)
  client:settimeout(2)

  local request_line = client:receive("*l")
  if not request_line then
    return
  end

  local method, target = request_line:match("^(%S+)%s+(%S+)%s+HTTP/%d%.%d$")
  repeat
    local line = client:receive("*l")
  until line == nil or line == ""

  if method ~= "GET" then
    client:send(response(405, "text/plain; charset=utf-8", "only GET is supported\n"))
    return
  end

  local path, query = split_path(target or "/")
  local handler = routes[path]
  if not handler then
    client:send(response(404, "text/plain; charset=utf-8", "no route for " .. path .. "\n"))
    return
  end

  local ok, body = pcall(handler, {
    method = method,
    path = path,
    query = query,
  })

  if ok then
    client:send(body)
  else
    client:send(response(500, "text/plain; charset=utf-8", tostring(body) .. "\n"))
  end
end

local server = assert(socket.bind(host, port))
server:settimeout(0.2)

print(string.format("hereserver.lua listening on http://%s:%d", host, port))
print("press Ctrl-C to stop")

while true do
  local client = server:accept()
  if client then
    handle_request(client)
    client:close()
  end
end
