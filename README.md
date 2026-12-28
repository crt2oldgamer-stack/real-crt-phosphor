# Real CRT Phosphor — A Slang Shader for RetroArch

I grew up playing games on a CRT, and I wanted to recreate a particular part of that experience on my current displays: the way RGB phosphor stripes become visible up close, change their apparent width with brightness, and blend together in highlights. CRT photos were an important visual reference throughout the project.

This is my attempt to capture that look, rather than an exact simulation of a particular CRT model. I’m enjoying the result and wanted to share it with other players.

> **Latest: v1.6.1** — a **dot-matched slot mask**: each slot follows the height of the game's own dots, for cleaner text and outlines. New presets `*-slot-dot`, `*-slot-rgb-dot`, `*-slot-svideo-dot` and `*-slot-rf-dot`; everything from v1.6.0 stays the same. [Release notes](https://github.com/crt2oldgamer-stack/real-crt-phosphor/releases)

## What's Inside (v1.6.1)

One download, two folders. Pick the look you like:

| | What it is | Load |
|---|---|---|
| **Aperture grille** | Continuous vertical RGB stripes, like a Trinitron-style tube. Bright colours get wider stripes, dark ones stay thin, highlights melt into glow. | `real-crt-phosphor.slangp`, or presets like `4k-sfc`, `ally-ps1` |
| **Slot mask** (rebuilt in v1.6) | RGB groups cut into short, staggered cells, like most home CRT TVs. Light only from the R, G, B bars, with a dark line between triads. | `real-crt-phosphor-slot.slangp`, or presets ending in `-slot` |
| **Dot-matched slot mask** (new in v1.6.1) | The slot mask with slots as tall as the game's own dots: letters and sprites meet whole slots. | `*-slot-rgb-dot` (sharpest), `*-slot-svideo-dot`, `*-slot-dot` (composite), `*-slot-rf-dot` |
| **One slot preset per connection** (slot mask) | RGB is the sharpest, composite (the default) and RF blend 1-pixel stripes with faint rainbow fringes, like on a TV. Works with every core. | `*-slot-rgb`, `*-slot-svideo`, `*-slot-composite`, `*-slot-rf` |
| **Composite look** (aperture grille, new in v1.6) | The aperture grille as if the console used the yellow AV cable: 1-pixel stripes start to blend, with faint rainbow fringes on edges. | `4k-composite`, `qhd-composite`, `ally-composite` (stronger: `qhd-rf`) |
| **Lite version** (new in v1.5) | The aperture grille look with about 45% less GPU work, for handhelds and weaker GPUs. | folder `real-crt-phosphor-lite`, presets ending in `-lite` |
| **GBA color fix** (bonus) | Tones down the neon colours of GBA games. | `presets/GBA/` |

Presets come in three sizes: `presets/4K/` for 4K monitors, `presets/QHD/` (new in v1.6) for 2560x1440 monitors, and `presets/Ally/` for 1080p handhelds like the ROG Ally.

<img src="docs/images/v160_01_sonic2.png" alt="Sonic 2: no shader / aperture grille / slot mask" />

