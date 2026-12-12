#version 450
// Real CRT Phosphor v1.5 draft - AI-assisted (Claude / ChatGPT), by gunkun. Non-commercial use free. See LICENSE.txt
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
void main()
{
    // v1.3: where this screen pixel lands on the curved tube (identity when flat)
    vec2 uv = gk_warp(vTexCoord, params.OutputSize.xy);
    if (uv.x < 0.0 || uv.x > 1.0 || uv.y < 0.0 || uv.y > 1.0) { FragColor = vec4(0.0, 0.0, 0.0, 1.0); return; }
    vec4 SS = params.SignalSize;
    float N = gk_box(SS.y);
    float R = gk_rows(SS.y);
    float Hc = SS.y / N;
    float lines = Hc / R;
    float nW = SS.x / N;
    float ny = uv.y * lines;
    float rowHere = floor(uv.y * Hc);
    float nx = uv.x * nW - 0.5;
    float x0 = floor(nx);
    float fx = nx - x0;
    float base = floor(ny - 0.5);
    vec3 acc = vec3(0.0);
    for (int k = -1; k <= 2; k++) {
        float li = clamp(base + float(k), 0.0, lines - 1.0);
        float d  = abs(ny - (base + float(k) + 0.5));
        float row = clamp(rowHere, li * R, li * R + R - 1.0);
        float yT = (row + 0.5) * N * SS.w;
        vec4 sA = texture(Signal, vec2((clamp(x0,       0.0, nW - 1.0) + 0.5) * N * SS.z, yT));
        vec4 sB = texture(Signal, vec2((clamp(x0 + 1.0, 0.0, nW - 1.0) + 0.5) * N * SS.z, yT));
        vec3 col = mix(sA.rgb, sB.rgb, fx);          // v1.1.1: Signal is stored linear
        float lu = mix(sA.a, sB.a, fx);
        vec3 br = mix(vec3(lu), col, clamp(global.SX_BEAMRGB, 0.0, 1.0));
        vec3 w = global.BEAM_DARK + (global.BEAM_BRIGHT - global.BEAM_DARK) * sqrt(clamp(br, 0.0, 1.0));
        acc += col * exp(-0.5 * (d / w) * (d / w)) / (w * 2.5066);
    }
    acc += global.GLOW * texture(Source, uv).rgb;
    FragColor = vec4(acc, 1.0);
}
