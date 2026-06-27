package = "lua-raytracer"
version = "0.1-1"

source = {
  url = ".",
}

description = {
  summary = "Tiny Lua raymarcher and LuaSocket webserver experiments",
  license = "MIT",
}

dependencies = {
  "lua >= 5.1",
  "luasocket >= 3.1.0",
}

build = {
  type = "builtin",
  modules = {
    ["src.vec3"] = "src/vec3.lua",
    ["src.raymarcher"] = "src/raymarcher.lua",
  },
}
