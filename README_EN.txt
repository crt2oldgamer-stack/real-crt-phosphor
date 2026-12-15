Real CRT Phosphor v1.5.0 — CRT shader for RetroArch (slang)
by gunkun (concept, direction, testing, tuning)
AI-generated work: most of the code was written by AI (Claude, ChatGPT). See LICENSE.txt

The picture is emitted ONLY by R, G, B phosphor stripes (no base image under a mask).
Stripes of bright colors get wider, dark ones thinner; very bright areas melt into glow;
total light is preserved so widening never dims or muddies the image.

Install: copy the real-crt-phosphor folder into RetroArch/shaders/shaders_slang/,
load real-crt-phosphor.slangp (aperture grille) or real-crt-phosphor-slot.slangp (slot mask),
or a tuned preset from presets/4K or presets/Ally.
Per-game tweaks: adjust parameters, then Save Game Preset.
Preset structure: system presets (4k-sfc, ally-ps1 ...) only inherit from 4k-base / ally-base.
To change all 4K presets edit 4k-base; to change one system edit only that file.
Note: renaming a preset file in Explorer breaks the presets that #reference it. To make a new system
preset, Load the base file first, adjust, then save it from RetroArch.
Tip: view screenshots at 100% — downscaling destroys the stripe pattern.

FAQ
  Q. Are you basing this on a real CRT?
     No, I don't own a CRT. Accurate simulations of specific sets already exist (CRT-Royale and others do it very well).
     Real CRT Phosphor was written from scratch (it doesn't reuse an existing shader) and is tuned for playing games,
     based on my memories of CRTs back in the day. I used close-up photos and videos of real tubes as references, but when
     accuracy and readability clash I choose what looks good and stays readable in-game
     (e.g. the slot mask was tuned so Front Mission's small menu text stays clear).
     The code was written with AI (Claude); I handled the direction, testing and tuning.
  Q. What TVL is this, roughly?
     There is no fixed TVL setting; the phosphor pitch follows your output resolution.
     4K presets: about 640 RGB triads across a 4:3 picture (pitch 4.5 px). Ally / 1080p presets: about 480 (pitch 3 px).
     Roughly the 500-600 TVL class. A bigger RGB triad pitch (MASK_PITCH) gives a coarser, lower-TVL look.

Bonus: GBA color fix (GBA Comfort Color) - presets/GBA/
  Many GBA games use very strong, neon-like colors. On a modern screen space looks bright blue and
  greens look neon, which is hard on the eyes. The GBA bonus presets tone them down for comfortable play.
  - Three strengths: LIGHT / MEDIUM (not sure? use this) / STRONG (games full of neon colors, e.g. Super Robot Wars A)
  - Color only (1 pass, for handhelds): presets/GBA/gba-light, gba-medium, gba-strong.slangp
  - Color + CRT (15 passes): presets/GBA/gba-crt-light, gba-crt-medium, gba-crt-strong.slangp
  - Nothing extra to install: it is inside the real-crt-phosphor folder. See presets/GBA/README_EN.txt

v1.5.0: a new slot mask, RF / composite looks, and a Lite version
  1) The slot mask is rebuilt from scratch (real-crt-phosphor-slot.slangp, the *-slot presets)
  - Made for readable text: light spreading is kept low, and the slot pattern softens the pixel edges instead.
  - Bright colours close the slot gaps and glow as one cell; dark colours stay thin bars.
  - The menu is split: aperture grille presets show only grille settings, slot presets only slot settings.
    (The old "Mask type" setting is gone. A game preset you saved with Mask type 1 now shows the aperture
     grille: load a *-slot preset again and save it.)
  2) RF / composite look (slot presets only, inspired by bsnes' NTSC (RF) filter)
  - One preset per connection: *-slot-rf / *-slot-composite (AV) / *-slot-svideo / *-slot-rgb
  - RF and composite: 1-pixel stripes (waterfalls, dithered shadows) blend into see-through colour,
    faint rainbow fringes on edges, moving grain.
  - Pixel edges: soft dot edges, but small dark text stays bold and clear (Pixel edges: blend in TV signal gamma).
  - The slot mask is heavier than the aperture grille (ROG Ally, FF7 at 3x: grille about 34%, slot RF about 47% GPU).
  3) Lite version (folder real-crt-phosphor-lite, install it next to this one)
  - Same look as the aperture grille, about 45% less shader work (ROG Ally 1x 21.9% -> 13.5%, PS1 3x 27.3% -> 18.5%).
  - Same preset names plus -lite. No curvature, afterglow, upNx or new slot mask. See real-crt-phosphor-lite/README_EN.txt
  4) Also included (prepared as v1.4.4, see below)
  - Lighter 3x/4x upscales, and PSP looks the same at every internal resolution
  - Fix: with SwanStation at 3x, a thin line of a wider screen (e.g. the FF7 status screen) could stay at the right edge
  - New 4k-ps2-2d values; the GBA color shader now compiles with D3D11/D3D12 too

