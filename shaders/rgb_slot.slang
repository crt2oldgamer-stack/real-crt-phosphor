#version 450
// Real CRT Phosphor v1.5 draft - AI-assisted (Claude / ChatGPT), by gunkun. Non-commercial use free. See LICENSE.txt
// Pass 11 (slot mask presets only): the picture is emitted ONLY by red, green and blue phosphor slots.
// A slot is one RGB triad wide and cut by thin dark gaps; the next triad's gaps sit half a slot lower (brick).
// Every slot is the same whole number of screen rows and glows evenly (one colour per slot).
// Brightness is carried by AREA, in two directions, so SDR still reaches full white:
//   - across: each colour's stripe gets wider with its brightness (same rule as the aperture grille pass)
//   - down:   a bright slot grows into its own gap; dark slots keep a thin, crisp gap
// Nothing spreads from one triad into the next, so bright areas keep the zigzag instead of turning into rows.
layout(push_constant) uniform Push { vec4 SourceSize; vec4 OriginalSize; vec4 OutputSize; uint FrameCount; } params;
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
layout(set = 0, binding = 2) uniform sampler2D Source;   // beam image (linear, screen size)

// where the slot of triad n that covers row ry starts, and how long it is (in screen rows)
vec2 gk_slotSpan(float n, float ry, float Pi, float linePx)
{
    if (global.SX_SCAN > 0.5) {
        // slots sit on the scanlines: a slot is SX_LINES whole scanlines long and its ends fall between two
        // beams, where the picture is already dark; odd triads are shifted by half a slot (whole scanlines)
        float L  = floor(clamp(global.SX_LINES, 1.0, 4.0) + 0.5);
        float ol = mod(n, 2.0) < 1.0 ? 0.0 : floor(0.5 * L);
        float lc = (ry + 0.5) / linePx;
        return vec2((floor((lc - ol) / L) * L + ol) * linePx, L * linePx);
    }
    float o = mod(n, 2.0) < 1.0 ? 0.0 : floor(0.5 * Pi);
    return vec2(floor((ry - o) / Pi) * Pi + o, Pi);
}
// how much of row ry is lit (1) or in the gap (0), for a slot starting at s0 with this length and gap
float gk_slotLit(float ry, float s0, float span, float gl)
{
    if (global.SX_SCAN > 0.5) {
        // the gap is centred on each slot end (between the beams)
        float h = 0.5 * gl, e = s0 + span;
        float cov = max(min(ry + 1.0, s0 + h) - max(ry, s0 - h), 0.0) + max(min(ry + 1.0, e + h) - max(ry, e - h), 0.0);
        return 1.0 - clamp(cov, 0.0, 1.0);
    }
    float r = ry - s0;
    return clamp(min(r + 1.0, span - gl) - r, 0.0, 1.0);
}

