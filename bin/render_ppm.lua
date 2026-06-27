package.path = "./?.lua;./?/init.lua;./src/?.lua;" .. package.path

local Raymarcher = require("src.raymarcher").Raymarcher

local width = tonumber(os.getenv("WIDTH")) or 160
local height = tonumber(os.getenv("HEIGHT")) or 90
local time = tonumber(os.getenv("TIME")) or 0.0
local output = os.getenv("OUTPUT") or "frame.ppm"

local pixels = {}
local raymarcher = Raymarcher.new(width, height)
raymarcher:render_into(pixels, time)

local file = assert(io.open(output, "wb"))
file:write(string.format("P6\n%d %d\n255\n", width, height))

local offset = 1
for _ = 1, width * height do
  file:write(string.char(pixels[offset], pixels[offset + 1], pixels[offset + 2]))
  offset = offset + 4
end

file:close()
print(string.format("wrote %s (%dx%d)", output, width, height))
