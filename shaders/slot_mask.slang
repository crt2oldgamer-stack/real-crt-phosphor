#version 450
// Real CRT Phosphor v1.6.0 - AI-assisted (Claude / ChatGPT), by gunkun. Non-commercial use free. See LICENSE.txt
// Pass 11 of the slot mask chain: light comes ONLY from separate red, green and blue phosphor bars.
//   - a triad is three upright bars, cut into slots by dark gaps; the next triad's gaps sit half a slot lower (brick pattern)
//   - every slot has the same size; a bar follows the picture row by row and gets brighter or darker, never longer or shorter
//   - glass glow on top: light scattered in the faceplate, stronger where the picture is bright
layout(push_constant) uniform Push { vec4 SourceSize; vec4 OriginalSize; vec4 OutputSize; uint FrameCount; } params;
#include "params.inc"
#include "params_slotmask.inc"
#include "ubo_slotmask.inc"
#include "common.inc"
#pragma stage vertex
layout(location = 0) in vec4 Position;
layout(location = 1) in vec2 TexCoord;
layout(location = 0) out vec2 vTexCoord;
void main() { gl_Position = global.MVP * Position; vTexCoord = TexCoord; }
#pragma stage fragment
layout(location = 0) in vec2 vTexCoord;
layout(location = 0) out vec4 FragColor;
layout(set = 0, binding = 2) uniform sampler2D Source;
#define GK_TEX(p) textureLod(Source, p, 0.0)   // no mip levels here; this reading keeps the D3D11 compiler quick   // beam image (linear, screen size)

// fraction of the pixel [x-0.5, x+0.5] covered by a soft-edged bar of width w centred at 0
float gk_cover(float x, float w, float e)
{
    return gk_stripePrimitive(x + 0.5, w, e) - gk_stripePrimitive(x - 0.5, w, e);
}

