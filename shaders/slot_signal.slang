#version 450
// Real CRT Phosphor v1.6.0 - AI-assisted (Claude / ChatGPT), by gunkun. Non-commercial use free. See LICENSE.txt
// Pass 1 of the SLOT MASK chain (replaces dither.slang there; the grille chain keeps dither.slang).
// 1) Dither blending, same as dither.slang.
// 2) RF / composite look (SX_RF, 0 = off): the picture is turned into one composite signal and decoded
//    again, the way an old TV received it over RF or composite video.
//    - colour rides on a subcarrier: about 170 cycles across the visible line, whatever the game's width
//      (SFC 256 px: one cycle every 1.5 pixels), its phase turning half a cycle every line
//    - sharp light/dark detail near that frequency is read as colour: rainbow fringes on letter edges and
//      on fine patterns (SX_RF_RAIN), alternating colours line by line
//    - the luma decoder removes the subcarrier, which softens fine detail (SX_RF_SOFT)
//    - RF grain (SX_RF_NOISE, moves every frame) and moving dot crawl (SX_RF_CRAWL, off by default)
//    Works on the game's own pixels, so it does the same on every core.
layout(push_constant) uniform Push { vec4 SourceSize; vec4 OriginalSize; vec4 OutputSize; uint FrameCount; } params;
#include "params.inc"
#include "params_slotmask.inc"
#include "ubo_slotmask.inc"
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
float gk_d(vec3 a, vec3 b) { vec3 e = abs(a - b); return max(e.r, max(e.g, e.b)); }
// is c0 part of a 1-pixel alternating pattern? (neighbours match each other, every second pixel matches c0)
float gk_isdit(vec3 l2, vec3 l1, vec3 c0, vec3 r1, vec3 r2)
{
    float same = max(gk_d(l1, r1), max(gk_d(l2, c0), gk_d(r2, c0)));
    float diff = gk_d(c0, 0.5 * (l1 + r1));
    return (1.0 - smoothstep(0.03, 0.08, same)) * smoothstep(0.04, 0.10, diff);
}
vec3 gk_yiq(vec3 c)
{
    return vec3(dot(c, vec3(0.299, 0.587, 0.114)),
                dot(c, vec3(0.5959, -0.2746, -0.3213)),
                dot(c, vec3(0.2115, -0.5227, 0.3112)));
}
vec3 gk_rgbq(vec3 y)
{
    return vec3(y.x + 0.956 * y.y + 0.619 * y.z,
                y.x - 0.272 * y.y - 0.647 * y.z,
                y.x - 1.106 * y.y + 1.703 * y.z);
}
float gk_hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void main()
{
    vec4 SS = params.SourceSize;
    float N  = gk_box(SS.xy);
    float cN = gk_cmp(SS.xy);                                    // v1.4.4 compact layout
    if (gk_skip(vTexCoord, SS, cN)) { discard; }
    float Nr = N / cN;                                           // texels per game pixel in this buffer
    vec3 c0 = texture(Source, vTexCoord).rgb;
    vec3 col = c0;
    if (global.DITHER >= 0.01) {
        vec2 s = vec2(Nr * SS.z, 0.0);
        vec3 l1 = texture(Source, gk_cc(vTexCoord - s, SS, cN)).rgb,       r1 = texture(Source, gk_cc(vTexCoord + s, SS, cN)).rgb;
        vec3 l2 = texture(Source, gk_cc(vTexCoord - 2.0 * s, SS, cN)).rgb, r2 = texture(Source, gk_cc(vTexCoord + 2.0 * s, SS, cN)).rgb;
        vec3 l3 = texture(Source, gk_cc(vTexCoord - 3.0 * s, SS, cN)).rgb, r3 = texture(Source, gk_cc(vTexCoord + 3.0 * s, SS, cN)).rgb;
        float w = gk_isdit(l2, l1, c0, r1, r2);
        w = max(w, 0.5 * max(gk_isdit(l3, l2, l1, c0, r1), gk_isdit(l1, c0, r1, r2, r3)));
        col = mix(c0, 0.5 * c0 + 0.25 * (l1 + r1), global.DITHER * w);
    }
    float amt = clamp(global.SX_RF, 0.0, 1.0);
    if (amt < 0.005) { FragColor = vec4(col, 1.0); return; }

    const float PI = 3.14159265;
    float Wc   = max(SS.x / N, 1.0);                             // game pixels per line
    float xpos = vTexCoord.x * SS.x / Nr;                        // position in game pixels
    float xc   = floor(xpos) + 0.5;                              // this game pixel's centre
    // "Internal res" 1 keeps a 3D upscale at full size: K of its pixels make one console pixel. The reading window and the
    // line by line phase are sized in console pixels, so a 2x-4x picture gets the same fringes as 1x (before, the phase
    // turned every 1/K line and the fringes cancelled out). K = 1: as before.
    float K    = min(gk_kept(SS.xy), 8.0);
    float ns   = (K > 2.5) ? 1.0 : ((K > 1.5) ? 2.0 : 4.0);      // samples per pixel: at least 4 per console pixel (3x: 3)
    float rch  = 5.0 * K;
    float line = floor(vTexCoord.y * SS.y / (Nr * K));
    float cyc  = 170.67 / Wc;                                    // subcarrier cycles per game pixel
    float P    = 1.0 / cyc;                                      // one cycle, in game pixels
    float fr   = (global.SX_RF_CRAWL > 0.5) ? mod(float(params.FrameCount), 2.0) : 0.0;
    float ph0  = PI * (mod(line, 2.0) + fr);

    // composite signal sampled 4 times per game pixel, 5 pixels each side (samples within 5 px of the centre).
    // Each game pixel is read once (11 reads) and the carrier is turned by a fixed step from sample to sample
    // (one cos/sin pair for the whole window), so this costs about a quarter of reading every sample.
    float dth = 2.0 * PI * cyc / ns;
    float cd = cos(dth), sd = sin(dth);
    float p0 = floor(xc) - floor(rch + 0.5);
    float ph = 2.0 * PI * cyc * p0 + ph0;
    float cs = cos(ph), sn = sin(ph);
    float yf = 0.0, yc = 0.0, wy = 0.0;      // luma: decoded from the signal / filtered directly
    vec2  qf = vec2(0.0), qc = vec2(0.0);    // colour (I, Q): demodulated / filtered directly
    float wq = 0.0;
    float iP2 = 1.0 / (1.44 * P * P);
    int nr = int(2.0 * floor(rch + 0.5)), nq = int(ns);
    for (int i = 0; i <= nr; i++) {
        float p = p0 + float(i);
        vec3  k = gk_yiq(textureLod(Source, gk_cc(vec2((p + 0.5) * Nr * SS.z, vTexCoord.y), SS, cN), 0.0).rgb);
        for (int q = 0; q < nq; q++) {
            float d = abs(p + float(q) / ns - xc);
            if (d < rch + 0.001) {
                float sig = k.x + k.y * cs + k.z * sn;
                float a = max(1.0 - d / P, 0.0);                  // luma: triangle 2 cycles wide (removes the carrier)
                float b = exp(-0.5 * d * d * iP2);                // colour: about 1.2 cycles each side (TV chroma bandwidth)
                yf += a * sig; yc += a * k.x; wy += a;
                qf += b * 2.0 * sig * vec2(cs, sn); qc += b * k.yz; wq += b;
            }
            float c2 = cs * cd - sn * sd;
            sn = sn * cd + cs * sd; cs = c2;
        }
    }
    yf /= wy; yc /= wy; qf /= wq; qc /= wq;

    vec3 base = gk_yiq(col);
    float rain = global.SX_RF_RAIN;
    vec3 o;
    o.x  = base.x + clamp(global.SX_RF_SOFT, 0.0, 1.0) * (yc - base.x) + rain * (yf - yc);
    o.yz = base.yz + rain * (qf - qc);
    float nz = global.SX_RF_NOISE;
    if (nz > 0.001) {
        vec2 g = vec2(floor(xpos), line) + vec2(mod(float(params.FrameCount), 997.0) * 7.31, 0.0);
        o.x  += nz * 0.06 * (gk_hash(g) - 0.5);
        o.yz += nz * 0.05 * (vec2(gk_hash(g + 17.3), gk_hash(g + 41.9)) - 0.5);
    }
    vec3 rf = clamp(gk_rgbq(o), 0.0, 1.0);
    FragColor = vec4(mix(col, rf, amt), 1.0);
}
