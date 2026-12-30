# VAZ-2114 Drive Test

A small Godot 4 browser-driving prototype. The car is generated from simple 3D primitives at runtime; it is **not** a dimensionally accurate VAZ-2114 model and does not include a downloaded third-party mesh.

## Run locally
1. Install Godot **4.4.1**.
2. Open this folder as a Godot project.
3. Run the main scene.

## Controls
- W / Up: accelerate
- S / Down: reverse
- A / D or arrow keys: steer
- Space: brake
- C: switch camera
- R: reset car
- On touch screens: on-screen steering, throttle and brake buttons.

## Browser build
The repository includes `scripts/build_web.sh`. It downloads the official Godot 4.4.1 Linux editor and matching export templates, then exports the project to `public/`. It does not use GitHub Actions.

For a local Linux build:
```bash
bash scripts/build_web.sh
```

The same command can be used as the Render Static Site build command, with `public` as the publish directory. The first build needs network access to download Godot and its export templates.

## Scope and limitations
This is an early handling/UI prototype with arcade-like movement and a procedural placeholder car. It has not yet been validated in the Godot editor or on a mobile browser. A licensed VAZ-2114 3D model can be integrated later after its file, license and technical suitability are checked.
