#version 450
// Real CRT Phosphor v1.5.0 - AI-assisted (Claude / ChatGPT), by gunkun. Non-commercial use free. See LICENSE.txt
// Pass 11 (slot mask presets only), rebuilt from scratch with the Sony Megatron slot mask as the target.
// The picture is emitted ONLY by separate red, green and blue phosphor bars:
//   - each triad is three upright bars (R, G, B), cut into slots by soft dark gaps; the next triad's gaps
//     sit half a slot lower (brick / zigzag)
//   - every bar shows the beam exactly as it lands on it (no averaging, no grouping, no melting into
//     neighbours). The pass before (beam_slot) makes each colour's beam taller when that colour is
//     brighter, so R, G and B show their strength as LENGTH.
//   - slot ends and bar sides are smooth (anti-aliased soft edges), never cut on a whole pixel
// SDR brightness (no HDR): a brighter colour's bar gets wider (energy kept), so bright colours fill more
// area instead of needing more nits. Slot length and gap are fixed: every slot is the same size
// (SX_GROW can still let bright slots grow into the gap; 0 = off).
layout(push_constant) uniform Push { vec4 SourceSize; vec4 OriginalSize; vec4 OutputSize; uint FrameCount; } params;
#include "params.inc"
#include "params_slot.inc"
#include "ubo_slot.inc"
#include "common.inc"
#pragma stage vertex
layout(location = 0) in vec4 Position;
layout(location = 1) in vec2 TexCoord;
layout(location = 0) out vec2 vTexCoord;
void main() { gl_Position = global.MVP * Position; vTexCoord = TexCoord; }
#pragma stage fragment
layout(location = 0) in vec2 vTexCoord;
layout(location = 0) out vec4 FragColor;
layout(set = 0, binding = 2) uniform sampler2D Source;   // beam image (linear, screen size)

// fraction of the pixel [x-0.5, x+0.5] covered by a soft-edged bar of width w centred at 0
float gk_cover(float x, float w, float e)
{
    return gk_stripePrimitive(x + 0.5, w, e) - gk_stripePrimitive(x - 0.5, w, e);
}

