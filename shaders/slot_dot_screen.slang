#version 450
// Real CRT Phosphor v1.6.1 - AI-assisted (Claude / ChatGPT), by gunkun. Non-commercial use free. See LICENSE.txt
// Pass 14 of the dot-matched slot chain (bars, glow and dark lines on the screen): light comes ONLY from separate red, green and blue phosphor bars.
//   - a triad is three upright bars, cut into slots by dark gaps; the next triad's gaps sit half a slot lower (brick pattern)
//   - every slot has the same size; a bar follows the picture row by row and gets brighter or darker, never longer or shorter
//   - glass glow on top: light scattered in the faceplate, stronger where the picture is bright
layout(push_constant) uniform Push { vec4 SourceSize; vec4 OriginalSize; vec4 OutputSize; uint FrameCount; } params;
#include "params.inc"
#include "params_slotdot.inc"
#include "ubo_slotdot.inc"
#include "common.inc"
#pragma stage vertex
layout(location = 0) in vec4 Position;
layout(location = 1) in vec2 TexCoord;
layout(location = 0) out vec2 vTexCoord;
void main() { gl_Position = global.MVP * Position; vTexCoord = TexCoord; }
#pragma stage fragment
layout(location = 0) in vec2 vTexCoord;
layout(location = 0) out vec4 FragColor;
layout(set = 0, binding = 2) uniform sampler2D Source;   // the bars
layout(set = 0, binding = 3) uniform sampler2D RowMean;
layout(set = 0, binding = 4) uniform sampler2D Halo;
layout(set = 0, binding = 5) uniform sampler2D Beam;
#define GK_TEX(p) textureLod(Beam, p, 0.0)
// SX_DOT: RetroArch says how many lines the console draws, so nothing has to be measured. gk_fit = the slot period nearest to the usual slot S that keeps step with it (half a line, one or two); 0 = off
bool  gk_dotOn() { return global.SX_DOT > 0.5 && global.CURVATURE < 0.0005; }
// picture rows in one scanline: one console line. 448 / 480-line pictures (PS2, Dreamcast) keep every one of their own lines, or thin letters get stripes
float gk_scan(vec2 s) { if (!gk_dotOn()) return gk_rows(s); float L = gk_L(s); return max((mod(L, 2.0) < 0.5 ? 0.5 * L : L) / gk_box(s), 1.0); }
float gk_fit(vec2 s, float outH, float S)
{
    if (!gk_dotOn()) return 0.0;
    float D = outH * gk_L(s) / max(s.y, 1.0), best = 0.0, far = 99.0;
    for (int i = 0; i < 3; i++) { float p = D * 0.5 * exp2(float(i)), f = abs(log2(p / S)); if (p >= 4.0 && p <= 24.0 && f < far) { far = f; best = p; } }
    return best;
}
// fraction of the pixel [x-0.5, x+0.5] covered by a soft-edged bar of width w centred at 0
float gk_cover(float x, float w, float e)
{
    return gk_stripePrimitive(x + 0.5, w, e) - gk_stripePrimitive(x - 0.5, w, e);
}

