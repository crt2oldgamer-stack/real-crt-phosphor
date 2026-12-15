#version 450
// Real CRT Phosphor Lite v1.5.0 - AI-assisted (Claude / ChatGPT), by gunkun. Non-commercial use free. See LICENSE.txt
// Lite: LAST pass. The old blur after the RGB split (post_h + post_v) is folded in: each stripe and melt blob is
// read through a wider, blur-sized footprint (same spread), slot gaps the same vertically; then brightness,
// highlight roll-off and gamma are applied here. No curved mask.
// Pass 11 (v1.4.4): the picture is emitted ONLY by red, green and blue phosphor stripes (no base layer underneath).
// Each stripe shows its own colour of the light falling on it; bright stripes bloom wider and overlap
// (bright areas melt toward white), dark stripes stay thin (colours split at edges, like a real tube).
layout(push_constant) uniform Push { vec4 SourceSize; vec4 OriginalSize; vec4 OutputSize; uint FrameCount; } params;
#include "params.inc"
#include "ubo.inc"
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
// Pixel-area average of a periodic horizontal bridge (dark gap).
// P >= 2, gap width <= 0.6*P: the nearest bridge and its two neighbours
// cover every bridge that can intersect this output pixel.
// Divide by the open-area mean, so constant illumination retains its mean
// linear energy over a continuous vertical period. The beam itself is not
// averaged vertically, preserving source detail and existing scanlines.
float slotEmission(float py, float phase, float P, float hv)
{
    float gap = clamp(global.SLOT_GAP, 0.0, 0.6);
    if (gap <= 0.0) return 1.0;
    float edge = clamp(global.SLOT_EDGE, 0.05, 1.0);
    float width = gap * P;
    float d = mod(py - phase + 0.5 * P, P) - 0.5 * P;
    float area = 0.0;
    // The nearest gap alone is sufficient if the open span is >= 1px.
    // Keep the original 3-gap path at the extreme small-period / wide-gap settings.
    if (P * (1.0 - gap) >= 2.0 * hv + 0.00001) {
        area = (gk_stripePrimitive(d + hv, width, edge)
              - gk_stripePrimitive(d - hv, width, edge)) / (2.0 * hv);
    } else {
        for (int j = -1; j <= 1; j++) {
            float q = d - float(j) * P;
            area += (gk_stripePrimitive(q + hv, width, edge)
                   - gk_stripePrimitive(q - hv, width, edge)) / (2.0 * hv);
        }
    }
    // v1.1: gap depth. 1 = the gap goes fully dark, lower values leave some light in it
    // (phosphor glow / glass scatter on a real tube). The open area is rescaled so the average
    // light stays the same, as before.
    float depth = clamp(global.SLOT_DEPTH, 0.0, 1.0);
    return (1.0 - depth * clamp(area, 0.0, 1.0)) / (1.0 - depth * gap * (1.0 - 0.5 * edge));
}

