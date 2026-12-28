#version 450
// Real CRT Phosphor v1.6.1 - AI-assisted (Claude / ChatGPT), by gunkun. Non-commercial use free. See LICENSE.txt
// Pass 13 of the dot-matched slot chain (one texel per bar and screen row: its light and width): light comes ONLY from separate red, green and blue phosphor bars.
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
layout(set = 0, binding = 2) uniform sampler2D Source;
layout(set = 0, binding = 3) uniform sampler2D RowMean;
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

#define gk_rowMean(x, y, l) textureLod(RowMean, vec2(x, (y) * params.OutputSize.w), 0.0).rgb   // averaged one pass before
// SX_CUT: how much this screen row belongs to the DARK side of a picture edge above or below it (0 .. 1), and where the dark is (rows away).
// Asked row by row, not slot by slot: neighbouring triads sit half a slot apart, so a slot-wise answer ends on other rows in every
// second triad and an outline gets teeth. Even light and soft shading give 0
float gk_eye(float x, float y, float l) { vec3 a = gk_rowMean(x, y, l); return sqrt(max(a.r, max(a.g, a.b))); }
vec3 gk_dark(float x, float py, float R, float l)
{
    float e = gk_eye(x, py, l), hi = e, lo = e, at = 0.0;
    for (int i = 0; i < 8; i++) {
        float k = (i < 4 ? float(i) - 4.0 : float(i) - 3.0) * 0.25 * R, v = gk_eye(x, py + k, l);
        hi = max(hi, v); if (v < lo) { lo = v; at = k; }
    }
    // the picture's own rows make small steps inside a scanline: smooth them, or single bright rows stay in front of the edge
    e = 0.25 * (2.0 * e + gk_eye(x, py - 0.25 * l, l) + gk_eye(x, py + 0.25 * l, l));
    float edge = smoothstep(0.4, 0.8, (hi - lo) / max(hi, 0.02));
    return vec3(edge * (1.0 - smoothstep(.45, .75, (e * e - lo * lo) / max(hi * hi - lo * lo, 1e-4))), at, edge);
}

// SX_LAP: where the picture above and below differs a lot (light or hue), the ends of the two slots share their colours over "lap" rows
// to each side of the border; bar centres keep their own colour. Asked row by row, so neighbouring triads agree. w = how much of it applies
vec4 gk_lap(float xb, float xm, float py, float S, float R, float l, float cut, out float dim)
{
    vec3 d = abs(sqrt(gk_rowMean(xm, py - 0.6 * S, l)) - sqrt(gk_rowMean(xm, py + 0.6 * S, l)));
    float w = smoothstep(0.2, 0.45, max(d.r, max(d.g, d.b))); dim = 0.0;
    if (w <= 0.0) return vec4(0.0);
    float hi = 0.0, lo = 9.0, at = 0.0;
    for (int i = -4; i <= 4; i++) { float k = float(i) * 0.25 * R, v = gk_eye(xm, py + k, l); hi = max(hi, v); if (v < lo) { lo = v; at = k; } }
    float edge = smoothstep(0.4, 0.8, (hi - lo) / max(hi, 0.02)) * cut;
    vec3 dark = gk_rowMean(xb, py + at, l), m = vec3(0.0);
    for (int j = -3; j <= 3; j++) {                                // 7 rows of the sharp picture, spread over both slot ends
        float y = py + float(j) / 3.0 * global.SX_LAP * S, e = gk_eye(xm, y, l);
        float dd = edge * (1.0 - smoothstep(.45, .75, (e * e - lo * lo) / max(hi * hi - lo * lo, 1e-4)));
        vec3 v = gk_rowMean(xb, y, l); m += sqrt(mix(v, min(v, dark), dd)); dim += dd / 7.0;
    }
    m /= 7.0; return vec4(m * m, w);
}

