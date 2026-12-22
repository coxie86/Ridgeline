# Riverbend terrain tools

The game loads the two checked-in JPEGs directly. No Python installation is needed to play.

## Rebuild the surface after changing the layout

Run from the game directory on Linux with Godot 4.4.1, Python 3, Pillow and NumPy. The layout exporter writes a temporary survey to /tmp/riverbend.json. The rasterizer uses the same road centrelines, lots and vegetation as the 3D scene.

```sh
godot --headless -s ../release-tools/riverbend/layout.gd
python3 ../release-tools/riverbend/bake.py
godot --headless -s city_test.gd
```

## Compare fixed views

Run the following with an active display. It saves the camera views in the Godot user data directory and prints renderer counters. The test uses an empty starting army, no fog and the normal game lighting. Compare the same window size and graphics options.

```sh
godot --rendering-method gl_compatibility --audio-driver Dummy -s ../release-tools/riverbend/views.gd
```

Captured at 1224 × 720 on Mesa llvmpipe. These are individual frame counters, including rendering passes. They do not predict frame rate on a dedicated GPU.

| Camera | 0.51 calls | 0.52 calls | 0.51 primitives | 0.52 primitives |
| --- | ---: | ---: | ---: | ---: |
| Downtown | 1491 | 1183 | 191154 | 303162 |
| Houses | 675 | 529 | 75068 | 108036 |
| River | 474 | 465 | 44518 | 131026 |
| Industry | 2030 | 1550 | 214028 | 321782 |
| Base | 252 | 173 | 28826 | 39322 |

The script also includes ridge, quarry and full-map views for visual review. The last view uses an elevated camera outside the normal zoom range.