Presets: aperture grille = *-base, *-sfc, *-ps1, *-ps2, *-psp, *-ps2-2d, *-upNx.
         slot mask = *-slot (4K slot length 3.0, Ally 1.8), *-sfc-slot (big SNES text), *-ps1/ps2/psp-slot,
         *-slot-rf / -composite / -svideo / -rgb (RF is the softest, RGB the sharpest).
Tip: if the bsnes core option NTSC filter (RF ...) is on, it stacks with the shader's RF look: turn it off.

v1.4.4: lighter 3x/4x upscales, and PSP looks the same at every internal resolution
  1) 3x and 4x upscaled pictures are lighter on the GPU, automatically (same picture)
  With the emulator at 3x or 4x internal resolution, the normal presets (4k-ps1, ally-ps1 ...) used to run
  the first passes at the full upscaled size. At 3x that is the same value computed 9 times (every 3x3 block).
  Now it is computed once.
  - ROG Ally (1080p, 60 fps) GPU use: 3x 33% -> 28%, 4x 39% -> 30% (ally-ps1 at 3x: 34% -> 27.5%)
  - 4K PC (RTX 3080) frame time: 3x 0.66 ms -> 0.52 ms, 4x 0.87 ms -> 0.71 ms
  - The picture is the same as v1.4.3 (screenshot compare: max difference 1/255, not visible).
  - 1x/2x pictures and the upNx presets never had this waste, so they are unchanged.
  - The upNx presets are still a bit lighter and have shorter hitches on resolution changes: still recommended for 3D games.
  - No preset changes needed: just overwrite the folder.
  - Checked on PC (RTX 3080) with Vulkan, glcore, D3D11 and D3D12 (same picture as v1.4.3), and on the ROG Ally with its usual settings.
  2) PSP: the same look at every internal resolution (1x-4x), the sharp look 2x had
     Before, each resolution was handled differently: only 2x (960x544) was sharp, 1x/3x/4x looked soft.
     - 1x (480x272) was treated as a "wide mode" like SNES 512, so it was the softest.
     - PPSSPP outputs 4x as 1920x1080 (not 1088), which was read as 5x: 216 scanlines instead of 270.
     - Now a picture whose width is a multiple of 480 and height the same multiple of 272 or 270 is read as PSP,
       and the blur sizes match 2x at every resolution.
     - Other systems are unchanged, except a 1920x1080 input (e.g. a ShaderGlass full-HD capture), which is read the
       same way now: 270 scanlines instead of 216, a little sharper.
     - Tip: set the PPSSPP core option Texture Filtering to Nearest instead of Auto; pixels get less smeared.

v1.4.3: fixes + GBA bonus
  1) High-resolution pictures are sharp again (PS2, PS1 640x480, ShaderGlass captures).
     v1.4.1 made every picture wider than 320 px as soft as a 256 picture. That was right for SNES 512 modes
     (a 256 picture drawn twice as wide), but real hi-res pictures like PS2 640x448 became so soft that text
     was hard to read. Now only pictures up to 288 lines (240p class) and 321-599 px wide (SNES 512, PS1 368-512)
     use the v1.4.1 behaviour; bigger pictures (480-line, 600+ px wide, small ShaderGlass window captures like
     400x300) use the v1.4 filter again.
     - Up to 320 wide: same as v1.4 and v1.4.1.  SNES 512 (e.g. Seiken Densetsu 3 dialog boxes): same as v1.4.1.
     - PS2, PS1 640x480 / 368x480 menus, ShaderGlass captures: pixel-identical to v1.4.
     Thanks to the Reddit user who reported it (PCSX2 + ShaderGlass on a ROG Ally).
  2) PSP at 4x internal resolution (1088 lines) now gets the right number of scanlines (272, was 218).
     Heights that are an exact multiple of 272 (1088, 1360, 1632) are read as PSP lines. PSP 1x-3x: unchanged.
  3) Bonus: GBA color presets (see above).

v1.4.1: fix - the picture no longer turns sharper or shifts right when a game switches to a wider mode.
  Some games change the screen width while you play. Seiken Densetsu 3 (SNES), for example, switches
  from 256 to 512 pixels wide whenever a dialog box opens. Before, the glow and the horizontal softness
  were measured in game pixels and capped, so in the 512 mode they shrank to about 60 % on screen:
  the picture suddenly looked sharper and the glow seemed to disappear. The smear to the right was also
  built on the game-pixel grid, so it came out a little longer on the finer 512 grid and the picture
  seemed to jump right.
  Now:
  - The glow keeps the same size on screen whatever the input width.
  - In wide modes (over 320) the signal filter (softness, colour bleed, smear to the right) is the 256
    filter stretched to the wider grid, so it has the same size and position on screen as in the 256 picture.
  On a real CRT all of this comes from the glass and the analog signal, so it doesn't change with the
  game's resolution either.
  - Games up to 320 wide (most SNES, Mega Drive, arcade, PS1 games): pixel-identical to v1.4.
  - Wider screens (PS1 368/384/512/640, SNES 512): softer, close to the 256 picture.
  - Text in 512-wide screens gets softer, like the rest of the picture, but stays readable.
  - Very fine details (1-2 px) can't match the 256 picture exactly, because the 256 and 512 pixel
    grids don't line up; the difference stays within a few percent (tested at 4K and on the ROG Ally).
  Just overwrite the folder; your presets and game presets keep working.

