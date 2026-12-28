#version 450
// Real CRT Phosphor v1.6.1 - AI-assisted (Claude / ChatGPT), by gunkun. Non-commercial use free. See LICENSE.txt
// Pass 10 of the dot-matched slot chain: the picture as light at screen size (no mask yet), plus glow.
layout(push_constant) uniform Push { vec4 SourceSize; vec4 OriginalSize; vec4 OutputSize; uint FrameCount; vec4 SignalSize; } params;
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
layout(set = 0, binding = 2) uniform sampler2D Source;   // glow
layout(set = 0, binding = 3) uniform sampler2D Signal;   // graded signal in linear light, alpha = linear ungraded brightness
// v1.4.4 compact layout: the glow sits in the top-left 1/cN corner. Rebuild exactly what the bilinear read of the old
// full-size glow buffer gave (every full-size texel t held corner texel floor(t / cN)), so the picture does not change.
vec3 gk_glowRead(vec2 uv, vec4 GS, float cN)
{
    if (cN < 1.5) return texture(Source, uv).rgb;
    vec2 cs = gk_cs(GS, cN) - 1.0;
    vec2 u  = uv * GS.xy - 0.5;
    vec2 t0 = floor(u), f = u - t0;
    vec2 a = clamp(floor(clamp(t0,       vec2(0.0), GS.xy - 1.0) / cN), vec2(0.0), cs);
    vec2 b = clamp(floor(clamp(t0 + 1.0, vec2(0.0), GS.xy - 1.0) / cN), vec2(0.0), cs);
    vec3 c00 = texelFetch(Source, ivec2(a.x, a.y), 0).rgb, c10 = texelFetch(Source, ivec2(b.x, a.y), 0).rgb;
    vec3 c01 = texelFetch(Source, ivec2(a.x, b.y), 0).rgb, c11 = texelFetch(Source, ivec2(b.x, b.y), 0).rgb;
    return mix(mix(c00, c10, f.x), mix(c01, c11, f.x), f.y);
}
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
void main()
{
    // v1.3: where this screen pixel lands on the curved tube (identity when flat)
    vec2 uv = gk_warp(vTexCoord, params.OutputSize.xy);
    if (uv.x < 0.0 || uv.x > 1.0 || uv.y < 0.0 || uv.y > 1.0) { FragColor = vec4(0.0, 0.0, 0.0, 1.0); return; }
    vec4 SS = params.SignalSize;
    float N = gk_box(SS.xy);
    float cN = gk_cmp(SS.xy);                          // v1.4.4 compact layout
    float Nr = N / cN;                                // texels per native pixel in the Signal buffer
    float R = gk_scan(SS.xy);
    float Hc = SS.y / N;
    float lines = Hc / R;
    float nW = SS.x / N;
    float ny = uv.y * lines;
    float rowHere = floor(uv.y * Hc);
    float nx = uv.x * nW - 0.5;
    float x0 = floor(nx);
    float fx = nx - x0;
    float base = floor(ny - 0.5);
    // v1.5 safety: keep every read inside the compact corner (when the picture size is not an exact multiple of N, nW - 1
    // lies past its last texel and would read what is left outside it). No change when the size divides by N.
    vec2 lastTex = (cN > 1.5) ? min(vec2(nW, Hc) - 1.0, gk_cs(SS, cN) / Nr - 1.0) : vec2(nW, Hc) - 1.0;
    vec3 acc = vec3(0.0);
    {
        vec3 row3 = vec3(0.0), rowS = vec3(0.0), avB = vec3(0.0), avS = vec3(0.0);
        float swB = 0.0, swS = 0.0;
        // SX_VSPR: each row's light spreads up and down over the neighbouring slots before it lands on the bars. Linear light, width in
        // slots, total light unchanged (a gaussian beam blurred by a gaussian is a wider gaussian)
        float slotH = max(4.0, 2.0 * floor(0.5 * gk_triad(params.OutputSize.y) * clamp(global.SX_LEN, 0.5, 4.0) + 0.5));   // as in slot_mask
        float fit = gk_fit(SS.xy, params.OutputSize.y, slotH); if (fit > 0.5) slotH = fit;
        float vsp = global.SX_VSPR * slotH * lines / params.OutputSize.y;                                                 // in picture lines
        float wMax = sqrt(max(global.BEAM_DARK, global.BEAM_BRIGHT) * max(global.BEAM_DARK, global.BEAM_BRIGHT) + vsp * vsp);
        float dSkip = 4.8 * wMax;                                                // rows farther away add less than 1e-5
        int   vr = (vsp > 0.0) ? int(clamp(ceil(3.0 * wMax - 1.0), 0.0, 8.0)) : 0;
        // SX_HSPR: each colour's light spreads sideways over the neighbouring slots before it lands on the bars. Linear light, width in slots
        float hsp = global.SX_HSPR * gk_triad(params.OutputSize.y) * nW / params.OutputSize.x;   // in signal pixels
        float hi2 = 0.5 / (hsp * hsp + 1.0 / 6.0);                                               // 1/6 = the plain ramp's own spread
        int   hr  = int(min(ceil(2.5 * sqrt(0.5 / hi2)), 12.0));
        for (int k = -1 - vr; k <= 2 + vr; k++) {
            float d  = abs(ny - (base + float(k) + 0.5));
            if (d > dSkip) continue;
            float li = clamp(base + float(k), 0.0, lines - 1.0);
            float row = min(clamp(rowHere, li * R, li * R + R - 1.0), lastTex.y);
            float yT = (row + 0.5) * Nr * SS.w;
            vec4 c, cB = vec4(0.0), cP = vec4(0.0);                              // cB / cP: with / without the side blur
            if (global.SX_HSPR > 0.0) {
                float sw = 0.0, s0 = 0.0;
                for (int i = 1 - hr; i <= hr; i++) {
                    float dx = float(i) - fx, g = exp(-dx * dx * hi2), g0 = exp(-3.0 * dx * dx);
                    vec4 t = textureLod(Signal, vec2((clamp(x0 + float(i), 0.0, lastTex.x) + 0.5) * Nr * SS.z, yT), 0.0);
                    cB += g * t; sw += g; cP += g0 * t; s0 += g0;
                }
                cB /= sw; cP /= s0; c = cB;
            }
            if (global.SX_HSPR <= 0.0 || global.SX_HKEEP > 0.0) {
                // blend the two pixels in the TV signal's gamma (taken as 2.0), so thin dark lines on a bright background stay bold
                vec4 g = mix(sqrt(max(textureLod(Signal, vec2((clamp(x0,       0.0, lastTex.x) + 0.5) * Nr * SS.z, yT), 0.0), 0.0)),
                             sqrt(max(textureLod(Signal, vec2((clamp(x0 + 1.0, 0.0, lastTex.x) + 0.5) * Nr * SS.z, yT), 0.0), 0.0)), fx);
                c = g * g;
                // SX_HKEEP: the sharp picture stays as it is; side-blurred light is added only where it is brighter, flat areas do not change
                if (global.SX_HSPR > 0.0) c = mix(cB, c + max(cB - cP, vec4(0.0)), global.SX_HKEEP);
            }
            float w = global.BEAM_DARK + (global.BEAM_BRIGHT - global.BEAM_DARK) * sqrt(clamp(c.a, 0.0, 1.0));
            // SX_VKEEP: the sharp beam, and the level of the sharp / blurred picture here (as the mask sees it: averaged over one line, 1/12)
            float vS = w * w + 1.0 / 12.0, gS = exp(-0.5 * d * d / vS), gB = exp(-0.5 * d * d / (vS + vsp * vsp));
            avS += gS * c.rgb; swS += gS; avB += gB * c.rgb; swB += gB;
            rowS += c.rgb * exp(-0.5 * (d / w) * (d / w)) / (w * 2.5066);
            w = sqrt(w * w + vsp * vsp);
            row3 += c.rgb * exp(-0.5 * (d / w) * (d / w)) / (w * 2.5066);
        }
        // the sharp picture stays as it is; blurred light is added only where it is brighter than the picture, so flat areas do not change
        if (vsp > 0.0 && global.SX_VKEEP > 0.0) row3 = mix(row3, rowS + max(avB / max(swB, 1e-6) - avS / max(swS, 1e-6), vec3(0.0)), global.SX_VKEEP);
        acc += row3;
    }
    acc += global.GLOW * gk_glowRead(uv, params.SourceSize, cN);
    FragColor = vec4(acc, 1.0);
}
