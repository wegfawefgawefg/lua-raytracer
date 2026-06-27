local raymarcher_module = require("src.raymarcher")
local Raymarcher = raymarcher_module.Raymarcher

local width = tonumber(os.getenv("WIDTH")) or 64
local height = tonumber(os.getenv("HEIGHT")) or 64
local scale = tonumber(os.getenv("SCALE")) or 10
local fps_cap = tonumber(os.getenv("FPS")) or 60

local raymarcher
local pixels
local image_data
local image

function love.load()
  love.window.setMode(width * scale, height * scale, { resizable = false })
  love.window.setTitle("lua-raytracer raymarcher")
  love.graphics.setDefaultFilter("nearest", "nearest")

  raymarcher = Raymarcher.new(width, height)
  pixels = {}
  image_data = love.image.newImageData(width, height)
  image = love.graphics.newImage(image_data)
  image:setFilter("nearest", "nearest")
end

function love.update()
  raymarcher:render_into(pixels, love.timer.getTime())

  local offset = 1
  image_data:mapPixel(function(x, y, r, g, b, a)
    local out_r = pixels[offset] / 255
    local out_g = pixels[offset + 1] / 255
    local out_b = pixels[offset + 2] / 255
    offset = offset + 4
    return out_r, out_g, out_b, 1
  end)

  image:replacePixels(image_data)

  if fps_cap > 0 then
    local frame_time = 1.0 / fps_cap
    local sleep_time = frame_time - love.timer.getDelta()
    if sleep_time > 0 then
      love.timer.sleep(sleep_time)
    end
  end
end

function love.draw()
  love.graphics.clear(0, 0, 0, 1)
  love.graphics.draw(image, 0, 0, 0, scale, scale)
  love.graphics.setColor(1, 1, 1, 1)
  love.graphics.print(string.format("%d fps", love.timer.getFPS()), 8, 8)
end
