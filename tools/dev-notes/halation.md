# Halation (bright-cluster glow): design note

Status: mockup approved visually, not implemented. Needs real-hardware
(RetroArch) testing before it ships. Optional, default OFF.
Grille / slot mask code must not change.

## What it is
A wide glow (glass halation) that appears only around clusters of
near-white pixels, e.g. the MGS codec frequency digits. It is not a
full-screen blur veil: that version looked muddy and hurt game readability.

## Algorithm (from the approved mockup: "screen blend, linear light")
All values are in linear light (gamma 2.2 decode), on the final shaded frame.

1. Downsample the frame by 1/32 (box average). A cluster is measured over
   about 3 source pixels, so a single thin text stroke does not trigger it.
2. Bright mask: luminance y = dot(rgb, (0.2126, 0.7152, 0.0722)).
   m = smoothstep(T0, T1, y). Luminance is used, not max channel, so
   saturated blue windows (FF6) and strong reds/greens stay excluded.
3. src = rgb * m, so the glow keeps the source colour.
4. Gaussian blur with sigma = SIGMA * screen height.
5. Upsample bilinear: G = clamp(K * blur, 0, 1).
6. Screen blend in linear light: out = 1 - (1 - L) * (1 - G).
   Bright areas gain almost nothing, so nothing gets "painted white".
   Blacks stay black away from bright clusters.
7. Re-encode to gamma.

The display-space (Photoshop-style) screen blend was also tried. It spreads
further and fogs dark areas more, so it was rejected for gameplay.

## Mockup values
| param | value | meaning |
|-------|-------|---------|
| HALO_K | 0.35 | strength (0 = off) |
| HALO_SIGMA | 0.04 | blur radius as a fraction of screen height |
| HALO_T0 | 0.40 | luminance where the mask starts (linear) |
| HALO_T1 | 0.65 | luminance where the mask is full (linear) |

## Implementation sketch (slang)
- Add 2 small passes near the end of the chain:
  - a bright-mask + downsample pass (scale ~1/8 to 1/16 viewport, float framebuffer)
  - a separable blur (H then V, or a couple of mip-style downsample/upsample steps)
- Composite in `post_v` before or after the knee. Screen blend needs no extra
  knee, because it cannot exceed 1. Composite AFTER the knee to keep the
  current look identical when HALO_K = 0.
- Mind the screen edges: the mockup showed a slight glow lift at the FF6
  bottom edge (edge-clamp padding). Use zero padding / border-black sampling.
- The params go in both params_grille.inc and params_slot.inc (+ ubo_*.inc),
  and in Lite if wanted. Default HALO_K = 0.

## Test games
- FF6: blue windows must not glow; white frame lines only very slightly.
- Mortal Kombat II: should barely change.
- MGS codec: visible glow around the digits and portraits; black stays black.
