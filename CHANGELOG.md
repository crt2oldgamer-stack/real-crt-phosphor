# Changelog

## v1.5.0 (2026-12-15)
- **New slot mask**, rebuilt from scratch, as its own chain `real-crt-phosphor-slot.slangp` (passes 1, 10, 11 differ).
  Made for readable text: low light spreading, the slot pattern softens pixel edges. Bright colours close the slot gaps
  and glow as one cell, dark colours stay thin bars. Presets `*-slot` (4K slot length 3.0, Ally 1.8), `*-sfc-slot`
  (covers big SNES text strokes), `*-ps1/ps2/psp-slot`.
- **RF / composite look** (slot chain only, inspired by bsnes' NTSC (RF) filter): new pass `dither_slot.slang` encodes
  and decodes a composite signal, so 1-pixel stripes blend, with rainbow fringes, grain and dot crawl. Pixel-edge
  sharpness and "TV signal gamma" blending keep small dark text bold. Presets `*-slot-rf`, `-composite`, `-svideo`, `-rgb`.
- **Menus split**: grille-only settings ([ APERTURE GRILLE ]) appear only in grille presets, slot settings ([ SLOT MASK ])
  only in slot presets. The old `Mask type` / `Slot ...` settings are removed; game presets saved with Mask type 1 now
  show the aperture grille.
- **Lite version** `real-crt-phosphor-lite` (separate folder in the ZIP): same aperture-grille look with about 45% less
  shader work (ROG Ally 1x 21.9 -> 13.5%, PS1 3x 27.3 -> 18.5%). Same preset names plus `-lite`. No curvature,
  afterglow, upNx or new slot mask.
- Also included below (prepared as v1.4.4, never released on its own).

### Prepared as v1.4.4 (2026-11-15), released in v1.5.0
- **3x / 4x upscaled pictures are lighter on the GPU, automatically, with the same picture.** With the normal presets
  (no `-upNx`), the first passes used to run at the full upscaled size although every N x N block held the same value.
  Now the averaged picture is kept in a 1/N corner of each buffer and only that corner is drawn.
  ROG Ally 1080p (GPU use at 60 fps): 3x 33% -> 28%, 4x 39% -> 30%. 4K PC: 3x 0.66 -> 0.52 ms, 4x 0.87 -> 0.71 ms.
  Screenshots match v1.4.3 (max difference 1/255). 1x/2x and the `-upNx` presets: unchanged.
- **PSP looks the same at every internal resolution** (the sharp look 2x had). 1x (480x272) was softened as a "wide mode",
  and PPSSPP's 4x picture (1920x1080, not 1088) was read as 5x with 216 scanlines. Pictures 480n wide and 272n / 270n high
  are now read as PSP. Side effect: any 1920x1080 input (e.g. ShaderGlass full HD) gets 270 scanlines instead of 216.
- `4k-ps2-2d` has new values tuned by gunkun (soft sprite edges, normal pitch 4.5). `ally-ps2-2d` is unchanged.
- GBA bonus: `gba-comfort-color.slang` now compiles with the D3D11/D3D12 drivers too (same picture).
- Fix for the 3x/4x speed-up: with SwanStation, after a wider screen (e.g. the FF7 status screen) a thin line of that
  old screen could stay at the right edge. The corner buffers are now drawn the standard way (same picture, same speed).

## v1.4.3 (2026-11-14)
- **High-res pictures are sharp again** (PS2, PS1 640x480, ShaderGlass captures). v1.4.1 made every picture
  wider than 320 px as soft as a 256 picture. Now only pictures up to 288 lines and 321-599 px wide
  (SNES 512, PS1 368-512) keep the v1.4.1 behaviour; everything bigger, including small ShaderGlass window
  captures, uses the v1.4 filter again (pixel-identical to v1.4). Reported on Reddit (PCSX2 + ShaderGlass, ROG Ally).
- **PSP at 4x internal resolution** (1088 lines): 272 scanlines again (was read as 5x and drawn with 218).
- **Bonus: GBA color fix** (`presets/GBA/`, `shaders/gba-comfort-color.slang`): tones down the neon colors of
  GBA games. Light / medium / strong, color only (1 pass) or with Real CRT Phosphor (15 passes).

## v1.4.1 (2026-11-12)
- The picture no longer turns sharper or shifts right when a game switches to a wider mode
  (e.g. Seiken Densetsu 3 dialog boxes, SNES 256 -> 512). Glow keeps its size on screen; wide modes use the
  256 signal filter stretched to the wider grid.

## v1.4 (2026-11-06)
- Upscale presets for 3D games (`-up2x / -up3x / -up4x` in `presets/4K` and `presets/Ally`): the first pass
  averages N x N back to the original size, so the rest of the shader is as light as at 1x. Same picture.

## v1.3
- Optional screen curvature (off by default), bent before the scanlines and stripes are drawn.

## v1.2 (2026-11-05)
- Optional phosphor afterglow (motion trail), off by default.

## v1.1.1 (2026-11-04)
- Faster on phone and tablet GPUs (gamma decoding moved to the game-resolution pass), same picture.

## v1.1 (2026-10-27)
- **Slot Mask** added (`Mask type: 0 Grille / 1 Slot`).
  - Slots follow the scanlines (no beating between the two rhythms), straight slot sides,
    gap depth control so the slot pattern does not read as dithering.
  - New parameters: Slot follows scanlines, Slot height in scanlines, Slot vertical pitch adjust,
    Slot straight sides, Slot gap depth (plus gap fraction / edge softness / highlight fill).
- Faster: post-blur weights computed once per vertex instead of per pixel.
- Presets: Aperture Grille pitch 4.5 for 4K and ROG Ally, `-slot` presets (pitch 3), `-ps2-2d` (pitch 1.5).
- Cleaner parameter menu: section headers and indented items.
- Terms of use and AI-generated work notice added (LICENSE.txt / LICENSE_KR.txt).

## v1.0 (2026-10-27)
- First public release (formerly the private "gunkun-rgb" shader).
- Light comes only from R, G, B phosphor stripes; stripe width follows brightness;
  highlights melt into glow; total light preserved.
- Presets for 32" 4K monitor and ROG Ally (SFC, PS1, PS2, PSP).
