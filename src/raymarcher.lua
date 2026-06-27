local Vec3 = require("src.vec3")

local cos = math.cos
local floor = math.floor
local max = math.max
local min = math.min
local sin = math.sin

local MAX_STEPS = 96
local MAX_DIST = 8.0
local SURFACE_DIST = 0.0008
local NORMAL_EPS = 0.002

local MATERIAL_MIRROR = "mirror"
local MATERIAL_RED = "red"
local MATERIAL_BLUE = "blue"
local MATERIAL_FLOOR = "floor"

local LIGHT_DIR = Vec3.new(-0.35, 0.82, -0.52):normalize()

local Raymarcher = {}
Raymarcher.__index = Raymarcher

local function clamp(value, low, high)
  if value < low then
    return low
  end
  if value > high then
    return high
  end
  return value
end

local function sphere(point, radius)
  return point:length() - radius
end

local function wobbly_sphere(point, center, radius, time)
  local local_point = point - center
  return local_point:length()
    - radius
    + sin(local_point.x * 12.0 + time * 1.4) * 0.025
    + cos(local_point.y * 13.0 + time * 1.1) * 0.025
end

local function scene(point, time)
  local center_sphere = wobbly_sphere(point, Vec3.new(0.0, 0.35, 0.0), 1.0, time)
  local left_sphere = sphere(point - Vec3.new(-1.45, -0.28, 0.85), 0.32)
  local right_sphere = sphere(point - Vec3.new(1.25, -0.35, -0.75), 0.28)
  local floor_dist = point.y + 1.0

  local distance = center_sphere
  local material = MATERIAL_MIRROR

  if left_sphere < distance then
    distance = left_sphere
    material = MATERIAL_RED
  end
  if right_sphere < distance then
    distance = right_sphere
    material = MATERIAL_BLUE
  end
  if floor_dist < distance then
    distance = floor_dist
    material = MATERIAL_FLOOR
  end

  return distance, material
end

local function orbit_camera(time)
  local orbit = 2.9
  local yaw = time * 0.35
  return Vec3.new(
    orbit * cos(yaw),
    0.9 + 0.15 * sin(time * 0.17),
    orbit * sin(yaw)
  )
end

local function ray_direction(camera, target, u, v)
  local forward = (target - camera):normalize()
  local right = forward:cross(Vec3.new(0, 1, 0)):normalize()
  local up = right:cross(forward)
  return (forward * 2.0 + right * u + up * v):normalize()
end

local function march(origin, direction, time)
  local distance = 0.0
  local material = nil

  for step = 0, MAX_STEPS - 1 do
    local point = origin + direction * distance
    local sdf
    sdf, material = scene(point, time)
    if sdf < SURFACE_DIST then
      return true, distance, step, material
    end
    distance = distance + sdf
    if distance > MAX_DIST then
      break
    end
  end

  return false, distance, MAX_STEPS, material
end

local function estimate_normal(point, time)
  local e = NORMAL_EPS
  local dx = scene(point + Vec3.new(e, 0, 0), time) - scene(point - Vec3.new(e, 0, 0), time)
  local dy = scene(point + Vec3.new(0, e, 0), time) - scene(point - Vec3.new(0, e, 0), time)
  local dz = scene(point + Vec3.new(0, 0, e), time) - scene(point - Vec3.new(0, 0, e), time)
  return Vec3.new(dx, dy, dz):normalize()
end

local function checker(point)
  local cell = (floor(point.x * 1.35) + floor(point.z * 1.35)) % 2
  if cell == 0 then
    return Vec3.new(0.24, 0.29, 0.33)
  end
  return Vec3.new(0.14, 0.18, 0.21)
end

local function sky(direction)
  local t = clamp(direction.y * 0.5 + 0.5, 0.0, 1.0)
  return Vec3.new(0.025, 0.03, 0.05) * (1.0 - t) + Vec3.new(0.28, 0.38, 0.55) * t
end

