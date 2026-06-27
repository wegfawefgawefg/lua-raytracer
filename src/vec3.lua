local sqrt = math.sqrt

local Vec3 = {}
Vec3.__index = Vec3

function Vec3.new(x, y, z)
  return setmetatable({
    x = x or 0.0,
    y = y or 0.0,
    z = z or 0.0,
  }, Vec3)
end

function Vec3.__add(a, b)
  return Vec3.new(a.x + b.x, a.y + b.y, a.z + b.z)
end

function Vec3.__sub(a, b)
  return Vec3.new(a.x - b.x, a.y - b.y, a.z - b.z)
end

function Vec3.__unm(a)
  return Vec3.new(-a.x, -a.y, -a.z)
end

function Vec3.__mul(a, b)
  if type(a) == "number" then
    return Vec3.new(a * b.x, a * b.y, a * b.z)
  end
  return Vec3.new(a.x * b, a.y * b, a.z * b)
end

function Vec3.__div(a, b)
  return Vec3.new(a.x / b, a.y / b, a.z / b)
end

function Vec3:dot(other)
  return self.x * other.x + self.y * other.y + self.z * other.z
end

function Vec3:cross(other)
  return Vec3.new(
    self.y * other.z - self.z * other.y,
    self.z * other.x - self.x * other.z,
    self.x * other.y - self.y * other.x
  )
end

function Vec3:length()
  return sqrt(self:dot(self))
end

function Vec3:normalize()
  local len = self:length()
  if len <= 0.000001 then
    return Vec3.new()
  end
  return self / len
end

return Vec3
