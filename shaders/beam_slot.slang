#version 450
// Real CRT Phosphor v1.5.0 - AI-assisted (Claude / ChatGPT), by gunkun. Non-commercial use free. See LICENSE.txt
// Pass 10 (slot mask presets only): scanline beams + glow, linear light at screen size (no mask yet).
// Same as beam.slang, except each colour's beam is as tall as THAT colour is bright (SX_BEAMRGB),
// so a strong red shows as longer red phosphor slots. The aperture grille chain keeps beam.slang.
layout(push_constant) uniform Push { vec4 SourceSize; vec4 OriginalSize; vec4 OutputSize; uint FrameCount; vec4 SignalSize; } params;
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
void main()
{
    // v1.3: where this screen pixel lands on the curved tube (identity when flat)
    vec2 uv = gk_warp(vTexCoord, params.OutputSize.xy);
    if (uv.x < 0.0 || uv.x > 1.0 || uv.y < 0.0 || uv.y > 1.0) { FragColor = vec4(0.0, 0.0, 0.0, 1.0); return; }
    vec4 SS = params.SignalSize;
    float N = gk_box(SS.xy);
    float cN = gk_cmp(SS.xy);                          // v1.4.4 compact layout
    float Nr = N / cN;                                // texels per native pixel in the Signal buffer
    float R = gk_rows(SS.xy);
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
    // v1.5: a scanline row farther than 4.8 x the widest beam adds less than 1e-5 of its light: skip its reads and maths
    float dSkip = 4.8 * max(global.BEAM_DARK, global.BEAM_BRIGHT);
    float hg = clamp(global.SX_HGAM, 0.0, 1.0);
    for (int k = -1; k <= 2; k++) {
        float d  = abs(ny - (base + float(k) + 0.5));
        if (d > dSkip) continue;
        float li = clamp(base + float(k), 0.0, lines - 1.0);
        float row = min(clamp(rowHere, li * R, li * R + R - 1.0), lastTex.y);
        float yT = (row + 0.5) * Nr * SS.w;
        vec4 sA = texture(Signal, vec2((clamp(x0,       0.0, lastTex.x) + 0.5) * Nr * SS.z, yT));
        vec4 sB = texture(Signal, vec2((clamp(x0 + 1.0, 0.0, lastTex.x) + 0.5) * Nr * SS.z, yT));
        // SX_HSHARP: the step from one game pixel to the next takes 1/SX_HSHARP of a pixel (1 = a ramp over the
        // whole pixel, as before). SX_HGAM: blend the two pixels in the TV signal's gamma (as an old TV filtered
        // the signal before the tube's gamma), so thin dark lines on a bright background stay dark and bold.
        float fs = clamp((fx - 0.5) * max(global.SX_HSHARP, 1.0) + 0.5, 0.0, 1.0);
        vec3 col = mix(sA.rgb, sB.rgb, fs);          // v1.1.1: Signal is stored linear
        float lu = mix(sA.a, sB.a, fs);
        // v1.5: only where the two pixels differ and the ramp is between them (elsewhere the result is the same).
        // The signal gamma is taken as 2.0 (square root / square) instead of 2.2: about a third of the maths.
        if (hg > 0.001 && fs > 0.0 && fs < 1.0 && any(notEqual(sA, sB))) {
            vec4 g = mix(sqrt(max(sA, 0.0)), sqrt(max(sB, 0.0)), fs);
            g *= g;
            col = mix(col, g.rgb, hg);
            lu  = mix(lu, g.a, hg);
        }
        vec3 br = mix(vec3(lu), col, clamp(global.SX_BEAMRGB, 0.0, 1.0));
        vec3 w = global.BEAM_DARK + (global.BEAM_BRIGHT - global.BEAM_DARK) * sqrt(clamp(br, 0.0, 1.0));
        acc += col * exp(-0.5 * (d / w) * (d / w)) / (w * 2.5066);
    }
    acc += global.GLOW * gk_glowRead(uv, params.SourceSize, cN);
    FragColor = vec4(acc, 1.0);
}