int gk_bar(float n, int c) { return min(int(n + 1.0) * 3 + c, int(params.OutputSize.x) - 3 + c); }   // where bar c of triad n is kept
void main()
{
    float T  = gk_triad(params.OutputSize.y);
    float px = vTexCoord.x * params.OutputSize.x;
    if (global.MASK_CURVE > 0.5 && global.CURVATURE > 0.0005) px = gk_warp(vTexCoord, params.OutputSize.xy).x * params.OutputSize.x;
    float py = vTexCoord.y * params.OutputSize.y;
    vec2 OS = params.OriginalSize.xy / gk_pre();
    float tri = floor(px / T);
    // slot period (slot + gap) in whole, EVEN screen rows: every slot has the same length and gap, and the brick shift is exactly half a slot
    float S   = max(4.0, 2.0 * floor(0.5 * T * clamp(global.SX_LEN, 0.5, 4.0) + 0.5));
    float fit = gk_fit(OS, params.OutputSize.y, S), fitP = 0.25, gape = fit > 0.5 ? 0.5 : 0.0;
    if (fit > 0.5) S = fit;                                      // slot period = one game dot (or half, or two) in screen rows
    float eh  = clamp(global.SX_SIDE, 0.05, 1.0);                 // bar side softness
    float reach = 0.5 * (T / 3.0) * global.SX_WIDTH * (1.0 + max(global.SX_DOM, 0.0)) + 0.5;
    vec3 outc = vec3(0.0), pat = vec3(0.0); float own = texelFetch(Source, ivec2(gk_bar(tri, 2), int(py)), 0).b;       // pat: the bare bar pattern (mean 1), own: this triad's dark side
    vec3 full = vec3(0.0);                                         // the bars as if they had no gaps
    for (int c = 0; c < 3; c++) {
        float off  = (float(c) + 0.5) / 3.0;
        float n0 = max(floor((px - reach) / T - off) + 1.0, tri - 3.0);
        float n1 = min(ceil((px + reach) / T - off) - 1.0, tri + 3.0);
        for (int i = 0; i < 4; i++) {
            float n = n0 + float(i);
            if (n > n1) break;
            vec4 b = texelFetch(Source, ivec2(gk_bar(n, c), int(py)), 0);
            float hh = gk_cover(px - (n + off) * T, b.g, eh);
            outc[c] += b.r * hh; full[c] += b.a * hh;
            if (own > 0.0) pat[c] += hh * T / (b.g * (1.0 - 0.5 * eh)) * texelFetch(Source, ivec2(gk_bar(n, 1), int(py)), 0).b;
        }
    }
    // glass glow: light scattered in the faceplate lands ON TOP of the mask, so it is not cut into slots. A small gaussian blur
    // measured in slots (drawn one pass before). The part that grows on bright areas (SX_GLOWB) is taken from the bars: no light is added
    vec3 barsOnly = outc; float gaK = 0.0;                         // kept apart for SX_VLINE
    if (global.SX_HALO > 0.0 || global.SX_GLOWB > 0.0) {
        vec3 h = vec3(0.0); float ws = 0.0;                        // sideways: done one pass before, up and down: here
        for (int j = -2; j <= 2; j++) { float w = exp(-0.5 * float(j * j)); h += w * textureLod(Halo, vec2(vTexCoord.x, vTexCoord.y + float(j) * S * 0.375 * params.OutputSize.w), 0.0).rgb; ws += w; }
        h = max(h / ws, vec3(0.0));
        float ga = global.SX_GLOWB * smoothstep(0.35, 0.85, sqrt(clamp(dot(h, vec3(0.30, 0.59, 0.11)), 0.0, 1.0)));
        // only the light the bars really give, one limit for the three colours (else light skin or hair turns white)
        float halo = clamp(global.SX_HALO, 0.0, 1.0), hm = global.BRIGHT * max(h.r, max(h.g, h.b));
        float cov = min(global.SX_WIDTH / 3.0 * (1.0 - 0.5 * eh), 1.0);
        ga *= 1.0 - own; gaK = ga;
        outc = outc * (1.0 - ga) + ga * h * min(1.0, cov * max(1.0 - halo * hm, 0.2) / max(hm, 1e-4)) + halo * h * mix(vec3(1.0), 0.45 * mix(vec3(1.0), pat, 0.6), own);   // on an edge's dark side the glow is dimmer and shaped by the bars, never a flat grey block
    }
    // a lit bar keeps at least this share of ITS OWN light in its gap, whatever the glow around it does
    if (gape > 0.0) outc = max(outc, full * gape);
    // SX_VLINE: a dark upright line on the screen pixels where one triad meets the next (blue | red). The light taken from it
    // is given back to the triad, so the picture keeps its brightness: only the line gets darker, nothing is filled
    float crisp = clamp(global.SX_CRISP, 0.0, 1.0);
    if (global.SX_VLINE > 0.0 || crisp > 0.0) {
        float lwid = clamp(global.SX_VLINEW, 0.5, 3.0), dep = mix(clamp(global.SX_VLINE, 0.0, 1.0), 1.0, crisp);
        float b0 = floor(px / T + 0.5) * T;
        float bc = floor(b0) + 0.5 * mod(lwid, 2.0);                 // line centre on whole pixels (odd width) or pixel edges (even)
        // SX_VLINEB: where the picture on BOTH sides of the line is bright, the line is a little less dark (never gone)
        if (global.SX_VLINEB > 0.0) {
            float yv = vTexCoord.y, k = 0.5 * lwid + 1.0;
            vec3 pl = GK_TEX(vec2((bc - k) * params.OutputSize.z, yv)).rgb, pr = GK_TEX(vec2((bc + k) * params.OutputSize.z, yv)).rgb;
            float lb = sqrt(clamp(min(dot(pl, vec3(0.30, 0.59, 0.11)), dot(pr, vec3(0.30, 0.59, 0.11))), 0.0, 1.0));
            dep *= 1.0 - clamp(global.SX_VLINEB, 0.0, 1.0) * (1.0 - 0.7 * crisp) * smoothstep(0.35, 0.85, lb);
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
        // SX_CRISP: the one pixel row between two slots of this triad (brick pattern: the next triad's row is half a slot away),
        // a little less dark where the picture is bright; its light goes back to the other rows of the slot
        if (crisp > 0.0) {
            float yg = py - (mod(tri, 2.0) < 1.0 ? 0.0 : floor(0.5 * S)) - 0.5;
            float lb = sqrt(clamp(dot(textureLod(RowMean, vTexCoord, 0.0).rgb, vec3(0.30, 0.59, 0.11)), 0.0, 1.0));
            float gd = crisp * (1.0 - 0.3 * smoothstep(0.35, 0.85, lb));
            float zg = yg - S * floor(yg / S + 0.5);
            if (fit > 0.5) { float og = (mod(tri, 2.0) < 1.0 ? 0.0 : 0.5 * S) + fitP * S, r = floor(py); zg = r - floor(floor((r - og) / S + 0.5) * S + og + 0.5); }   // the gaps of the fitted slots
            outc *= (1.0 - gd * gk_cover(zg, 1.0, 0.0)) * S / (S - gd);
        }
    }
    FragColor = vec4(outc, 1.0);
}
