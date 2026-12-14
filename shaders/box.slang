#version 450
// Real CRT Phosphor v1.5.0 - AI-assisted (Claude / ChatGPT), by gunkun. Non-commercial use free. See LICENSE.txt
// Pass 0: supersample down to the console's native grid (3D games rendered at 2x/4x get averaged = smooth polygons)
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
    // v1.4: with an -upNx preset this pass outputs 1/N size and averages N x N blocks
    float N = global.PRESCALE > 0.5 ? gk_pre() : gk_box(params.SourceSize.xy);
    if (N < 1.5) { FragColor = vec4(texture(Source, vTexCoord).rgb, 1.0); return; }
    vec2 tex = floor(vTexCoord * params.SourceSize.xy);
    vec2 blk = floor(tex / N) * N;
    if (global.PRESCALE < 0.5) {
        // v1.4.4 compact layout: corner texel (i, j) = average of block (i, j); outside the corner nothing is needed
        if (gk_skip(vTexCoord, params.SourceSize, N)) { discard; }
        blk = tex * N;
    }
    vec3 acc = vec3(0.0);
    float cnt = 0.0;
    for (int y = 0; y < 8; y++) {
        if (float(y) >= N) break;
        for (int x = 0; x < 8; x++) {
            if (float(x) >= N) break;
            vec3 c = texture(Source, (blk + vec2(float(x), float(y)) + 0.5) * params.SourceSize.zw).rgb;
            acc += c * c;           // average in (approx) linear light
            cnt += 1.0;
        }
    }
    FragColor = vec4(sqrt(acc / cnt), 1.0);
}
