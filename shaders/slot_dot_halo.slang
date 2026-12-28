#version 450
// Real CRT Phosphor v1.6.1 - AI-assisted (Claude / ChatGPT), by gunkun. Non-commercial use free. See LICENSE.txt
// Pass 12 of the dot-matched slot chain (glass glow, sideways half): light comes ONLY from separate red, green and blue phosphor bars.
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
layout(set = 0, binding = 3) uniform sampler2D Beam;
void main()
{
    if (global.SX_HALO <= 0.0 && global.SX_GLOWB <= 0.0) { FragColor = vec4(0.0); return; }
    float T = gk_triad(params.OutputSize.y), ws = 0.0; vec3 h = vec3(0.0);
    for (int i = -2; i <= 2; i++) { float w = exp(-0.5 * float(i * i)); h += w * textureLod(Beam, vec2(vTexCoord.x + float(i) * T * 0.375 * params.OutputSize.z, vTexCoord.y), 0.0).rgb; ws += w; }
    FragColor = vec4(h / ws, 1.0);
}
