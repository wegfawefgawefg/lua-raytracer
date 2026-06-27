package.path = "./?.lua;./?/init.lua;./src/?.lua;" .. package.path

local Raymarcher = require("src.raymarcher").Raymarcher

local width = tonumber(os.getenv("WIDTH")) or 64
local height = tonumber(os.getenv("HEIGHT")) or 64
local frames = tonumber(os.getenv("FRAMES")) or 30

local pixels = {}
local raymarcher = Raymarcher.new(width, height)

local start = os.clock()
for frame = 0, frames - 1 do
  raymarcher:render_into(pixels, frame / 60.0)
end
local elapsed = os.clock() - start

print(string.format("%d frames at %dx%d: %.3fs", frames, width, height, elapsed))
print(string.format("%.2f fps render-only", frames / elapsed))
print(string.format("%.2f ms/frame", elapsed / frames * 1000))