void main()
{
    float T  = gk_triad(params.OutputSize.y);
    float px = vTexCoord.x * params.OutputSize.x;            // screen position (px)
    float pxs = px, sxs = 1.0;   // lite: flat tube only
    float y  = vTexCoord.y;
    vec2 OS = params.OriginalSize.xy / gk_pre();            // v1.4: the picture size the passes really work on
    float gpx = params.OutputSize.x / max(OS.x / gk_box(OS.xy), 1.0);   // one game pixel in screen px
    float e  = clamp(global.ST_EDGE, 0.05, 1.0);
    float tri = floor(px / T);
    // lite: blur after the RGB split, as a footprint. A 1-px pixel box blurred by a gaussian (sigma s) has the
    // variance of a box 2*hb wide: hb = 0.5*sqrt(1 + 12 s^2). Same for the slot gaps vertically.
    float sfb = global.FINAL_BLUR * T / 6.0;
    float sbx = length(vec2(global.RGB_BLUR_X * T / 6.0, sfb));
    float sby = length(vec2(global.RGB_BLUR_Y * T / 6.0, sfb));
    float hb = 0.5 * sqrt(1.0 + 12.0 * sbx * sbx);
    float hv = 0.5 * sqrt(1.0 + 12.0 * sby * sby);
    vec3 outc = vec3(0.0);
    bool slot = global.MASK_TYPE > 0.5;
    vec2 gates = vec2(1.0);
    float yW = y;                                             // row that sets the stripe WIDTH
    if (slot) {
        float py = vTexCoord.y * params.OutputSize.y;
        float P, ph;
        if (global.SLOT_LOCK > 0.5) {
            // v1.1: slots follow the scanlines. One slot = SLOT_LINES scanlines, its gap sits in the dark
            // seam between two lines, and the neighbouring column is shifted by whole lines (brick pattern).
            // No beating between the slot rhythm and the scanline rhythm.
            float lines  = (OS.y / gk_box(OS.xy)) / gk_rows(OS.xy);
            float linePx = params.OutputSize.y / max(lines, 1.0);
            float nl = floor(clamp(global.SLOT_LINES, 2.0, 4.0) + 0.5);
            float va = clamp(global.SLOT_VADJ, 0.5, 2.0);        // vertical pitch fine-tune (1 = exactly on the scanlines)
            P  = max(2.0, linePx * nl * va);
            ph = floor(nl * 0.5 + 0.5) * linePx * va;
            // straight slot sides: take the stripe width from this scanline's brightest row, so the width
            // does not pinch toward the seams (that pinch is what made slots look like bones / hexagons)
            if (global.SLOT_SHAPE > 0.5) yW = (floor(py / linePx) + 0.5) * linePx * params.OutputSize.w;
        } else {
            // free slot rhythm (Test 1): independent of the scanlines
            P  = max(2.0, T * clamp(global.SLOT_HEIGHT, 0.75, 4.0));
            ph = 0.5 * P;
        }
        gates = vec2(slotEmission(py, 0.0, P, hv), slotEmission(py, ph, P, hv));
    }
    // v0.4: only the stripes that can actually reach this pixel are evaluated.
    // A stripe adds exactly zero once it is farther than (half its widest width + half a pixel),
    // so skipping the rest gives the SAME picture with about half the reads.
    float reach = 0.5 * (T / 3.0) * max(global.ST_BRIGHT, global.ST_DARK) + hb;
    for (int c = 0; c < 3; c++) {
        float conv = (float(c) - 1.0) * global.CONVERGE * gpx;   // R sampled a little left, B a little right
        float off = (float(c) + 0.5) / 3.0;
        float n0 = max(floor((px - reach) / T - off) + 1.0, tri - 3.0);   // first stripe of colour c in reach
        float n1 = min(ceil((px + reach) / T - off) - 1.0, tri + 3.0);    // last one
        for (int i = 0; i < 4; i++) {
            float n = n0 + float(i);
            if (n > n1) break;
            float xc = (n + off) * T;                                // centre of a stripe of colour c
            float sxp = pxs + (xc + conv - px) / sxs;           // screen position of this stripe (same as xc+conv when flat)
            float V  = max(texture(Source, vec2(sxp * params.OutputSize.z, y))[c], 0.0);
            float Vw = V;
            if (yW != y) Vw = max(texture(Source, vec2(sxp * params.OutputSize.z, yW))[c], 0.0);
            float s  = global.ST_DARK + (global.ST_BRIGHT - global.ST_DARK) * sqrt(clamp(Vw, 0.0, 1.0));
            float w  = (T / 3.0) * s;
            float d  = px - xc;
            // light of this stripe that falls inside THIS screen pixel (area, not a point sample)
            float prof = (gk_stripePrimitive(d + hb, w, e) - gk_stripePrimitive(d - hb, w, e)) / (2.0 * hb);
            float gain = T / (w * (1.0 - 0.5 * e));           // the stripe carries its colour for the whole triad
            if (slot) {
                float gate = mod(n, 2.0) < 1.0 ? gates.x : gates.y;
                outc[c] += V * prof * gain * gate;
            } else {
                outc[c] += V * prof * gain;
            }
        }
    }
    // highlights melt into ONE SOFT GLOWING BLOB PER TRIAD (a blurred mask cell in the pixel's colour),
    // so bright areas keep the mask rhythm instead of turning into a flat fill
    float sig = length(vec2(max(global.MELT_BLOB, 0.05) * T, sbx));   // lite: blob widened by the folded blur
    vec3 blobs = vec3(0.0);
    // lite: a blob centred (|di| - 0.5) triads away or farther adds < 0.1 % once that distance passes 3.5 sigma,
    // so only the blobs that can reach this pixel are read (3 at the default size instead of 7)
    int rb = min(int(floor(3.5 * sig / T + 0.5)), 5);
    // v1.1.1: a blob wider than ~1.2 px gets its one-pixel area from the midpoint value plus the
    // 2nd-order correction (one exp instead of two erfc). Same picture, much cheaper on phone/tablet GPUs.
    bool cheap = sig >= 1.2;
    float isg2 = 1.0 / (sig * sig);
    float nrm = T * 0.39894228 / sig;
    for (int di = -rb; di <= rb; di++) {
        float tc = (tri + float(di) + 0.5) * T;
        vec3 C = max(texture(Source, vec2((pxs + (tc - px) / sxs) * params.OutputSize.z, y)).rgb, vec3(0.0));
        float g;
        if (cheap) {
            float q = (px - tc) * (px - tc) * isg2;
            g = nrm * exp(-0.5 * q) * (1.0 + (q - 1.0) * isg2 * (1.0 / 24.0));
        } else {
            g = T * gk_normalInterval((px - 0.5 - tc) / (1.41421356 * sig), (px + 0.5 - tc) / (1.41421356 * sig));
        }
        if (slot) {
            float gate = mod(tri + float(di), 2.0) < 1.0 ? gates.x : gates.y;
            // Low-cost glow approximation: keep the column phase, soften
            // the gaps in the melt component. No extra texture fetches.
            gate = mix(gate, 1.0, clamp(global.SLOT_MELT, 0.0, 1.0));
            blobs += C * g * gate;
        } else {
            blobs += C * g;
        }
    }
    vec3 h0 = texture(Source, vTexCoord).rgb;
    float L = max(h0.r, max(h0.g, h0.b));
    float k = clamp((L - global.MELT_START) / max(global.MELT_END - global.MELT_START, 0.01), 0.0, 1.0);
    k = k * k * (3.0 - 2.0 * k);
    float dif = global.MELT_DARK + (global.MELT_BRIGHT - global.MELT_DARK) * k;
    vec3 acc = mix(outc, blobs, dif) * global.BRIGHT;
    float kn = clamp(global.KNEE, 0.5, 0.999);
    vec3 over = max(acc - kn, vec3(0.0));
    acc = min(acc, vec3(kn)) + (1.0 - kn) * (1.0 - exp(-over / (1.0 - kn)));
    FragColor = vec4(pow(clamp(acc, 0.0, 1.0), vec3(1.0 / 2.2)), 1.0);
}
