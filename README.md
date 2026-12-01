# Oldskool Twelve

A PICO-8 demo: twelve classic demoscene effects in one cartridge, synchronised to a
techno soundtrack that builds from ambient to full-on dance, with a thanks and greetings
page at the end. The per-scanline "beam racing" effects are drawn with `tline()`.

1. Sine scroller
2. Raster bars + Kefrens bars
3. 3D starfield
4. Texture-mapped vector cube over a mode-7 floor
5. Plasma
6. Rotozoomer
7. Sine bobs
8. Logo wobbler with water reflection
9. Tunnel
10. Twister
11. Fire
12. Voxel landscape

## Run it

In your browser: **https://smariotti.github.io/oldskool12/play/** (click to start; browsers need a click before sound can play).

In PICO-8: `load oldskool12.p8` then `run`.

Controls: left/right jump between effects (the music jumps with them), Z toggles the CPU meter.

## Files

| Path | What it is |
|---|---|
| `oldskool12.p8` | The cartridge: all effects, sync, transitions and the generated music |
| `tools/build_music.py` | Generates the cart's `__sfx__` and `__music__` sections. Run `python tools/build_music.py` |
| `tools/build_guide.py` | Builds the teaching guide from its template, embedding screenshots captured by the cart's test mode |
| `docs/oldskool12-guide.html` | The teaching guide: history, maths and PICO-8 implementation of every effect. Online at https://smariotti.github.io/oldskool12/ |
| `tools/guide_template.html` | Source for the guide |

The credits names are in the `thanks` and `shouts` lists in the credits tab of the cart.

## Standalone builds

Export Windows, macOS, Linux and Raspberry Pi binaries with:

```
pico8 oldskool12.p8 -export oldskool12.bin
```
