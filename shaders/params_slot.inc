// Real CRT Phosphor v1.5 draft - slot mask chain only (beam_slot.slang, rgb_slot.slang). The aperture grille chain never reads these.
#pragma parameter GK_SX "[ SLOT MASK ]  (slot presets only)" 0.0 0.0 0.0 1.0
#pragma parameter SX_BEAMRGB "    Each colour's beam height follows its own brightness" 1.0 0.0 1.0 0.05
#pragma parameter SX_LEN "    Slot length incl. gap (x RGB triad, snapped to whole pixels)" 1.0 0.5 4.0 0.05
#pragma parameter SX_GAP "    Gap between slots (x slot)" 0.18 0.0 0.9 0.01
#pragma parameter SX_GROW "    Bright colours close the gap (0 = every slot the same length)" 0.0 0.0 1.0 0.05
#pragma parameter SX_END "    Slot end softness" 0.8 0.05 1.0 0.05
#pragma parameter SX_SIDE "    Bar side softness" 0.6 0.05 1.0 0.05
#pragma parameter SX_WDARK "    Bar width, dark colours" 0.5 0.1 2.0 0.05
#pragma parameter SX_WBRIGHT "    Bar width, bright colours" 1.2 0.3 3.0 0.05
#pragma parameter SX_CLUMP "    Bright clump per slot: amount (bars blend into one cell)" 0.6 0.0 1.0 0.05
#pragma parameter SX_CSTART "    Bright clump: starts at" 0.3 0.0 1.0 0.05
#pragma parameter SX_CEND "    Bright clump: full at" 0.7 0.1 1.5 0.05
#pragma parameter SX_CELLW "    Bright clump width (x RGB triad)" 0.9 0.3 1.0 0.05
#pragma parameter SX_EVEN "    Bright slots glow evenly end to end (no dark rows)" 1.0 0.0 1.0 0.05
#pragma parameter SX_FILL "    Very bright slots fill their own gap: amount" 0.6 0.0 1.0 0.05
#pragma parameter SX_FSTART "    Gap fill: starts at" 0.6 0.0 1.5 0.05
#pragma parameter SX_FEND "    Gap fill: full at" 1.0 0.1 2.0 0.05