v1.4: upscale presets for 3D games (lighter, same picture).
  Use them when the emulator renders at 2x, 3x or 4x internal resolution (PS1, PSP, N64, PS2...).
  - presets/4K/4k-up2x, 4k-up3x, 4k-up4x: for 4K monitors
  - presets/Ally/ally-up2x, ally-up3x, ally-up4x: for the ROG Ally and 1080p
    e.g. PS1 at 2x on a ROG Ally -> presets/Ally/ally-up2x.slangp
  - For a system-specific look (ps1, psp...), tune it in the web preview and save as "upscale".
  - (The real-crt-phosphor-up2x / up3x / up4x.slangp files are the chains these presets point to.)
  The first pass averages N x N and shrinks the picture back to its original size, so the rest of
  the shader and its buffers are as light as at 1x. Fewer frame drops at 3x/4x, and much shorter
  hitches (audio crackle) when a game switches resolution, e.g. entering a battle.
  The result is pixel-identical to the 1x picture. 2D systems: keep using the normal presets.
  Suggested for 3D games: 2x internal resolution + up2x. On handhelds like the ROG Ally, the emulator
  itself uses most of the GPU from 3x on, so frames may drop there.
  Save it as a Game Preset for the games you upscale, so it never lands on a 1x game. The internal resolution and the preset
  must match (3x picture -> up3x). In the web preview, Save .slangp picks the upscale chain for 3x/4x.

v1.3: new optional screen curvature, off by default.
  Menu: [ SCREEN CURVATURE ] at the bottom.
  - Tube curvature: 0 = flat (default). 0.05 subtle / 0.15 normal / 0.3 strong
  - Rounded corners, Edge darkening: only with curvature on
  - Mask follows curvature: 1 = the RGB stripes bend too (default 0). Closer to a real tube,
    but shows moire at 1080p; much less at 4K
  The picture is bent BEFORE the scanlines and RGB stripes are drawn, so there is none of the moire
  you get from appending a separate curvature shader. By default the RGB stripes stay straight on the screen;
  the picture and scanlines curve. Curvature 0 gives exactly the v1.2 picture.
  With the slot mask, Slot lock can drift slightly from the scanlines at strong curvature.

v1.2: new optional phosphor afterglow (motion trail), off by default.
  Menu: [ PHOSPHOR AFTERGLOW ] at the bottom.
  - Afterglow strength: 0 = off
  - Afterglow time: ms until the trail LOOKS 10 % as bright (default 20). Longer = longer trail
  - Red lasts longer: how many times longer red phosphor glows (default 1.2). Larger = redder trail
  Suggested: strength 0.4, time 20, red 1.2 (close to a real CRT: a faint reddish smear)
             strength 0.8, time 200, red 2 (the exaggerated trail some of us remember)
  A still picture is not changed at all; only where something moved away keeps a fading glow,
  always dimmer than the original. Computed at game resolution, so it costs almost nothing.
  Times assume 60 fps. Real consumer CRT phosphors fade much faster; this is a taste setting.
  The web preview shows a still image, so tune it in RetroArch while things move.

v1.1.1: speed-up for phone and tablet GPUs, same picture.
  - Gamma decoding (pow) moved from the screen-size pass to the game-resolution pass:
    32 pow() per screen pixel -> 0 (the Signal pass now keeps linear light in a float buffer).
  - Highlight melt blobs use one exp plus a correction term instead of two erfc (blobs >= 1.2 px).
  - About 1/4 of the special-function work (pow, exp...) left in the screen-size passes.
  - Difference from v1.1: at most 2/255 per pixel (not visible).
  Existing presets and game presets keep working: just overwrite the folder.

v1.1: new "Mask type" parameter — 0 Aperture Grille (default), 1 Slot Mask. (Replaced in v1.5.0 by the separate slot chain.)
Recommended pitch: Grille 4.5, Slot 3 (larger slot pitch makes the slot gaps look harsh).
presets/4K/4k-ps2-2d: values tuned by gunkun for PS2 2D games (soft sprite edges, normal pitch 4.5).
presets/Ally/ally-ps2-2d: pitch 1.5 acts as a fine colour blend that smooths 2D sprite edges.

Terms: free for non-commercial use, modification and redistribution with credit; commercial use needs permission.
No warranty. Files from unofficial sources may be altered - see LICENSE.txt.