*Sonic the Hedgehog 2 — the same frame with no shader / aperture grille / v1.6.0 slot mask (composite). The waterfall turns see-through, and Tails is whole again. Bottom row: 4K screen pixels, enlarged 2x. More in [Slot Mask and Connection Looks](#slot-mask-and-connection-looks-v160).*

### Reference & Target Look

This is the kind of picture I was aiming for:

<img width="1280" height="720" alt="01_reference_crt_vs_lcd" src="https://github.com/user-attachments/assets/b4d97c7a-2817-408e-baa3-eb8d3e2913fa" />

*The goal: a close-up photo of a real CRT (left) next to the same art on an LCD (right). Reference image, not my capture — a widely shared image whose original source I couldn’t find. If you know where it came from, please tell me so I can credit it.*

And this is the same scene through **Real CRT Phosphor**:

<img width="1096" height="476" alt="02_sotn_shader_vs_original" src="https://github.com/user-attachments/assets/7d99757f-0380-42e8-83c0-2d5f652a9d69" />

*Castlevania: Symphony of the Night (PS1) — Real CRT Phosphor on the left, original on the right, laid out like the reference above. 4K capture, shown at 1:1 pixels.*

Another example, *Final Fantasy VI*:

<img width="1616" height="900" alt="03_ff6_comparison" src="https://github.com/user-attachments/assets/85de9709-1933-4b80-86d7-54eac0cb77f9" />

*Final Fantasy VI (SNES) — original on the left, Real CRT Phosphor on the right (4K capture, shown at 1:1 pixels).*

---

## The Main Idea: Procedural RGB Emission

The shader constructs its phosphor pattern procedurally. The picture is formed from the contributions of individual red, green, and blue emission stripes, rather than keeping an unfiltered copy of the picture underneath the stripe pattern.

* **Independent Channel Widths:** Each channel controls its own stripe width. Brighter channel values produce wider emission stripes; darker ones stay thin. In an orange area, for example, the red stripe can be wide while the blue stripe stays very narrow.
* **Highlight Blending:** Highlights gradually blend into a softer glow. As brightness increases, the separate stripes merge more, while retaining some of the rhythm of the RGB groups.
* **Normalized Emission:** Emission is normalized as the stripe width changes. The aim is to control the light distribution as well as the visible stripe shape. The final appearance still depends on gamma, settings, and the display.

The slot mask (v1.5) uses the same idea, with each stripe cut into short cells; the Lite version keeps the aperture grille look with fewer passes.

The illustration below shows the idea, using a dark-to-bright ramp and an orange example:

<img width="760" height="560" alt="04_lcd_vs_phosphor" src="https://github.com/user-attachments/assets/6b85cabf-3515-4e63-b0bd-eb0121960c33" />

*Illustration of fixed-width RGB stripes versus the shader’s brightness-dependent emission widths. This illustrates the design idea, not a comparison against every other CRT shader.*

---

## Close-up Comparisons

Here are examples from *Final Fantasy VI*, *Metal Gear Solid*, *Vagrant Story*, and *Persona 2: Innocent Sin*. The original image is on the left and the shader result is on the right. These show how the RGB structure changes the appearance of faces, edges, and text.

<img width="1616" height="590" alt="05_zoom_ff6" src="https://github.com/user-attachments/assets/a4140285-b833-4bae-9026-0b870b291509" />

*Final Fantasy VI (SNES) — original / Real CRT Phosphor. Detail from 4K output, shown at 2x.*

<img width="1616" height="590" alt="06_zoom_mgs_codec" src="https://github.com/user-attachments/assets/53178812-4da5-423d-9405-d08651fdfcc4" />

*Metal Gear Solid (PS1) — original / Real CRT Phosphor. Codec portrait, detail from 4K output, shown at 2x.*

<img width="1616" height="590" alt="07_zoom_vagrant_story" src="https://github.com/user-attachments/assets/51f6f558-2bac-4c7d-a87b-3fa8b3de138e" />

*Vagrant Story (PS1) — original / Real CRT Phosphor. Text detail from 4K output, shown at 2x.*

<img width="1616" height="590" alt="08_zoom_persona2" src="https://github.com/user-attachments/assets/aba58795-90ca-45b9-8ab8-47f1531e1f81" />

*Persona 2: Innocent Sin (PS1) — original / Real CRT Phosphor. Detail from 4K output, shown at 2x.*

A closer view of the phosphor pattern:

<img width="800" height="540" alt="09_phosphor_closeup" src="https://github.com/user-attachments/assets/52bf78be-cb73-4f39-b63b-c8566cb9f4cf" />

*4x close-up: brighter regions have wider emission stripes; darker regions have thinner stripes.*

---

## Slot Mask and Connection Looks (v1.6.0)

Both mask types are included, as two separate shader chains with their own menus:

* **Aperture grille** (continuous vertical RGB stripes): `real-crt-phosphor.slangp` and the system presets (`4k-sfc`, `ally-ps1` ...).
* **Slot mask** (RGB groups cut into short, staggered cells, like most home CRT TVs): `real-crt-phosphor-slot.slangp` and the `*-slot` presets.

The slot mask was rebuilt again in v1.6.0, after many side-by-side tests with photos of a real slot-mask TV:

* Light comes **only from the R, G, B bars**. Nothing is painted under the mask, and no cell is filled with one flat colour.
* A **dark line between triads** marks where one R-G-B group meets the next. The light taken from that 1-pixel line goes back into the bars, so the picture does not get darker. Where both sides are bright, the line is lighter, so white areas stay clean while outlines and dark areas keep it.
* Where one colour leads (skin, leaves, sky) its bar gets wider instead of brighter; bright areas get a soft glass glow over the mask.
* Side and up-down blur spread light into the next slots while the sharp picture stays on top.

The look also depends on how the console was connected to the TV, so the slot presets come **one per connection** instead of one per console. The composite and RF looks were inspired by the NTSC (RF) filter of the bsnes core, but work with every core:

* 1-pixel stripes (waterfalls, dithered shadows) blend into see-through colour.
* Faint rainbow fringes on edges, and moving grain for RF.
* Soft dot edges, while small dark text stays bold and clear.

One preset per connection type: `*-slot-rgb` (sharpest), `*-slot-svideo`, `*-slot-composite` (AV, the default `*-slot`), `*-slot-rf` (softest):

![Street Fighter II: no shader / RGB / S-Video / composite / RF](docs/images/v160_13_cables.png)

4K presets use 5-pixel triads and 8-pixel slots, QHD presets 4 and 6. Ally / 1080p presets use 4.5 and 6, and they skip the side / up-down blur and keep `Internal res` at 0 so they stay as light as the v1.5.0 slot mask on handhelds.

Each comparison below shows the **same frame**: no shader / aperture grille / v1.6.0 slot mask (`4k-slot`, composite), with a close-up underneath (4K screen pixels, enlarged 2x so the mask stays visible in a small preview). Rendered with the v1.6.0 web preview (the same shader code as RetroArch) from RetroArch captures without a shader, 4K output. Composite and RF colours move every frame, so the slot mask pictures blend a few frames, the way your eye does. **Click a picture for full size.**

![Street Fighter II](docs/images/v160_02_sf2.png)
![Teenage Mutant Ninja Turtles](docs/images/v160_03_tmnt.png)
![Mortal Kombat II](docs/images/v160_04_mk2.png)
![NBA Jam Tournament Edition](docs/images/v160_05_nbajam.png)
![Super Mario World](docs/images/v160_06_smw.png)
![Donkey Kong Country](docs/images/v160_07_dkc.png)
![Zelda: A Link to the Past](docs/images/v160_08_zelda3.png)
![Super Mario Bros. 3](docs/images/v160_09_smb3.png)
![Final Fantasy VII](docs/images/v160_10_ff7.png)
![Crash Bandicoot 2](docs/images/v160_11_crash2.png)

### Dot-matched slots (new in v1.6.1)

In the older slot presets the slots have one fixed height, so they cut through the game's pixels at random places. The new presets read how many lines the console draws and make the slots follow the game's own dots. Text and sprite edges meet whole slots.

* The old slot mask looked a little hazy. This one is sharper, and the slots stand out more.
* One preset per connection, for 4K, QHD and Ally / 1080p: `*-slot-rgb-dot` (sharpest), `*-slot-svideo-dot`, `*-slot-dot` (composite), `*-slot-rf-dot` (noisy and soft, like an antenna cable).
* Colors are calmest on RF, then composite, and richest on S-Video and RGB (`Saturation`).
* RF at 1080p: noise and rainbow show less there than at 4K, so `ally-slot-rf-dot` uses stronger values.
* 4K and QHD: cleaner outlines, with less stray red, green and blue around letters. The picture is a little darker (about 3-8% in most tested games); raise `Brightness` if you miss it.
* Ally / 1080p: a finer and more even pattern (4-pixel triads instead of 4.5).
* To compare, set `Slots as tall as the game's own dots` to 0 or 1. It turns itself off when screen curvature is on.
* The older `*-slot` presets are still there, unchanged.

Left v1.6.0, right v1.6.1. Open an image to see it at full size.

![Street Fighter II, 4K, actual size](docs/images/v161_01_guile_4k.png)

![Raiden II, 4K, actual size](docs/images/v161_03_raiden2_4k.png)

![Street Fighter II, 1080p, actual size](docs/images/v161_04_guile_1080p.png)

![Close-up, pixels x3](docs/images/v161_02_closeup.png)

### Composite look on the aperture grille

The same signal code now works with the aperture grille too: load `4k-composite` or `ally-composite`, or raise `RF / composite look: amount` in the menu section `[ RF / COMPOSITE LOOK ]` of any aperture grille preset. It is off (0) in all other presets, so they look the same as before. If text gets too colourful, lower `Rainbow fringes`.

![Sonic 2: no shader / aperture grille / aperture grille with the composite look](docs/images/v160_12_grille_composite.png)

The slot mask is heavier than the aperture grille. On the ROG Ally (1080p, GPU use): PS1 at 3x internal resolution, aperture grille about 35%, slot mask about 47%; SNES, about 18% and 32%.

> **Note for old game presets:** slot presets saved with v1.5.0 settings do not carry over (the slot settings changed), and the system slot presets (`*-sfc-slot`, `*-ps1-slot` ...) are gone. Load a `*-slot` preset again and save it.

---

## Lite Version (v1.5.0)

`real-crt-phosphor-lite` is a lighter version of the aperture grille for handhelds and weaker GPUs. It is a separate folder in the same ZIP; install it next to `real-crt-phosphor`.

* About **45% less shader work** with the same look. ROG Ally (1080p) GPU use: 1x picture 21.9% -> 13.5%, PS1 at 3x 27.3% -> 18.5%.
* Same preset names plus `-lite` (`ally-ps1-lite`, `4k-sfc-lite`, `gba-crt-medium-lite` ...).
* Not included: screen curvature, afterglow, `-upNx` presets, and the new v1.5 slot mask (its `-slot-lite` presets use the older, simpler slot mask).

---

## Full Gameplay Examples (4K)

Before-and-after examples on a 32-inch 4K monitor, uploaded at full 4K capture resolution. Each unfiltered image is followed by its shader-applied version. **Please open them at full size (1:1)** to see the phosphor structure accurately without scaling moiré.

### Final Fantasy VI
<img width="2821" height="2160" alt="11_ff6_battle_before" src="https://github.com/user-attachments/assets/df5fe60a-c154-41fa-a0c4-ac9056a51edb" />
<img width="2821" height="2160" alt="12_ff6_battle_after" src="https://github.com/user-attachments/assets/fc15cb76-3c3f-4cec-acc3-28ac1f6ecb2f" />

### Final Fantasy VII
<img width="2880" height="2160" alt="13_ff7logo_before" src="https://github.com/user-attachments/assets/a19c3131-971b-47b2-a941-075182a08d12" />
<img width="2880" height="2160" alt="14_ff7logo_after" src="https://github.com/user-attachments/assets/eaa6b788-ebb1-46fc-8ad8-a7fd02c093a8" />
<img width="2880" height="2160" alt="15_ff7_before" src="https://github.com/user-attachments/assets/f9b57dc1-71df-460c-9301-6696012181ca" />
<img width="2880" height="2160" alt="16_ff7_after" src="https://github.com/user-attachments/assets/ccaae324-1970-4de0-9172-d5f90b9d2c9b" />

### Metal Gear Solid
<img width="2880" height="2160" alt="17_mgs_before" src="https://github.com/user-attachments/assets/3e2135e8-2007-494c-a11b-9058311303b1" />
<img width="2880" height="2160" alt="18_mgs_after" src="https://github.com/user-attachments/assets/c3e99c7a-d2ea-4de2-bb16-7b96cf5b2674" />


### RayStorm
<img width="2880" height="2160" alt="19_raystorm_before" src="https://github.com/user-attachments/assets/97299aa4-0906-4bdb-80d0-5f44d2af7e59" />
<img width="2880" height="2160" alt="20_raystorm_after" src="https://github.com/user-attachments/assets/419bbe8a-1a8a-4a6c-bc21-dca72249c343" />


### Raiden II (Arcade - Vertical)
Vertical arcade games work too. RetroArch rotates the picture after the shader runs, so the RGB stripes and scanlines turn with the screen, just like a CRT mounted sideways in an arcade cabinet.

<img width="1620" height="2160" alt="21_raiden2_before" src="https://github.com/user-attachments/assets/9befd73d-78fe-4a86-af88-32a46b93af1e" />
<img width="1620" height="2160" alt="22_raiden2_after" src="https://github.com/user-attachments/assets/e65d26e4-0fa9-471b-8f45-d4fdb1ee268d" />

---

## Test Setup and Presets

I’ve tested the shader on a **32-inch 4K monitor**, a **27-inch QHD monitor** and an **ASUS ROG Ally at 1080p**, with games from systems including SNES, PS1, PS2, PSP, and arcade (MAME). **Vulkan** is my recommended RetroArch video driver for trying these presets.

* `presets/4K/`: Presets for 4K displays.
* `presets/QHD/`: Presets for 2560x1440 displays (aperture grille triad 3 px, slot mask triad 4 px). Keep the 4K folder too: some of them build on it.
* `presets/Ally/`: Presets tuned for a 1080p handheld.
* **System presets without `-slot`:** Aperture grille (`*-composite`: with the composite cable look).
* **Presets with `-slot`:** Slot mask (`*-slot-rf`, `-composite`, `-svideo`, `-rgb` for each connection type).
* `real-crt-phosphor-lite/`: Lite version, same preset names plus `-lite`.
* **`-ps2-2d`:** A separate starting point for PS2 2D games.
* `presets/GBA/`: Bonus GBA color presets (see below).

**Tuning Tips:** `Horizontal softness`, `Vertical softness`, and `Phosphor pitch` are useful adjustments for individual games. I also like adding a little convergence error for a slightly imperfect CRT look. Once you find settings you enjoy, save a **Game Preset**.

> **Note:** Please view screenshots at their original size. Resizing can hide the RGB structure or introduce moiré. The effect also needs enough output pixels to resolve the pattern; a small preview may not show it accurately.

> **Two monitors with different Windows scaling?** RetroArch can draw at the wrong size on the second monitor, and Windows then shrinks the picture and blurs the mask. Give both monitors the same scale (for example 150%).

---

## Bonus: GBA Color Fix

Many GBA games use very strong, neon-like colors: the screens of the time were dark, so the art was drawn extra bright. On a modern screen, space looks bright blue and grass looks neon green, which is hard on the eyes. The GBA presets tone these strong colors down so you can play comfortably. It is a comfort color fix, not an exact copy of the real GBA screen.

* Three strengths: **light**, **medium** and **strong** (for games full of neon colors, like Super Robot Wars A). Not sure? Start with **medium**.
* `presets/GBA/gba-light`, `gba-medium`, `gba-strong`: color only, 1 pass, light enough for handhelds.
* `presets/GBA/gba-crt-light`, `gba-crt-medium`, `gba-crt-strong`: color + Real CRT Phosphor (15 passes), with little smear like an LCD (MASK_PITCH 5.5).
* Nothing extra to install. Turn off mGBA's own color correction.

<img src="docs/images/v143_04_gba_bonus_advance_wars.png" alt="Advance Wars: original / light / medium / strong" />

*Advance Wars (GBA, color only): original / light / medium / strong.*

<img src="docs/images/v143_05_gba_bonus_srwa_jp.png" alt="Super Robot Taisen A: original / light / medium / strong" />

*Super Robot Taisen A (GBA, Japanese, color only): original / light / medium / strong. The map grid stays visible.*

---

## Download and Installation

1. [**Download the shader ZIP from GitHub Releases**](https://github.com/crt2oldgamer-stack/real-crt-phosphor/releases)
2. Extract the `real-crt-phosphor` folder (and `real-crt-phosphor-lite` if you want the Lite version) into `RetroArch/shaders/shaders_slang/`.
3. Launch a game, then go to **Quick Menu → Shaders → Load**.
4. Choose a preset from `presets/4K/`, `presets/QHD/` or `presets/Ally/` (for example `4k-slot-rf`, `qhd-sfc` or `ally-ps1`).
5. Save it as a **Core Preset**, or save your game-specific adjustments as a **Game Preset**.

---

## Bonus: PCSX2 through ShaderGlass

After making the RetroArch version, I also tried importing it into **ShaderGlass** and applying it to the standalone PCSX2 emulator. It worked well in my setup and gave me another way to use the same CRT look for PS2 games.

<img width="3840" height="2160" alt="23_ps2_a_before" src="https://github.com/user-attachments/assets/9da878da-a40c-44a0-bc16-918a1e7ab496" />
<img width="3840" height="2160" alt="24_ps2_a_after" src="https://github.com/user-attachments/assets/3fc56578-46bd-48be-852d-a75b85dde47a" />

<img width="3838" height="2158" alt="25_ps2_acecombat5_before" src="https://github.com/user-attachments/assets/e151a2bf-7fa8-493f-ba4c-7f9a2376bc01" />
<img width="3838" height="2158" alt="26_ps2_acecombat5_after" src="https://github.com/user-attachments/assets/14996568-2eec-49fd-82f2-17502891a271" />

**Note on Final Fantasy Pixel Remaster:** It renders on a 320×180 pixel grid, so ShaderGlass’s Pixel Size must be set to `game height ÷ 180` (`x4` at 720p, `x6` at 1080p, `x12` at 4K), and Windows display scaling must be turned off for the capture. With that, the shimmering disappears. The remaining limitation is the UI text: it is drawn at high resolution rather than on the pixel grid, so it gets degraded when the image is reduced to 320×180.

---

## Development Disclosure and Terms

* **Credits & AI Disclosure:** Most of the shader code was written with the assistance of Claude and ChatGPT. I handled the visual direction, CRT reference comparisons, testing, and parameter tuning. AI also helped me prepare this English documentation and translate the explanatory image labels; the game screenshots and shader patterns themselves were preserved.
* **License:** The shader is free for non-commercial use, modification, and redistribution with credit and the included license. Commercial use requires prior permission.

I hope some of you enjoy this look too. If you try it, I’d love to see your results and hear which games and settings work well for you!