// screen place of mask place x (only differs when the mask follows a curved screen)
float gk_scr(float x)
{
    float s = x;
    if (global.MASK_CURVE > 0.5 && global.CURVATURE > 0.0005) for (int i = 0; i < 5; i++) s += x - gk_warp(vec2(s * params.OutputSize.z, vTexCoord.y), params.OutputSize.xy).x * params.OutputSize.x;
    return s;
}
void main()
{
    float T = gk_triad(params.OutputSize.y), bx = floor(vTexCoord.x * params.OutputSize.x), n = floor(bx / 3.0) - 1.0;
    if (n > params.OutputSize.x / T + 1.0) { FragColor = vec4(0.0); return; }      // nothing is kept here
    int c = int(bx - 3.0 * (n + 1.0) + 0.5);
    float py = vTexCoord.y * params.OutputSize.y;
    vec2 OS = params.OriginalSize.xy / gk_pre();
    float gpx = params.OutputSize.x / max(OS.x / gk_box(OS.xy), 1.0);
    // one scanline in screen rows
    float linePx = params.OutputSize.y / max((OS.y / gk_box(OS.xy)) / gk_scan(OS.xy), 1.0);
    // slot period (slot + gap) in whole, EVEN screen rows: every slot has the same length and gap, and the brick shift is exactly half a slot
    float S   = max(4.0, 2.0 * floor(0.5 * T * clamp(global.SX_LEN, 0.5, 4.0) + 0.5));
    float fit = gk_fit(OS, params.OutputSize.y, S), fitP = 0.25, gape = fit > 0.5 ? 0.5 : 0.0;
    if (fit > 0.5) S = fit;                                      // slot period = one game dot (or half, or two) in screen rows
    float eh  = clamp(global.SX_SIDE, 0.05, 1.0);                 // bar side softness
    const float ev = 0.1;                                         // slot end softness
    float Lb    = max(S * (1.0 - clamp(global.SX_GAP, 0.0, 0.9)), 0.5);
    float vgain = S / (Lb * (1.0 - 0.5 * ev));
    // a bar's level for light 1; from 0.65 of white up the bar is full, so white keeps its light
    float bg = global.BRIGHT * vgain * 3.0 / (max(global.SX_WIDTH, 0.3) * (1.0 - 0.5 * eh)), lw = max(0.65 * bg, 1.0);

        float conv = (float(c) - 1.0) * global.CONVERGE * gpx;
        float off  = (float(c) + 0.5) / 3.0;
            float xc  = (n + off) * T;
            float xr = xc + conv;                                  // where in the picture this bar reads
            if (global.SX_ALI > 0.0) {
                float xt = (n + 0.5) * T;
                vec3 d = abs(sqrt(gk_rowMean(gk_scr(xt - T) * params.OutputSize.z, py, linePx)) - sqrt(gk_rowMean(gk_scr(xt + T) * params.OutputSize.z, py, linePx)));
                xr = mix(xr, xt, global.SX_ALI * smoothstep(0.15, 0.4, max(d.r, max(d.g, d.b))));
            }
            float sxu = gk_scr(xr) * params.OutputSize.z;
            // slots start half a row in, so each gap is centred on ONE pixel row (not split over two)
            float o   = (mod(n, 2.0) < 1.0 ? 0.0 : floor(0.5 * S));
            float yq  = py - o - 0.5, sb = floor(yq / S);
            float yc  = sb * S + o + 0.5 + 0.5 * S, Sk = S;          // this slot's centre (screen rows)
            if (fit > 0.5) {                               // gaps sit on the same row of every game dot; slots are whole rows, 1 longer now and then
                float D = fit, oo = (mod(n, 2.0) < 1.0 ? 0.0 : 0.5 * D) + fitP * D, r = floor(py);
                float k = floor((r - oo) / D), s1 = floor((k + 1.0) * D + oo + 0.5);
                if (r >= s1) { k += 1.0; s1 = floor((k + 1.0) * D + oo + 0.5); }
                float s0 = floor(k * D + oo + 0.5); if (r < s0) { s1 = s0; s0 = floor((k - 1.0) * D + oo + 0.5); }
                Sk = s1 - s0; yc = s0 + 0.5 + 0.5 * Sk;
            }
            // the bar's light: the picture at this row, half of it eased from the slot's middle to the picture above / below its ends,
            // so an end that meets a darker picture darkens smoothly and the bar never gets shorter
            float ty = clamp((py - yc) / (0.5 * Sk), -1.0, 1.0);
            vec3 qm = sqrt(gk_rowMean(sxu, yc, linePx)), qe = sqrt(gk_rowMean(sxu, yc + (ty < 0.0 ? -0.5 : 0.5) * Sk, linePx));
            vec3 qv = mix(qm, qe, smoothstep(0.0, 1.0, abs(ty)));
            vec3 V  = mix(gk_rowMean(sxu, py, linePx), qv * qv, 0.5);
            // the dark side of an edge keeps a full bar, but in the dark picture's own colour; at an edge the slot's own easing is left out
            float dk = 0.0;
            if (global.SX_CUT > 0.0) {
                vec3 z = gk_dark(gk_scr((n + 0.5) * T) * params.OutputSize.z, py, 1.0 * max(S, linePx), linePx) * vec3(global.SX_CUT, 1.0, global.SX_CUT);
                vec3 Vr = gk_rowMean(sxu, py, linePx); dk = z.x;
                V = mix(V, Vr, z.z); V = mix(V, min(V, gk_rowMean(sxu, py + z.y, linePx)), dk);
            }
            if (global.SX_LAP > 0.0) {
                float dl; vec4 o4 = gk_lap(sxu, gk_scr((n + 0.5) * T) * params.OutputSize.z, py, S, max(S, linePx), linePx, global.SX_CUT, dl);
                V = mix(V, o4.rgb, o4.w); dk = mix(dk, dl, o4.w);
            }
            float mq = max(V.r, max(V.g, V.b));
            // level: strong colours are eased in (the three together, so no hue shift) instead of filling up early
            float lm = mq * bg;
            float lk = min((1.0 + lm / (lw * lw)) / (1.0 + lm), 1.0);
            // where one colour leads (skin, leaves, sky) its bar gets wider instead of brighter
            float lo = (V.r + V.g + V.b - mq) * 0.5 / max(mq, 1e-4);      // the other two against the strongest
            float w  = (T / 3.0) * global.SX_WIDTH * (1.0 + global.SX_DOM * (1.0 - lo) * mix(clamp(lo * 5.0, 0.0, 1.0), 1.0, 0.4) * smoothstep(0.7, 1.0, V[c] / max(mq, 1e-4)));
            float nn = T / (w * (1.0 - 0.5 * eh)) * vgain * V[c] * lk;
            float yy = py - yc, Lk = Lb + Sk - S;                    // from this slot's centre, -S/2 .. S/2
            float vp = gk_cover(yy, Lk, ev) + gk_cover(yy - Sk, Lk, ev) + gk_cover(yy + Sk, Lk, ev);
            // r light, g width, b: (red) - (green) gap pattern (blue) dark side, a light without gaps
            FragColor = vec4(nn * vp, w, c == 1 ? vp * vgain : dk, nn * smoothstep(0.15, 0.6, sqrt(mq)));
}
