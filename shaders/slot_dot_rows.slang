#version 450
// Real CRT Phosphor v1.6.1 - AI-assisted (Claude / ChatGPT), by gunkun. Non-commercial use free. See LICENSE.txt
// Pass 11 of the dot-matched slot chain (beam averaged over one scanline): light comes ONLY from separate red, green and blue phosphor bars.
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
    vec2 OS = params.OriginalSize.xy / gk_pre();
    float linePx = params.OutputSize.y / max((OS.y / gk_box(OS.xy)) / gk_scan(OS.xy), 1.0);
    vec3 m = vec3(0.0);
    for (int j = -1; j <= 1; j++) m += textureLod(Source, vec2(vTexCoord.x, vTexCoord.y + float(j) / 3.0 * linePx * params.OutputSize.w), 0.0).rgb;
    FragColor = vec4(max(m / 3.0, vec3(0.0)), 1.0);
}
