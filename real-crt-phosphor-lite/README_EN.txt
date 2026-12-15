Real CRT Phosphor Lite v1.5.0 - a lighter version for handhelds and weaker GPUs
by gunkun. AI-generated work: most of the code was written by AI (Claude, ChatGPT). See LICENSE.txt.

Same look as Real CRT Phosphor (aperture grille), with about 45% less shader work on the GPU.
  ROG Ally (1080p) GPU use: 1x picture 21.9% -> 13.5%, PS1 at 3x 27.3% -> 18.5%.
  In side-by-side screenshots the picture looks the same (brightness within 3%).

Install: copy this real-crt-phosphor-lite folder into RetroArch/shaders/shaders_slang/ (next to real-crt-phosphor).
Load: Quick Menu > Shaders > Load > real-crt-phosphor-lite/presets/
  Every preset has the same name as in the full version, plus "-lite":
  presets/4K/    4k-base-lite, 4k-sfc-lite, 4k-ps1-lite, 4k-psp-lite, 4k-ps2-lite, 4k-ps2-2d-lite (+ -slot-lite)
  presets/Ally/  ally-base-lite, ally-sfc-lite, ally-ps1-lite, ally-psp-lite, ally-ps2-lite, ally-ps2-2d-lite (+ -slot-lite)
  presets/GBA/   gba-light/medium/strong-lite = color only, gba-crt-light/medium/strong-lite = color + Lite CRT

Not in the Lite version:
  - screen curvature and phosphor afterglow
  - up2x / up3x / up4x presets (2x-4x internal resolution is still handled automatically)
  - the new v1.5 slot mask (with RF / composite looks). The -slot-lite presets use the older, simpler slot mask.