local function reflect(direction, normal)
  return direction - normal * (2.0 * direction:dot(normal))
end

local function soft_shadow(origin, time)
  local result = 1.0
  local distance = 0.04

  for _ = 1, 20 do
    local point = origin + LIGHT_DIR * distance
    local h = scene(point, time)
    if h < 0.001 then
      return 0.12
    end
    result = min(result, 10.0 * h / distance)
    distance = distance + clamp(h, 0.025, 0.42)
    if distance > 7.0 then
      break
    end
  end

  return clamp(result, 0.12, 1.0)
end

local function shade(point, normal, view_dir, material, steps, time)
  local diffuse = max(normal:dot(LIGHT_DIR), 0.0)
  local half_vec = (LIGHT_DIR - view_dir):normalize()
  local specular = max(normal:dot(half_vec), 0.0) ^ 24.0
  local rim = (1.0 - max(normal:dot(-view_dir), 0.0)) ^ 2.0
  local shadow = soft_shadow(point + normal * 0.02, time)
  local ao = 1.0 - steps / MAX_STEPS * 0.35

  local base
  local spec_weight
  if material == MATERIAL_MIRROR then
    base = Vec3.new(0.95, 0.35, 0.22)
    spec_weight = 0.95
  elseif material == MATERIAL_RED then
    base = Vec3.new(0.95, 0.18, 0.1)
    spec_weight = 0.45
  elseif material == MATERIAL_BLUE then
    base = Vec3.new(0.1, 0.34, 1.0)
    spec_weight = 0.45
  else
    base = checker(point)
    spec_weight = 0.45
  end

  local color = base * ((0.12 + diffuse * shadow * 0.85) * ao)
  color = color + Vec3.new(1.0, 0.92, 0.78) * specular * shadow * spec_weight
  color = color + Vec3.new(0.25, 0.45, 0.9) * rim * 0.18
  return color
end

local trace
trace = function(origin, direction, time, depth)
  local hit, distance, steps, material = march(origin, direction, time)
  if not hit then
    return sky(direction)
  end

  local point = origin + direction * distance
  local normal = estimate_normal(point, time)
  local color = shade(point, normal, direction, material, steps, time)

  if material == MATERIAL_MIRROR and depth < 1 then
    local reflected = reflect(direction, normal):normalize()
    local reflection = trace(point + normal * 0.025, reflected, time, depth + 1)
    color = color * 0.35 + reflection * 0.65
  end

  return color
end

local function tone_map(color)
  local r = color.x / (1.0 + color.x)
  local g = color.y / (1.0 + color.y)
  local b = color.z / (1.0 + color.z)
  return floor(clamp(r, 0.0, 1.0) * 255 + 0.5),
    floor(clamp(g, 0.0, 1.0) * 255 + 0.5),
    floor(clamp(b, 0.0, 1.0) * 255 + 0.5)
end

function Raymarcher.new(width, height)
  return setmetatable({
    width = width,
    height = height,
    aspect = width / height,
  }, Raymarcher)
end

function Raymarcher:color_at(x, y, time)
  local u = ((x + 0.5) / self.width) * 2.0 - 1.0
  local v = 1.0 - ((y + 0.5) / self.height) * 2.0
  u = u * self.aspect

  local camera = orbit_camera(time)
  local direction = ray_direction(camera, Vec3.new(0.0, 0.15, 0.0), u, v)
  return tone_map(trace(camera, direction, time, 0))
end

function Raymarcher:render_into(pixels, time)
  local offset = 1
  for y = 0, self.height - 1 do
    for x = 0, self.width - 1 do
      local r, g, b = self:color_at(x, y, time)
      pixels[offset] = r
      pixels[offset + 1] = g
      pixels[offset + 2] = b
      pixels[offset + 3] = 255
      offset = offset + 4
    end
  end
end

return {
  Raymarcher = Raymarcher,
  color_at = function(width, height, x, y, time)
    return Raymarcher.new(width, height):color_at(x, y, time)
  end,
}