void main()
{
    float T  = gk_triad(params.OutputSize.y);
    float px = vTexCoord.x * params.OutputSize.x;
    float pxs = px, sxs = 1.0;
    if (global.MASK_CURVE > 0.5 && global.CURVATURE > 0.0005) {
        vec2 wu  = gk_warp(vTexCoord, params.OutputSize.xy);
        vec2 wu2 = gk_warp(vTexCoord + vec2(params.OutputSize.z, 0.0), params.OutputSize.xy);
        sxs = max((wu2.x - wu.x) * params.OutputSize.x, 0.2);
        px = wu.x * params.OutputSize.x;
    }
    float py = vTexCoord.y * params.OutputSize.y;
    vec2 OS = params.OriginalSize.xy / gk_pre();
    float gpx = params.OutputSize.x / max(OS.x / gk_box(OS.xy), 1.0);
    // SX_TLOCK: the triad pitch becomes the game pixel width divided by a whole number, so every game
    // pixel holds the same number of triads and every pixel edge meets the triads the same way
    // (SFC 256 px at 4K: 11 screen px per game pixel = 3.67 triads of 3 px, so pixels got 3 or 4 triads).
    // 1 = nearest whole number of triads, 2 = never finer than the pitch asked for. Slot length keeps T0.
    float T0 = T;
    if (global.SX_TLOCK > 0.5) {
        float nt = gpx / T;
        nt = (global.SX_TLOCK > 1.5) ? floor(nt + 0.001) : floor(nt + 0.5);
        T = gpx / max(nt, 1.0);
    }
    float tri = floor(px / T);
    // one scanline in screen rows: a slot's own light is the picture averaged over exactly one scanline
    // around the slot, so it does not depend on where the slot happens to sit on the beam
    float linePx = params.OutputSize.y / max((OS.y / gk_box(OS.xy)) / gk_rows(OS.xy), 1.0);

    // slot period (slot + gap) in WHOLE screen rows, and the brick shift also whole rows: every slot then
    // sits on the pixel grid the same way, so every slot has exactly the same length and the same gap
    // (follows the triad pitch, so it scales with the output resolution)
    // EVEN, so the brick shift is exactly half a slot: the gaps of even and odd triads then sit evenly
    // spaced (every S/2 rows) and no row gets more gaps than another (no dark horizontal bands)
    float S   = max(4.0, 2.0 * floor(0.5 * T0 * clamp(global.SX_LEN, 0.5, 4.0) + 0.5));
    // SX_LOCK: the slot period becomes a whole number of HALF game pixel rows (the nearest to the length
    // asked for), so every outline of the picture meets the slots the same way: no outline gets one slot
    // more than another (e.g. 8-row slots over 9-row game pixels made some outlines one slot longer).
    // Half rows, so short slots stay short (4K 240p: 4.5 rows = two slots per game pixel row)
    if (global.SX_LOCK > 0.5)
        S = max(0.5 * linePx * max(floor(T0 * clamp(global.SX_LEN, 0.5, 4.0) / (0.5 * linePx) + 0.5), 1.0), 3.0);
    float eh  = clamp(global.SX_SIDE, 0.05, 1.0);                 // bar side softness
    float ev  = clamp(global.SX_END, 0.05, 1.0);                  // slot end softness
    float wD  = global.SX_WDARK, wB = global.SX_WBRIGHT;
    float reach = 0.5 * (T / 3.0) * max(wD, wB) + 0.5;

    vec3 outc = vec3(0.0);
    for (int c = 0; c < 3; c++) {
        float conv = (float(c) - 1.0) * global.CONVERGE * gpx;
        float off  = (float(c) + 0.5) / 3.0;
        float n0 = max(floor((px - reach) / T - off) + 1.0, tri - 3.0);
        float n1 = min(ceil((px + reach) / T - off) - 1.0, tri + 3.0);
        for (int i = 0; i < 4; i++) {
            float n = n0 + float(i);
            if (n > n1) break;
            float xc  = (n + off) * T;
            float sxu = (pxs + (xc + conv - px) / sxs) * params.OutputSize.z;
            float o     = mod(n, 2.0) < 1.0 ? 0.0 : floor(0.5 * S);
            // slots start half a row in, so each gap is centred on ONE pixel row (not split over two)
            float yq    = py - o - 0.5;
            float yc    = floor(yq / S) * S + o + 0.5 + 0.5 * S;        // this slot's centre (screen rows)
            // the beam exactly where it lands on this bar, on this row ...
            float V = max(texture(Source, vec2(sxu, vTexCoord.y))[c], 0.0);
            // ... and this slot's own light (the picture over one scanline around it). A bright slot glows evenly from
            // end to end with it, decided by that slot alone, so the dark seam between two scanlines cannot
            // draw a dark row across bright areas; dark slots keep the beam's shape.
            // SX_SLIDE moves that one-scanline window from the slot's centre to THIS row: the slot's light then
            // follows the picture row by row (a moving edge glides through the slot instead of switching the
            // whole slot at once); a window of exactly one scanline still never shows the dark seam
            float ycw = mix(yc, py, clamp(global.SX_SLIDE, 0.0, 1.0));
            float Vs = 0.0;
            for (int j = 0; j < 6; j++)
                Vs += texture(Source, vec2(sxu, (ycw + (float(j) - 2.5) / 6.0 * linePx) * params.OutputSize.w))[c];
            Vs = max(Vs / 6.0, 0.0);
            float ke = clamp((Vs - global.SX_CSTART) / max(global.SX_CEND - global.SX_CSTART, 0.01), 0.0, 1.0);
            // SX_EDGE: a slot that sits on an outline (its two ends see very different light) does not glow
            // as a whole: it shows only the beam where the beam lands, so it cannot stick out past the outline
            float va = max(texture(Source, vec2(sxu, (yc - 0.45 * S) * params.OutputSize.w))[c], 0.0);
            float vb = max(texture(Source, vec2(sxu, (yc + 0.45 * S) * params.OutputSize.w))[c], 0.0);
            float eg = 1.0 - clamp(global.SX_EDGE, 0.0, 1.0) * smoothstep(0.15, 0.5, abs(va - vb) / max(max(va, vb), 0.05));
            ke *= eg;
            V = mix(V, Vs, clamp(global.SX_EVEN, 0.0, 1.0) * ke * ke * (3.0 - 2.0 * ke));
            float b = sqrt(clamp(V, 0.0, 1.0));
            // across: the bar gets wider with its colour's brightness (energy kept)
            float w     = (T / 3.0) * (wD + (wB - wD) * b);
            float hgain = T / (w * (1.0 - 0.5 * eh));
            float hp    = gk_cover(px - xc, w, eh);
            // down: slots of period S, gaps shifted by half a slot (whole rows) on odd triads; fixed gap
            // unless SX_GROW lets a bright colour close it, energy kept
            // a very bright slot fills its own gap (half of it on each end), decided by that slot's own
            // light, so a gap closes only where both slots beside it are bright, and never as a row
            float kf    = smoothstep(global.SX_FSTART, max(global.SX_FEND, global.SX_FSTART + 0.01), Vs) * eg;
            float gap   = S * clamp(global.SX_GAP, 0.0, 0.9) * (1.0 - clamp(global.SX_GROW, 0.0, 1.0) * b)
                        * (1.0 - clamp(global.SX_FILL, 0.0, 1.0) * kf)
                        // the bright clump closes this bar's gap above and below too (same amount and reach as
                        // the clump cell), so bright areas join up vertically in the bars as well
                        * (1.0 - clamp(clamp(global.SX_CLUMP, 0.0, 1.0) * ke * ke * (3.0 - 2.0 * ke) * max(global.SX_CVERT, 1.0), 0.0, 1.0));
            float L     = max(S - gap, 0.5);
            float yy    = yq - (floor(yq / S) + 0.5) * S;            // from this slot's centre, -S/2 .. S/2
            float vp    = gk_cover(yy, L, ev) + gk_cover(yy - S, L, ev) + gk_cover(yy + S, L, ev);
            float vgain = S / (L * (1.0 - 0.5 * ev));
            outc[c] += V * hp * hgain * vp * vgain;
        }
    }
    // bright clump, one per slot: when a slot is bright, its R, G and B bars blend into ONE white(-ish)
    // cell that fills that slot (its own triad width, its own slot length, soft edges); the more it clumps, the more
    // it also fills the gap above and below, so very bright areas join up vertically as well.
    // Each slot decides on its own, from its own light (the picture over one scanline around the slot), so a slot
    // never turns dark because it sits between two scanlines, and a clump never spreads sideways into the
    // next triad or across the gap: bright areas keep the brick pattern instead of forming rows.
    {
        float o   = mod(tri, 2.0) < 1.0 ? 0.0 : floor(0.5 * S);
        float yq  = py - o - 0.5;
        float s0  = floor(yq / S) * S;                                  // this slot's start (yq units)
        float yy  = yq - s0 - 0.5 * S;                                  // from the slot centre
        float cx  = (tri + 0.5) * T;
        float sxu = (pxs + (cx - px) / sxs) * params.OutputSize.z;
        vec3 C = vec3(0.0);
        float ycw = mix(s0 + o + 0.5 + 0.5 * S, py, clamp(global.SX_SLIDE, 0.0, 1.0));   // slot centre .. this row
        for (int j = 0; j < 6; j++) {
            float ry = ycw + (float(j) - 2.5) / 6.0 * linePx;   // one scanline around the slot (or this row)
            C += texture(Source, vec2(sxu, ry * params.OutputSize.w)).rgb;
        }
        C = max(C / 6.0, vec3(0.0));
        float M = max(C.r, max(C.g, C.b));
        float k = clamp((M - global.SX_CSTART) / max(global.SX_CEND - global.SX_CSTART, 0.01), 0.0, 1.0);
        k = k * k * (3.0 - 2.0 * k);
        // SX_EDGE: no clump on a slot that sits on an outline (its two ends see very different light)
        vec3 ca3 = max(texture(Source, vec2(sxu, (s0 + o + 0.5 + 0.05 * S) * params.OutputSize.w)).rgb, vec3(0.0));
        vec3 cb3 = max(texture(Source, vec2(sxu, (s0 + o + 0.5 + 0.95 * S) * params.OutputSize.w)).rgb, vec3(0.0));
        float ma = max(ca3.r, max(ca3.g, ca3.b)), mb = max(cb3.r, max(cb3.g, cb3.b));
        float egc = 1.0 - clamp(global.SX_EDGE, 0.0, 1.0) * smoothstep(0.15, 0.5, abs(ma - mb) / max(max(ma, mb), 0.05));
        k *= egc;
        float ck  = clamp(global.SX_CLUMP, 0.0, 1.0) * k;               // how far this slot has clumped
        // the clump also closes the gap above and below (same amount as it blends the bars sideways):
        // at full clump the cell runs the whole slot period, so bright cells join up and down too
        float gap = S * clamp(global.SX_GAP, 0.0, 0.9)
                  * (1.0 - clamp(global.SX_FILL, 0.0, 1.0) * smoothstep(global.SX_FSTART, max(global.SX_FEND, global.SX_FSTART + 0.01), M) * egc)
                  * (1.0 - clamp(ck * max(global.SX_CVERT, 1.0), 0.0, 1.0));   // up/down: SX_CVERT x faster than sideways
        float L   = max(S - gap, 0.5);
        float Wc = T * clamp(global.SX_CELLW, 0.3, 1.0);
        float cell = gk_cover(px - cx, Wc, eh) * gk_cover(yy, L, ev);
        float cgain = (T / (Wc * (1.0 - 0.5 * eh))) * (S / (L * (1.0 - 0.5 * ev)));
        outc = mix(outc, C * cell * cgain, ck);
        // slot cover: a thin layer of the picture's own colour over EXACTLY this slot's area (its triad width,
        // its slot period, brick offset included), never past it. A little on dark colours, more on bright ones.
        // It is a mix, so the slot's light is only spread over its own area (no light added, none leaks out):
        // less light is squeezed into the narrow bars, so less is clipped, and the picture keeps its brightness.
        float ca = mix(clamp(global.SX_COVD, 0.0, 1.0), clamp(global.SX_COVB, 0.0, 1.0), smoothstep(0.0, 1.0, M));
        outc = mix(outc, C, ca);
    }
    // glass glow (halation): light scattered in the faceplate glass lands ON TOP of the mask, so it is not
    // cut into slots and softly lights the gaps. It reaches only the neighbouring slots: a small blur of the
    // beam image measured in SLOTS (across: one triad, down: one slot period), 5 x 5 taps, gaussian falling
    // to about 14 % one spread away. Linear in the light, so only bright areas show it.
    // The beam image is already on the curved screen, so no warp is needed here.
    if (global.SX_HALO > 0.0) {
        float R  = clamp(global.SX_HALO_R, 0.5, 2.0);
        vec2  st = vec2(T, S) * R * 0.5 * params.OutputSize.zw;   // one tap step = half a spread
        vec3  h  = vec3(0.0);
        float ws = 0.0;
        for (int j = -2; j <= 2; j++) {
            for (int i = 0; i < 5; i++) {
                vec2  d = vec2(float(i - 2), float(j)) * 0.5;
                float w = exp(-2.0 * dot(d, d));
                h  += w * texture(Source, vTexCoord + vec2(float(i - 2), float(j)) * st).rgb;
                ws += w;
            }
        }
        outc += clamp(global.SX_HALO, 0.0, 1.0) * max(h / ws, vec3(0.0));
    }
    FragColor = vec4(outc, 1.0);
}
