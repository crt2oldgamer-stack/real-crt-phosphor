// Real CRT Phosphor v1.6.0 - slot mask chain only (slot_signal, slot_beam, slot_mask). The aperture grille chain never reads these.
#pragma parameter GK_SP11 " " 0.0 0.0 0.0 1.0
#pragma parameter GK_SX "[ SLOT MASK ]" 0.0 0.0 0.0 1.0
#pragma parameter SX_LEN "    Slot length incl. gap (x triad, snapped to whole px)" 1.67 0.5 4.0 0.05
#pragma parameter SX_GAP "    Gap between slots (x slot)" 0.02 0.0 0.9 0.01
#pragma parameter SX_WIDTH "    Bar width" 1.5 0.5 3.0 0.05
#pragma parameter SX_SIDE "    Bar side softness" 0.3 0.05 1.0 0.05
#pragma parameter SX_DOM "    Wider bar where one colour leads (skin, leaves, sky)" 1.0 0.0 2.0 0.05
#pragma parameter SX_HALO "    Glass glow over the mask" 0.24 0.0 1.0 0.01
#pragma parameter SX_GLOWB "    Glass glow grows where the picture is bright" 0.4 0.0 1.0 0.05
#pragma parameter SX_VLINE "    Dark line between triads: depth (0 = off)" 0.0 0.0 1.0 0.05
#pragma parameter SX_VLINEW "    Dark line between triads: width (px)" 1.0 0.5 3.0 0.25
#pragma parameter SX_VLINEB "    Dark line between triads: lighter on bright (0 = off)" 0.0 0.0 1.0 0.05
#pragma parameter SX_HSPR "    Side blur into the slots beside (in slots, 0 = off)" 0.75 0.0 2.0 0.05
#pragma parameter SX_HKEEP "    Side blur goes around the sharp picture (0 = blurs it)" 0.0 0.0 1.0 0.05
#pragma parameter SX_VSPR "    Up-down blur into slots above/below (in slots, 0 = off)" 0.0 0.0 2.0 0.05
#pragma parameter SX_VKEEP "    Up-down blur goes around the sharp picture (0 = blurs it)" 0.0 0.0 1.0 0.05
#pragma parameter SX_RF "    RF / composite look: amount (0 = off)" 0.0 0.0 1.0 0.05
#pragma parameter SX_RF_RAIN "        Rainbow fringes on edges and fine patterns" 0.5 0.0 2.0 0.05
#pragma parameter SX_RF_SOFT "        Fine detail softened by the decoder" 0.5 0.0 1.0 0.05
#pragma parameter SX_RF_NOISE "        RF grain (moves)" 0.2 0.0 1.0 0.05
#pragma parameter SX_RF_CRAWL "        Dot crawl moves every frame (1 = on)" 1.0 0.0 1.0 1.0