void main()
{
    float T  = gk_triad(params.OutputSize.y);
    float px = vTexCoord.x * params.OutputSize.x;
    float pxs = px, sxs = 1.0;
    if (global.MASK_CURVE > 0.5 && global.CURVATURE > 0.0005) {
        vec2 wu  = gk_warp(vTexCoord, params.OutputSize.xy);
        vec2 wu2 = gk_warp(vTexCoord + vec2(params.OutputSize.z, 0.0), params.OutputSize.xy);
        sxs = max((wu2.x - wu.x) * params.OutputSize.x, 0.2);
        px = wu.x * params.OutputSize.x;
    }
    float y  = vTexCoord.y;
    float py = y * params.OutputSize.y;
    vec2 OS = params.OriginalSize.xy / gk_pre();
    float gpx = params.OutputSize.x / max(OS.x / gk_box(OS.y), 1.0);
    float e  = clamp(global.ST_EDGE, 0.05, 1.0);
    float tri = floor(px / T);

    // slot rhythm, snapped to whole screen pixels: every slot is Pi rows long (an odd number, so a slot
    // has a middle row), the next triad's slots start floor(Pi/2) rows lower (brick). All slots share
    // the same rows, the same length and the same gap, so none looks fused and none looks cut harder.
    float lines  = (OS.y / gk_box(OS.y)) / gk_rows(OS.y);
    float linePx = params.OutputSize.y / max(lines, 1.0);
    float P;
    if (global.SX_LOCK > 0.5) {
        P = linePx * floor(clamp(global.SX_LINES, 1.0, 4.0) + 0.5);
    } else {
        P = T * clamp(global.SX_HEIGHT, 0.75, 4.0);
    }
    float Pi = max(3.0, 2.0 * floor(0.5 * P) + 1.0);               // nearest odd whole number of rows (at or below P+1)
    if (abs(Pi - 2.0 - P) < abs(Pi - P)) Pi = max(3.0, Pi - 2.0);
    if (global.SX_ROWS > 0.5) Pi = max(3.0, 2.0 * floor(0.5 * floor(global.SX_ROWS + 0.5)) + 1.0);   // fixed length, odd
    float ry = floor(py);                                            // this pixel's row
    // gap: a whole number of rows for dark slots (at least one), shrinking toward 0 in bright slots
    float Pg  = global.SX_SCAN > 0.5 ? linePx * floor(clamp(global.SX_LINES, 1.0, 4.0) + 0.5) : Pi;
    float gl0 = max(1.0, floor(clamp(global.SX_GAP, 0.0, 0.5) * Pg + 0.5));
    if (global.SX_GAP <= 0.0) gl0 = 0.0;
    // a gap thinner than one row is drawn as one dimmer row: still the same in every slot
    if (global.SX_GAPPX > 0.0) gl0 = min(global.SX_GAPPX, Pg - 1.0);
    float grow0 = clamp(global.SX_GROW, 0.0, 0.99);

    vec3 outc = vec3(0.0);
    float reach = 0.5 * (T / 3.0) * max(global.ST_BRIGHT, global.ST_DARK) + 0.5;
    for (int c = 0; c < 3; c++) {
        float conv = (float(c) - 1.0) * global.CONVERGE * gpx;
        float off = (float(c) + 0.5) / 3.0;
        float n0 = max(floor((px - reach) / T - off) + 1.0, tri - 3.0);
        float n1 = min(ceil((px + reach) / T - off) - 1.0, tri + 3.0);
        for (int i = 0; i < 4; i++) {
            float n = n0 + float(i);
            if (n > n1) break;
            float xc  = (n + off) * T;
            float sxu = (pxs + (xc + conv - px) / sxs) * params.OutputSize.z;
            vec2  sp  = gk_slotSpan(n, ry, Pi, linePx);              // first row of this slot, its length
            float s0  = sp.x;
            // one colour per slot: the beam averaged over the slot's rows, so a slot glows evenly from
            // end to end (no scanline ripple inside it) and keeps the light of the lines it covers
            float V = 0.0;
            for (int j = 0; j < 4; j++)
                V += texture(Source, vec2(sxu, (s0 + (float(j) + 0.5) * sp.y * 0.25) * params.OutputSize.w))[c];
            V = max(V * 0.25, 0.0);
            // beam shape inside the slot (SX_BEAM): 0 = evenly lit slot, 1 = the scanline's own vertical
            // profile, so in dark colours only the slots at the beam centre light fully (slot ends fade)
            float Vrow = max(texture(Source, vec2(sxu, (ry + 0.5) * params.OutputSize.w))[c], 0.0);
            V = mix(V, Vrow, clamp(global.SX_BEAM, 0.0, 1.0));
            float b = sqrt(clamp(V, 0.0, 1.0));
            // across: width follows brightness, energy kept (same rule as the grille pass)
            float sw   = global.ST_DARK + (global.ST_BRIGHT - global.ST_DARK) * b;
            float w    = (T / 3.0) * sw;
            float d    = px - xc;
            float prof = gk_stripePrimitive(d + 0.5, w, e) - gk_stripePrimitive(d - 0.5, w, e);
            float gain = T / (w * (1.0 - 0.5 * e));
            // down: the slot is lit on rows 0 .. Pi-gl, the gap is its last gl rows; bright slots grow into
            // the gap. Energy kept over the slot.
            float gl    = gl0 * (1.0 - smoothstep(grow0, 1.0, b));
            float lit   = gk_slotLit(ry, s0, sp.y, gl);
            // light spreading in the glass and phosphor: the slot's own colour glows into its gap, only
            // up and down inside its own stripe (never sideways into the next triad), more for bright slots
            float bleed = clamp(global.SX_BLEED, 0.0, 1.0) * b;
            float open  = lit + (1.0 - lit) * bleed;
            float vgain = sp.y / max(sp.y - gl * (1.0 - bleed), 1.0);
            outc[c] += V * prof * gain * open * vgain;
        }
    }
    // highlights melt, but only INSIDE a slot: the slot under this pixel fills with its own colour
    // (R, G and B blend into one cell). Never sideways into the next triad, so the brick pattern and
    // the gaps stay where they are. Same melt amounts as the grille pass, so highlights keep their light.
    {
        vec2  sp  = gk_slotSpan(tri, ry, Pi, linePx);
        float s0  = sp.x;
        float sxu = (pxs + ((tri + 0.5) * T - px) / sxs) * params.OutputSize.z;
        vec3 C = vec3(0.0);
        for (int j = 0; j < 4; j++)
            C += texture(Source, vec2(sxu, (s0 + (float(j) + 0.5) * sp.y * 0.25) * params.OutputSize.w)).rgb;
        C = max(C * 0.25, vec3(0.0));
        C = mix(C, max(texture(Source, vec2(sxu, (ry + 0.5) * params.OutputSize.w)).rgb, vec3(0.0)), clamp(global.SX_BEAM, 0.0, 1.0));
        float b     = sqrt(clamp(max(C.r, max(C.g, C.b)), 0.0, 1.0));
        float gl    = gl0 * (1.0 - smoothstep(grow0, 1.0, b));
        float lit   = gk_slotLit(ry, s0, sp.y, gl);
        float bleed = clamp(global.SX_BLEED, 0.0, 1.0) * b;
        float open  = lit + (1.0 - lit) * bleed;
        float vgain = sp.y / max(sp.y - gl * (1.0 - bleed), 1.0);
        vec3 cell = C * open * vgain;
        vec3 h0 = texture(Source, vTexCoord).rgb;
        float L = max(h0.r, max(h0.g, h0.b));
        float k = clamp((L - global.MELT_START) / max(global.MELT_END - global.MELT_START, 0.01), 0.0, 1.0);
        k = k * k * (3.0 - 2.0 * k);
        float dif = global.MELT_DARK + (global.MELT_BRIGHT - global.MELT_DARK) * k;
        outc = mix(outc, cell, dif);
    }
    FragColor = vec4(outc, 1.0);
}
