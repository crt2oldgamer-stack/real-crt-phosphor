// Real CRT Phosphor v1.5.0 - slot mask chain only (beam_slot.slang, rgb_slot.slang). The aperture grille chain never reads these.
#pragma parameter GK_SP11 " " 0.0 0.0 0.0 1.0
#pragma parameter GK_SX "[ SLOT MASK ]" 0.0 0.0 0.0 1.0
#pragma parameter SX_BEAMRGB "    Each colour's beam height follows its own brightness" 1.0 0.0 1.0 0.05
#pragma parameter SX_LEN "    Slot length incl. gap (x triad, snapped to whole px)" 1.0 0.5 4.0 0.05
#pragma parameter SX_GAP "    Gap between slots (x slot)" 0.18 0.0 0.9 0.01
#pragma parameter SX_GROW "    Bright colours close the gap (0 = all slots same length)" 0.0 0.0 1.0 0.05
#pragma parameter SX_END "    Slot end softness" 0.8 0.05 1.0 0.05
#pragma parameter SX_SIDE "    Bar side softness" 0.6 0.05 1.0 0.05
#pragma parameter SX_WDARK "    Bar width, dark colours" 0.5 0.1 2.0 0.05
#pragma parameter SX_WBRIGHT "    Bar width, bright colours" 1.2 0.3 3.0 0.05
#pragma parameter SX_CLUMP "    Bright clump per slot: amount (bars blend into one cell)" 0.6 0.0 1.0 0.05
#pragma parameter SX_CSTART "    Bright clump: starts at" 0.3 0.0 1.0 0.05
#pragma parameter SX_CEND "    Bright clump: full at" 0.7 0.1 1.5 0.05
#pragma parameter SX_CELLW "    Bright clump width (x RGB triad)" 0.9 0.3 1.0 0.05
#pragma parameter SX_CVERT "    Bright clump: up/down reach (x amount, 1 = like sideways)" 1.0 1.0 4.0 0.1
#pragma parameter SX_COVD "    Slot cover: amount, dark colours" 0.0 0.0 1.0 0.01
#pragma parameter SX_COVB "    Slot cover: amount, bright colours" 0.0 0.0 1.0 0.01
#pragma parameter SX_SLIDE "    Slot light moves smoothly with the picture (0 = per slot)" 0.0 0.0 1.0 0.05
#pragma parameter SX_LOCK "    Slot length locks to the game's pixel rows (1 = on)" 0.0 0.0 1.0 1.0
#pragma parameter SX_EDGE "    Slots on outlines show only the beam (no whole-slot glow)" 0.0 0.0 1.0 0.05
#pragma parameter SX_TLOCK "    Triads lock to game pixel width (1 nearest, 2 never finer)" 0.0 0.0 2.0 1.0
#pragma parameter SX_RF "    RF / composite look: amount (0 = off)" 0.0 0.0 1.0 0.05
#pragma parameter SX_RF_RAIN "        Rainbow fringes on edges and fine patterns" 0.5 0.0 2.0 0.05
#pragma parameter SX_RF_SOFT "        Fine detail softened by the decoder" 0.5 0.0 1.0 0.05
#pragma parameter SX_RF_NOISE "        RF grain (moves)" 0.2 0.0 1.0 0.05
#pragma parameter SX_RF_CRAWL "        Dot crawl moves every frame (1 = on)" 1.0 0.0 1.0 1.0
#pragma parameter SX_HSHARP "    Pixel edges, horizontal: sharpness (1 = soft ramp)" 1.0 1.0 4.0 0.25
#pragma parameter SX_HGAM "    Pixel edges: blend in TV signal gamma (bolder dark text)" 0.0 0.0 1.0 0.25
#pragma parameter SX_EVEN "    Bright slots glow evenly end to end (no dark rows)" 1.0 0.0 1.0 0.05
#pragma parameter SX_FILL "    Very bright slots fill their own gap: amount" 0.6 0.0 1.0 0.05
#pragma parameter SX_FSTART "    Gap fill: starts at" 0.6 0.0 1.5 0.05
#pragma parameter SX_FEND "    Gap fill: full at" 1.0 0.1 2.0 0.05
#pragma parameter SX_HALO "    Glass glow over the mask (fills gaps, 0 = off)" 0.0 0.0 1.0 0.01
#pragma parameter SX_HALO_R "    Glass glow reach (in slots, 1 = next slot)" 1.0 0.5 2.0 0.25