// the beam averaged over exactly one scanline around row y (3 taps are enough for that): follows the picture, shows no seam
vec3 gk_rowMean(float x, float y, float linePx)
{
    vec3 m = vec3(0.0);
    for (int j = -1; j <= 1; j++) m += GK_TEX(vec2(x, (y + float(j) / 3.0 * linePx) * params.OutputSize.w)).rgb;
    return max(m / 3.0, vec3(0.0));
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
    float tri = floor(px / T);
    // one scanline in screen rows
    float linePx = params.OutputSize.y / max((OS.y / gk_box(OS.xy)) / gk_rows(OS.xy), 1.0);
    // slot period (slot + gap) in whole, EVEN screen rows: every slot has the same length and gap, and the brick shift is exactly half a slot
    float S   = max(4.0, 2.0 * floor(0.5 * T * clamp(global.SX_LEN, 0.5, 4.0) + 0.5));
    float eh  = clamp(global.SX_SIDE, 0.05, 1.0);                 // bar side softness
    const float ev = 0.1;                                         // slot end softness
    float reach = 0.5 * (T / 3.0) * global.SX_WIDTH * (1.0 + max(global.SX_DOM, 0.0)) + 0.5;
    float Lb    = max(S * (1.0 - clamp(global.SX_GAP, 0.0, 0.9)), 0.5);
    float vgain = S / (Lb * (1.0 - 0.5 * ev));
    // a bar's level for light 1; from 0.65 of white up the bar is full, so white keeps its light
    float bg = global.BRIGHT * vgain * 3.0 / (max(global.SX_WIDTH, 0.3) * (1.0 - 0.5 * eh)), lw = max(0.65 * bg, 1.0);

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
            // slots start half a row in, so each gap is centred on ONE pixel row (not split over two)
            float o   = (mod(n, 2.0) < 1.0 ? 0.0 : floor(0.5 * S));
            float yq  = py - o - 0.5, sb = floor(yq / S);
            float yc  = sb * S + o + 0.5 + 0.5 * S;                  // this slot's centre (screen rows)
            // the bar's light: the picture at this row, half of it eased from the slot's middle to the picture above / below its ends,
            // so an end that meets a darker picture darkens smoothly and the bar never gets shorter
            float ty = clamp((py - yc) / (0.5 * S), -1.0, 1.0);
            vec3 qm = sqrt(gk_rowMean(sxu, yc, linePx)), qe = sqrt(gk_rowMean(sxu, yc + (ty < 0.0 ? -0.5 : 0.5) * S, linePx));
            vec3 qv = mix(qm, qe, smoothstep(0.0, 1.0, abs(ty)));
            vec3 V  = mix(gk_rowMean(sxu, py, linePx), qv * qv, 0.5);
            float mq = max(V.r, max(V.g, V.b));
            // level: strong colours are eased in (the three together, so no hue shift) instead of filling up early
            float lm = mq * bg;
            float lk = min((1.0 + lm / (lw * lw)) / (1.0 + lm), 1.0);
            // where one colour leads (skin, leaves, sky) its bar gets wider instead of brighter
            float lo = (V.r + V.g + V.b - mq) * 0.5 / max(mq, 1e-4);      // the other two against the strongest
            float w  = (T / 3.0) * global.SX_WIDTH * (1.0 + global.SX_DOM * (1.0 - lo) * mix(clamp(lo * 5.0, 0.0, 1.0), 1.0, 0.4) * smoothstep(0.7, 1.0, V[c] / max(mq, 1e-4)));
            float hh = gk_cover(px - xc, w, eh) * T / (w * (1.0 - 0.5 * eh));
            float yy = yq - (sb + 0.5) * S;                          // from this slot's centre, -S/2 .. S/2
            float vp = gk_cover(yy, Lb, ev) + gk_cover(yy - S, Lb, ev) + gk_cover(yy + S, Lb, ev);
            outc[c] += V[c] * lk * hh * vp * vgain;
        }
    }
    // glass glow: light scattered in the faceplate lands ON TOP of the mask, so it is not cut into slots. A small gaussian blur
    // measured in slots (5 x 5 taps). The part that grows on bright areas (SX_GLOWB) is taken from the bars: no light is added
    vec3 barsOnly = outc; float gaK = 0.0;                         // kept apart for SX_VLINE
    if (global.SX_HALO > 0.0 || global.SX_GLOWB > 0.0) {
        vec2  st = vec2(T, S) * 0.375 * params.OutputSize.zw;
        vec3  h  = vec3(0.0);
        float ws = 0.0;
        for (int j = -2; j <= 2; j++) {
            for (int i = 0; i < 5; i++) {
                vec2  d = vec2(float(i - 2), float(j)) * 0.5;
                float w = exp(-2.0 * dot(d, d));
                h  += w * GK_TEX(vTexCoord + vec2(float(i - 2), float(j)) * st).rgb;
                ws += w;
            }
        }
        h = max(h / ws, vec3(0.0));
        float ga = global.SX_GLOWB * smoothstep(0.35, 0.85, sqrt(clamp(dot(h, vec3(0.30, 0.59, 0.11)), 0.0, 1.0)));
        // only the light the bars really give, one limit for the three colours (else light skin or hair turns white)
        float halo = clamp(global.SX_HALO, 0.0, 1.0), hm = global.BRIGHT * max(h.r, max(h.g, h.b));
        float cov = min(global.SX_WIDTH / 3.0 * (1.0 - 0.5 * eh), 1.0);
        gaK = ga;
        outc = outc * (1.0 - ga) + ga * h * min(1.0, cov * max(1.0 - halo * hm, 0.2) / max(hm, 1e-4)) + halo * h;
    }
    // SX_VLINE: a dark upright line on the screen pixels where one triad meets the next (blue | red). The light taken from it
    // is given back to the triad, so the picture keeps its brightness: only the line gets darker, nothing is filled
    if (global.SX_VLINE > 0.0) {
        float lwid = clamp(global.SX_VLINEW, 0.5, 3.0), dep = clamp(global.SX_VLINE, 0.0, 1.0);
        float b0 = floor(px / T + 0.5) * T;
        float bc = floor(b0) + 0.5 * mod(lwid, 2.0);                 // line centre on whole pixels (odd width) or pixel edges (even)
        // SX_VLINEB: where the picture on BOTH sides of the line is bright, the line is a little less dark (never gone)
        if (global.SX_VLINEB > 0.0) {
            float yv = vTexCoord.y, k = 0.5 * lwid + 1.0;
            vec3 pl = GK_TEX(vec2((bc - k) * params.OutputSize.z, yv)).rgb, pr = GK_TEX(vec2((bc + k) * params.OutputSize.z, yv)).rgb;
            float lb = sqrt(clamp(min(dot(pl, vec3(0.30, 0.59, 0.11)), dot(pr, vec3(0.30, 0.59, 0.11))), 0.0, 1.0));
            dep *= 1.0 - clamp(global.SX_VLINEB, 0.0, 1.0) * smoothstep(0.35, 0.85, lb);
        }
        float lc = gk_cover(px - bc, lwid, 0.0), bw = (T / 3.0) * global.SX_WIDTH;
        vec3 bars = barsOnly * (1.0 - gaK), glass = outc - bars;
        // bar light: each colour gets back exactly the share of ITS bar that fell on the line (the line pixel is mostly red or blue)
        for (int c = 0; c < 3; c++) {
            float xc = b0 + (float(c) + 0.5) / 3.0 * T;
            float fc = (gk_cover(bc - xc, bw, eh) + gk_cover(bc - xc + T, bw, eh)) * lwid / (bw * (1.0 - 0.5 * eh));
            bars[c] *= (1.0 - dep * lc) / max(1.0 - dep * min(fc, 1.0), 0.05);
        }
        // glass glow is spread evenly, so it gets back the line's plain share
        outc = bars + glass * (1.0 - dep * lc) * T / (T - dep * lwid);
    }
    FragColor = vec4(outc, 1.0);
}
