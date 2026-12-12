#version 450
// Real CRT Phosphor v1.5 draft - AI-assisted (Claude / ChatGPT), by gunkun. Non-commercial use free. See LICENSE.txt
// Pass 11 (slot mask presets only): the picture is emitted ONLY by red, green and blue phosphor slots.
// A slot is one RGB triad wide and cut by thin dark gaps; the next triad's gaps sit half a slot lower (brick).
// Brightness is carried by AREA, in two directions, so SDR still reaches full white:
//   - across: each colour's stripe gets wider with its brightness (same rule as the aperture grille pass)
//   - down:   a bright slot grows into its own gap; dark slots keep a thin, crisp gap
// Nothing spreads from one triad into the next, so bright areas keep the zigzag instead of turning into rows.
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

// Share of this output pixel (rows py-0.5 .. py+0.5) covered by the periodic gap of width g*P,
// gaps centred on phase + m*P.
float gapArea(float py, float phase, float P, float g, float e)
{
    if (g <= 0.0) return 0.0;
    float width = g * P;
    float d = mod(py - phase + 0.5 * P, P) - 0.5 * P;
    float area = 0.0;
    for (int j = -1; j <= 1; j++) {
        float q = d - float(j) * P;
        area += gk_stripePrimitive(q + 0.5, width, e) - gk_stripePrimitive(q - 0.5, width, e);
    }
    return clamp(area, 0.0, 1.0);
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
    float y  = vTexCoord.y;
    float py = y * params.OutputSize.y;
    vec2 OS = params.OriginalSize.xy / gk_pre();
    float gpx = params.OutputSize.x / max(OS.x / gk_box(OS.y), 1.0);
    float e  = clamp(global.ST_EDGE, 0.05, 1.0);
    float tri = floor(px / T);

    // slot rhythm: P = slot period (px). Gaps sit a quarter period below the seam between two
    // scanlines in even triads and a quarter period above it in odd triads: still half a period apart
    // (brick), and every slot meets the scanline beam the same way (mirrored), so all slots look alike.
    // (Gaps on the seam in one column and on the beam centre in the next made one column look solid
    // and the next one cut hard.)
    float lines  = (OS.y / gk_box(OS.y)) / gk_rows(OS.y);
    float linePx = params.OutputSize.y / max(lines, 1.0);
    float P;
    if (global.SX_LOCK > 0.5) {
        P = max(2.0, linePx * floor(clamp(global.SX_LINES, 1.0, 4.0) + 0.5));
    } else {
        P = max(2.0, T * clamp(global.SX_HEIGHT, 0.75, 4.0));
    }
    float g0 = clamp(global.SX_GAP, 0.0, 0.5);
    float ge = clamp(global.SX_EDGE, 0.05, 1.0);
    float grow0 = clamp(global.SX_GROW, 0.0, 0.99);

    vec3 outc = vec3(0.0);
    float reach = 0.5 * (T / 3.0) * max(global.ST_BRIGHT, global.ST_DARK) + 0.5;
    for (int c = 0; c < 3; c++) {
        float conv = (float(c) - 1.0) * global.CONVERGE * gpx;
        float off = (float(c) + 0.5) / 3.0;
        float n0 = max(floor((px - reach) / T - off) + 1.0, tri - 3.0);
        float n1 = min(ceil((px + reach) / T - off) - 1.0, tri + 3.0);
        for (int i = 0; i < 4; i++) {
            float n = n0 + float(i);
            if (n > n1) break;
            float xc  = (n + off) * T;
            float sxp = pxs + (xc + conv - px) / sxs;
            float ph  = mod(n, 2.0) < 1.0 ? 0.25 * P : -0.25 * P;
            // the slot this pixel belongs to in triad n: the beam centre of the scanline nearest to the
            // slot's centre sets the stripe width and the gap size. A slot has straight sides and one length,
            // and the brightness it reads never depends on where the slot falls between two scanlines.
            float yc  = (floor((py - ph) / P) + 0.5) * P + ph;
            float yl  = (floor(yc / linePx) + 0.5) * linePx;
            float V   = max(texture(Source, vec2(sxp * params.OutputSize.z, y))[c], 0.0);
            float Vc  = max(texture(Source, vec2(sxp * params.OutputSize.z, yl * params.OutputSize.w))[c], 0.0);
            float b   = sqrt(clamp(Vc, 0.0, 1.0));
            // across: width follows brightness, energy kept (same rule as the grille pass)
            float s    = global.ST_DARK + (global.ST_BRIGHT - global.ST_DARK) * b;
            float w    = (T / 3.0) * s;
            float d    = px - xc;
            float prof = gk_stripePrimitive(d + 0.5, w, e) - gk_stripePrimitive(d - 0.5, w, e);
            float gain = T / (w * (1.0 - 0.5 * e));
            // down: the gap shrinks only for bright slots, energy kept over the slot period
            float g     = g0 * (1.0 - smoothstep(grow0, 1.0, b));
            float open  = 1.0 - gapArea(py, ph, P, g, ge);
            float vgain = 1.0 / (1.0 - g * (1.0 - 0.5 * ge));
            outc[c] += V * prof * gain * open * vgain;
        }
    }
    FragColor = vec4(outc, 1.0);
}
