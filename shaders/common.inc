// Real CRT Phosphor v1.6.0 - AI-assisted (Claude / ChatGPT), by gunkun. Non-commercial use free. See LICENSE.txt
// ---- shared helpers (included by every pass) ----
// Input height relative to a 240-line TV picture: 1 = 240p/224p, 2 = 480 (hi-res/interlaced OR 2x upscale), 4 = 960 ...
// v1.4.3: PSP pictures are 272 lines, so a 4x PSP upscale is 1088 lines (1088 / 240 = 4.53 -> 5, wrong). A height that is
// an exact multiple of 272 is now read as that many PSP lines (1088 -> 4, 1360 -> 5, 1632 -> 6); 272 / 544 / 816 unchanged.
// v1.4.4 PSP: the PPSSPP core gives 480x272 at 1x but 960x540 / 1440x810 / 1920x1080 at 2x-4x (some builds 544/816/1088).
// 1920x1080 was read as 5x (1080 / 240 = 4.5): 216 scanlines and a soft picture. A width that is an exact multiple of 480
// with a height of 272 or 270 times the same number is now read as a PSP picture of that many times (n).
float gk_psp(vec2 s) { float n = floor(s.x / 480.0 + 0.5); if (n < 0.5 || abs(s.x - 480.0 * n) > 0.5) return 0.0; return (abs(s.y - 272.0 * n) < 0.5 || abs(s.y - 270.0 * n) < 0.5) ? n : 0.0; }
float gk_L(vec2 s)   { float srcH = s.y; if (gk_psp(s) > 0.5) return gk_psp(s); return (srcH > 271.5 && abs(srcH / 272.0 - floor(srcH / 272.0 + 0.5)) < 0.002) ? floor(srcH / 272.0 + 0.5) : max(1.0, floor(srcH / 240.0 + 0.5)); }
// Supersample factor: average 3D upscales down, but never below a 480-class picture, so real hi-res
// screens (PS1 640x480 menus/text, SNES 512 modes) keep their detail.
float gk_box(vec2 s) { if (global.CONTENT_SCALE > 0.5) return floor(global.CONTENT_SCALE + 0.5); float L = gk_L(s); return (mod(L, 2.0) < 0.5) ? L * 0.5 : L; }
// v1.4 upscale presets (-up2x/3x/4x) shrink the picture in the first pass already. PRESCALE tells the
// passes that read the ORIGINAL size how much smaller the picture they work on really is.
float gk_pre()           { return global.PRESCALE > 0.5 ? floor(global.PRESCALE + 0.5) : 1.0; }
// v1.4.4 compact layout (auto mode only, i.e. no -upNx preset). Before, an N-times upscale was processed at its full size
// in passes 0-9 although every N x N block held the same value (N x N times the work). Now pass 0 packs the averaged
// picture into the top-left 1/N corner of each native-size buffer, the later native passes only work inside that corner
// (the rest is skipped: whole GPU tiles exit at once) and step 1 texel instead of N. Same values, about 1/N^2 of the work.
float gk_cmp(vec2 s)  { return global.PRESCALE > 0.5 ? 1.0 : gk_box(s); }          // corner factor (1 = off)
vec2  gk_cs(vec4 S, float cN) { return floor(S.xy / cN); }                                // corner size in texels
bool  gk_skip(vec2 uv, vec4 S, float cN) { if (cN < 1.5) return false; vec2 p = floor(uv * S.xy); return p.x >= gk_cs(S, cN).x || p.y >= gk_cs(S, cN).y; }
// clamp a read to the corner (what clamp_to_edge did at the full-size edge before)
vec2  gk_cc(vec2 uv, vec4 S, float cN) { if (cN < 1.5) return uv; return clamp(uv, 0.5 * S.zw, (gk_cs(S, cN) - 0.5) * S.zw); }
// Content rows drawn inside one scanline: 1 for 240-class, 2 for 480-class pictures
float gk_rows(vec2 s){ if (global.RASTER_LINES > 0.5) return max(1.0, (s.y / gk_box(s)) / global.RASTER_LINES); return gk_L(s) / gk_box(s); }
// Blur widths are in content pixels, scaled a little for wider screens (Mega Drive 320 = 1.25), capped so hi-res text stays sharp
float gk_k(float nW)     { return clamp(nW / 256.0, 0.5, 1.25); }
// v1.4.1/v1.4.2: "wide mode" = a 240-line picture 321-599 px wide, i.e. SNES 512 (Seiken Densetsu 3 opens a
// dialog box and switches 256 -> 512) or PS1 368-512. There the signal filter is the 256 filter stretched to the
// wider grid (its taps linearly interpolated) and the glow keeps its size on screen, so the picture does not jump
// sharper or shift right when a game switches modes.
// v1.4.2: real hi-res pictures (480-class PS1/PS2 640x448/480, ShaderGlass desktop captures, anything 600+ wide)
// are NOT wide mode again: they use the v1.4 filter, capped so hi-res text stays sharp. Up to 320: unchanged.
// v1.4.3: "240-line class" now means at most 288 lines (NTSC 224/239/240, PAL 256/288). Before it was "under 360", so a
// small ShaderGlass window capture (e.g. 800x600 at input scale 2 = 400x300) was softened like an SNES 512 picture.
// v1.4.4: a PSP picture (480 wide) is a real 480-px picture, not a stretched 256 one: never wide mode.
bool  gk_wide(float nW, vec2 s) { return nW > 320.5 && nW < 600.0 && s.y < 288.5 && gk_psp(s) < 0.5; }
// v1.4.4 PSP: every internal resolution gets the look of 2x (960x540), the sharpest one before: blur widths are kept the
// same size on screen as 2x had them (1.25 at 960 px = 0.625 at 480 px). Before, 1x was softened as "wide mode",
// 3x averaged to 480 px got the 480 filter, and 2x/4x the 960 filter, so each resolution looked different.
bool  gk_isp(vec2 s)  { return gk_psp(s) > 0.5; }
float gk_pspk(float nW) { return nW / 768.0; }
float gk_ks(float nW, vec2 s)   { if (gk_isp(s)) return gk_pspk(nW); return gk_wide(nW, s) ? nW / 256.0 : gk_k(nW); }
// glow is light spreading in the glass and phosphor: in wide mode it keeps its size on screen
float gk_kg(float nW, vec2 s)   { if (gk_isp(s)) return gk_pspk(nW); return gk_wide(nW, s) ? max(nW / 256.0, 0.5) : gk_k(nW); }
// "Internal res" 1 keeps a 3D upscale at its full size: gk_kept = how many of its pixels make one console pixel (1 = nothing kept).
// The signal blur is sized in console pixels, so it keeps its width on screen (before, a 3x picture got a blur 1/3 as wide)
float gk_kept(vec2 s) { if (global.PRESCALE > 0.5 || global.CONTENT_SCALE < 0.5 || gk_isp(s)) return 1.0; float L = gk_L(s); float n = s.y / 448.0; if (n > 1.5 && abs(n - floor(n + 0.5)) < 0.002) L = 2.0 * floor(n + 0.5); /* PS2 448-line upscales: 4x = 1792 */ return max((mod(L, 2.0) < 0.5 ? L * 0.5 : L) / gk_box(s), 1.0); }
float gk_sig(float nW, vec2 s) { float r = gk_kept(s); return gk_ks(nW / r, s) * r; }
vec3 gk_toYIQ(vec3 c) {
    return vec3(dot(c, vec3(0.299, 0.587, 0.114)),
                dot(c, vec3(0.596, -0.274, -0.322)),
                dot(c, vec3(0.211, -0.523, 0.312)));
}
vec3 gk_fromYIQ(vec3 c) {
    return vec3(c.x + 0.956 * c.y + 0.621 * c.z,
                c.x - 0.272 * c.y - 0.647 * c.z,
                c.x - 1.106 * c.y + 1.703 * c.z);
}
float gk_erfc(float x) {
    float z = abs(x);
    float t = 1.0 / (1.0 + 0.3275911 * z);
    float y = t * (0.254829592 + t * (-0.284496736 + t * (1.421413741 + t * (-1.453152027 + t * 1.061405429)))) * exp(-z * z);
    return (x >= 0.0) ? y : 2.0 - y;
}
// gaussian blur followed by an analog RC low-pass: smear trails to the right (later in the scan line)
float gk_exgauss(float t, float s, float tau) {
    s = max(s, 0.05);
    if (tau < 0.05) return exp(-0.5 * t * t / (s * s));
    float l = 1.0 / tau;
    float e = clamp(l * (0.5 * l * s * s - t), -80.0, 80.0);
    return exp(e) * gk_erfc((l * s * s - t) / (1.41421356 * s));
}

