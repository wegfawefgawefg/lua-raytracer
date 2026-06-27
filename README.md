# Lua Raytracer

Lua port of `~/Coding/Graphics/python-raytracer` and `~/Coding/Graphics/ruby-raytracer`.

This keeps the fair object-style hot path: `src/vec3.lua` is a metatable-backed `Vec3` with operator overloads, and `src/raymarcher.lua` uses it throughout the renderer. The live viewer uses LÖVE, while the benchmark runs as plain Lua so it can be tested with both Lua 5.4 and LuaJIT.

## Run Live

```bash
love .
```

Useful knobs:

```bash
WIDTH=64 HEIGHT=64 SCALE=10 FPS=60 love .
WIDTH=96 HEIGHT=96 SCALE=8 FPS=60 love .
```

## Benchmark

Render-only benchmark without a window:

```bash
lua bin/bench.lua
luajit bin/bench.lua
FRAMES=60 WIDTH=64 HEIGHT=64 luajit bin/bench.lua
```

On this machine at `64x64`, the current fair object/operator version measured:

```text
Lua 5.4 object Vec3:  5.49 fps render-only
LuaJIT object Vec3:  26.53 fps render-only
Python object Vec3:   2.81 fps render-only
Ruby object Vec3:     2.78 fps render-only
```

## Render A Still

```bash
lua bin/render_ppm.lua
luajit bin/render_ppm.lua
WIDTH=320 HEIGHT=180 OUTPUT=big.ppm luajit bin/render_ppm.lua
```

## Tiny Web Server

Lua webdev is real, but the common production shape is usually OpenResty/Nginx Lua, Kong plugins, Tarantool, or small embedded services. This repo has a tiny LuaSocket server as the small-service version:

```bash
eval "$(luarocks --lua-version=5.4 path)"
lua hereserver.lua
```

Then open:

```text
http://127.0.0.1:8080/
http://127.0.0.1:8080/health
http://127.0.0.1:8080/echo?name=vega
http://127.0.0.1:8080/color?x=32&y=32&t=0
```

Useful knobs:

```bash
HOST=0.0.0.0 PORT=9000 lua hereserver.lua
```

The dependency is LuaSocket. It is listed in `lua-raytracer-0.1-1.rockspec` and can be installed with:

```bash
luarocks --lua-version=5.4 --local install luasocket
```

## Notes

- `src/vec3.lua` is the operator-overloaded vector class.
- `src/raymarcher.lua` mirrors the Ruby/Python scene: orbit camera, centered reflective wobbly sphere, small colored spheres, checkered floor, sky reflection, basic lighting, and soft shadow.
- `love .` uses LÖVE 11.5, which runs on LuaJIT internally. Use `bin/bench.lua` for Lua 5.4 vs LuaJIT timing.
