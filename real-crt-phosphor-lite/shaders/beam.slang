#version 450
// Real CRT Phosphor Lite v1.5.0 - AI-assisted
// Lite: drawn at half the screen width (rgb reads it smoothly), flat tube only, only the 2 nearest scanlines
// (the others add < 1% at the default beam widths), and the old vertical blur is folded into the beam width. (Claude / ChatGPT), by gunkun. Non-commercial use free. See LICENSE.txt
// Pass 10: scanline beams + glow, linear light at screen size (no mask yet)
layout(push_constant) uniform Push { vec4 SourceSize; vec4 OriginalSize; vec4 OutputSize; uint FrameCount; vec4 SignalSize; } params;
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
    vec2 uv = vTexCoord;   // lite: flat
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
    float Tq = gk_triad(params.OutputSize.y);
    float sby = length(vec2(global.RGB_BLUR_Y, global.FINAL_BLUR)) * Tq / 6.0;   // folded vertical blur, screen px
    float sl = sby * lines * params.OutputSize.w;                                // ... in scanlines
    vec3 acc = vec3(0.0);
    // v1.4.4 fix: keep every read inside the compact corner (when the picture size is not an exact multiple of N, nW - 1
    // lies past its last texel and would read what is left outside it). No change when the size divides by N.
    vec2 lastTex = (cN > 1.5) ? min(vec2(nW, Hc) - 1.0, gk_cs(SS, cN) / Nr - 1.0) : vec2(nW, Hc) - 1.0;
    for (int k = 0; k <= 1; k++) {
        float li = clamp(base + float(k), 0.0, lines - 1.0);
        float d  = abs(ny - (base + float(k) + 0.5));
        float row = min(clamp(rowHere, li * R, li * R + R - 1.0), lastTex.y);
        float yT = (row + 0.5) * Nr * SS.w;
        vec4 sA = texture(Signal, vec2((clamp(x0,       0.0, lastTex.x) + 0.5) * Nr * SS.z, yT));
        vec4 sB = texture(Signal, vec2((clamp(x0 + 1.0, 0.0, lastTex.x) + 0.5) * Nr * SS.z, yT));
        vec3 col = mix(sA.rgb, sB.rgb, fx);          // v1.1.1: Signal is stored linear
        float lu = mix(sA.a, sB.a, fx);
        float w = global.BEAM_DARK + (global.BEAM_BRIGHT - global.BEAM_DARK) * sqrt(clamp(lu, 0.0, 1.0));
        w = sqrt(w * w + sl * sl);
        acc += col * exp(-0.5 * (d / w) * (d / w)) / (w * 2.5066);
    }
    acc += global.GLOW * gk_glowRead(uv, params.SourceSize, cN);
    FragColor = vec4(acc, 1.0);
}
