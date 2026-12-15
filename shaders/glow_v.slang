#version 450
// Real CRT Phosphor v1.5.0 - AI-assisted (Claude / ChatGPT), by gunkun. Non-commercial use free. See LICENSE.txt
// Pass 9: glow, vertical blur (in scanline units)
layout(push_constant) uniform Push { vec4 SourceSize; vec4 OriginalSize; vec4 OutputSize; uint FrameCount; } params;
#include "params.inc"
#include "ubo.inc"
#include "common.inc"
#pragma stage vertex
layout(location = 0) in vec4 Position;
layout(location = 1) in vec2 TexCoord;
layout(location = 0) out vec2 vTexCoord;
// v1.5: the whole buffer is drawn with RetroArch's own texture coordinates; outside the top-left 1/N corner the
// fragment stage discards at once. (v1.4.4 shrank the quad to the corner in this stage; with SwanStation, after a
// wider screen such as FF7's status screen, the corner came out 1-2 px short and kept old pictures at the right edge.)
void main() { gl_Position = global.MVP * Position; vTexCoord = TexCoord; }
#pragma stage fragment
layout(location = 0) in vec2 vTexCoord;
layout(location = 0) out vec4 FragColor;
layout(set = 0, binding = 2) uniform sampler2D Source;
void main()
{
    float N  = gk_box(params.SourceSize.xy);
    float cN = gk_cmp(params.SourceSize.xy);       // v1.4.4 compact layout
    if (gk_skip(vTexCoord, params.SourceSize, cN)) { discard; }
    vec2 stp = vec2(0.0, N / cN * params.SourceSize.w);
    float s = max(global.GLOW_R * 0.6, 0.1);
    if (gk_isp(params.SourceSize.xy)) s = max(s * (params.SourceSize.y / N) / 540.0, 0.1);   // v1.4.4 PSP: same size on screen as 2x
    int r = min(int(ceil(3.0 * s)), 16);
    vec3 acc = vec3(0.0); float ws = 0.0;
    for (int j = -16; j <= 16; j++) {
        if (j < -r) continue;
        if (j > r) break;
        float t = float(j);
        float w = exp(-0.5 * t * t / (s * s));
        acc += w * texture(Source, gk_cc(vTexCoord + t * stp, params.SourceSize, cN)).rgb;
        ws += w;
    }
    FragColor = vec4(acc / ws, 1.0);
}
