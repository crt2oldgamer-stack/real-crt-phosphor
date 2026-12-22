// Real CRT Phosphor v1.6.0 (aperture grille only: rgb.slang, dither.slang) - AI-assisted (Claude / ChatGPT), by gunkun. Non-commercial use free. See LICENSE.txt
#pragma parameter GK_SP8 " " 0.0 0.0 0.0 1.0
#pragma parameter GK_GR "[ APERTURE GRILLE ]" 0.0 0.0 0.0 1.0
#pragma parameter ST_DARK "    Stripe width, dark colors" 0.45 0.1 2.0 0.05
#pragma parameter ST_BRIGHT "    Stripe width, bright colors" 2.2 0.5 5.0 0.05
#pragma parameter ST_EDGE "    Stripe edge softness" 0.7 0.05 1.0 0.05
#pragma parameter MELT_START "    Highlights melt: starts at" 0.3 0.0 1.0 0.05
#pragma parameter MELT_END "    Highlights melt: full at" 0.7 0.1 1.5 0.05
#pragma parameter MELT_DARK "    Melt amount, dark" 0.03 0.0 1.0 0.01
#pragma parameter MELT_BRIGHT "    Melt amount, bright" 0.6 0.0 1.0 0.05
#pragma parameter MELT_BLOB "    Melt glow size per triad" 0.38 0.15 1.0 0.01
#pragma parameter GK_SP12 " " 0.0 0.0 0.0 1.0
#pragma parameter GK_RF "[ RF / COMPOSITE LOOK ]" 0.0 0.0 0.0 1.0
#pragma parameter SX_RF "    RF / composite look: amount (0 = off)" 0.0 0.0 1.0 0.05
#pragma parameter SX_RF_RAIN "        Rainbow fringes on edges and fine patterns" 0.5 0.0 2.0 0.05
#pragma parameter SX_RF_SOFT "        Fine detail softened by the decoder" 0.5 0.0 1.0 0.05
#pragma parameter SX_RF_NOISE "        RF grain (moves)" 0.2 0.0 1.0 0.05
#pragma parameter SX_RF_CRAWL "        Dot crawl moves every frame (1 = on)" 1.0 0.0 1.0 1.0