// RGB triad pitch in screen px (4K: 6 px = 2 px per colour stripe)
float gk_triad(float outH) { float T = global.MASK_PITCH; if (T < 0.5) T = max(3.0, floor(outH / 2160.0 * 6.0 * global.MASK_SIZE + 0.5)); return T; }

// Integral of a normalised gaussian over [a,b] (arguments already divided by sigma*sqrt(2)); tail form avoids cancellation
float gk_normalInterval(float a, float b) {
    if (a >= 0.0) return 0.5 * (gk_erfc(a) - gk_erfc(b));
    if (b <= 0.0) return 0.5 * (gk_erfc(-b) - gk_erfc(-a));
    return 1.0 - 0.5 * (gk_erfc(-a) + gk_erfc(b));
}
// Signed area of a smoothstep-edged stripe (full width w, edge fraction e) from its centre to x, in screen px
float gk_stripePrimitive(float x, float w, float e) {
    float h = 0.5 * w;
    float inner = h * (1.0 - e);
    float r = min(abs(x), h);
    float t = clamp((h - r) / max(h * e, 1e-8), 0.0, 1.0);
    float area = (r <= inner) ? r : inner + h * e * (0.5 - t * t * t + 0.5 * t * t * t * t);
    return sign(x) * area;
}

// v1.3 screen curvature. Maps a point on the (flat) monitor to the place on the curved tube's picture.
// Applied BEFORE the scanlines and RGB stripes are drawn, so nothing is resampled afterwards: no moire.
// The middle of each edge stays at the edge; the corners bend away, like a barrel-shaped tube face.
vec2 gk_warp(vec2 uv, vec2 outSize)
{
    float K = global.CURVATURE;
    if (K < 0.0005) return uv;
    float a = outSize.x / max(outSize.y, 1.0);
    vec2 c = uv * 2.0 - 1.0;
    float n = a * a + 1.0;
    float f = 1.0 + K * ((c.x * a) * (c.x * a) + c.y * c.y) / n;
    vec2 e = vec2(1.0 + K * a * a / n, 1.0 + K / n);
    return (c * f / e) * 0.5 + 0.5;
}
// rounded-corner picture edge (1 = inside) and edge darkening, both only with curvature on
float gk_frame(vec2 w, vec2 outSize)
{
    if (global.CURVATURE < 0.0005) return 1.0;
    float rad = global.CORNER * min(outSize.x, outSize.y);          // corner radius in px
    vec2 q = abs((w - 0.5) * outSize) - (0.5 * outSize - rad);
    float d = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - rad;  // distance outside the rounded edge, in px
    float inside = clamp(0.5 - d, 0.0, 1.0);
    vec2 v = clamp(w, 0.0, 1.0);
    float vig = pow(clamp(16.0 * v.x * v.y * (1.0 - v.x) * (1.0 - v.y), 0.0, 1.0), 0.35 * global.VIGNETTE);
    return inside * vig;
}