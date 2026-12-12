// Real CRT Phosphor v1.5 draft - slot mask pass only (rgb_slot.slang). The aperture grille pass never reads these.
#pragma parameter GK_SX "[ SLOT MASK ]  (slot presets only)" 0.0 0.0 0.0 1.0
#pragma parameter SX_LOCK "    Slots follow scanlines: 0 off / 1 on" 1.0 0.0 1.0 1.0
#pragma parameter SX_LINES "    Slot height in scanlines (when following)" 1.0 1.0 4.0 1.0
#pragma parameter SX_HEIGHT "    Slot height, free mode (x RGB triad)" 1.3 0.75 4.0 0.05
#pragma parameter SX_ROWS "    Slot length in screen rows (0 = auto, odd)" 0.0 0.0 15.0 1.0
#pragma parameter SX_GAP "    Gap between slots (dark colors, x slot)" 0.15 0.0 0.5 0.01
#pragma parameter SX_GAPPX "    Gap in screen rows, dark colors (0 = use the fraction above)" 0.0 0.0 3.0 0.05
#pragma parameter SX_BLEED "    Bright slots glow into the gap (same colour, up/down only)" 0.0 0.0 1.0 0.05
#pragma parameter SX_GROW "    Bright slots grow into the gap from" 0.8 0.0 1.0 0.05
#pragma parameter SX_BEAM "    Scanline shape inside each slot (0 = evenly lit, 1 = beam profile)" 0.0 0.0 1.0 0.05
#pragma parameter SX_SCAN "    Slots sit on the scanlines (ends between beams, length = scanlines above)" 0.0 0.0 1.0 1.0
