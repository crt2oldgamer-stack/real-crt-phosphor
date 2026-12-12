// Real CRT Phosphor v1.5 draft - slot mask chain only (beam_slot.slang, rgb_slot.slang). The aperture grille chain never reads these.
#pragma parameter GK_SX "[ SLOT MASK ]  (slot presets only)" 0.0 0.0 0.0 1.0
#pragma parameter SX_BEAMRGB "    Each colour's beam height follows its own brightness" 1.0 0.0 1.0 0.05
#pragma parameter SX_LEN "    Slot length incl. gap (x RGB triad)" 1.0 0.5 4.0 0.05
#pragma parameter SX_GAP "    Gap between slots, dark colours (x slot)" 0.3 0.0 0.9 0.01
#pragma parameter SX_GROW "    Bright colours close the gap (slot grows longer)" 0.6 0.0 1.0 0.05
#pragma parameter SX_END "    Slot end softness" 0.8 0.05 1.0 0.05
#pragma parameter SX_SIDE "    Bar side softness" 0.6 0.05 1.0 0.05
#pragma parameter SX_WDARK "    Bar width, dark colours" 0.5 0.1 2.0 0.05
#pragma parameter SX_WBRIGHT "    Bar width, bright colours" 1.2 0.3 3.0 0.05
