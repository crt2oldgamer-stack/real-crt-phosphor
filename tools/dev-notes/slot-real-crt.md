# Slot mask "real CRT" behaviour: design note

Status: image mockup only (made with docs/slot.html, existing parameters, no code change).
Waiting for the author's decision. Slot chain only; the aperture grille must not change.

## What real slot-mask TVs show (author's own Samsung CRT photos + a Facebook reel)
1. Every slot is the same size. Brightness shows as how strongly a slot glows,
   not as a longer or wider bar.
2. The gaps between slots are very thin, so the columns look almost continuous.
3. No visible scanline gaps. The only horizontal structure is the slot gaps.
   A slot sitting on a bright/dark outline is lit only at the end the picture
   reaches (anchored to the top or bottom), not grown from its centre.
4. Ignore: the wide, smeared red (camera sensor) and lifted blacks (camera noise).

## Why v1.5 looks different
- SX_GROW 0.7 (4k-slot): the gap closes from both ends with brightness, so the bar
  seems to grow from its centre.
- SX_BEAMRGB 1: each colour's beam gets taller with its brightness (also centred).
- SX_GAP 0.38: much thicker gaps than a real tube.
- Bright bars widen (SX_WDARK/SX_WBRIGHT) and clump, which adds SDR brightness.

## Mockup values (on top of presets/4K/4k-slot.slangp)
| param | v1.5 | "real CRT" | "real CRT + light clump" |
|-------|------|------------|--------------------------|
| SX_BEAMRGB | 1 | 0 | 0 |
| SX_GROW | 0.7 | 0 | 0 |
| SX_GAP | 0.38 | 0.14 | 0.14 |
| SX_WDARK / SX_WBRIGHT | 1.35 / 1.2 | 1.25 / 1.25 | 1.25 / 1.25 |
| SX_EVEN | 1 | 0 | 0 |
| SX_FILL | 0.5 | 0 | 0 |
| SX_CLUMP | 0.55 | 0 | 0.35 |
| VERT_BLUR | 0 | 0 | 0 |
| BEAM_DARK / BEAM_BRIGHT | 0.24 / 0.32 | 0.30 / 0.36 | 0.30 / 0.36 |
| BRIGHT | 1.3 | 1.6 | 1.55 |

### Revision 2 (preferred so far)
The author found that the light-clump version did not light the slot over the bar's full
length: the middle looked empty, so the dot pitch looked wider. On a real CRT the
vertical columns are visible but horizontal lines almost are not.
Fix: each slot glows evenly over its whole length, and the gap is only a hairline.

| param | value |
|-------|-------|
| SX_EVEN | 1 (slot glows evenly end to end) |
| SX_GAP | 0.04 (hairline) |
| SX_END | 0.5 (slot ends less tapered than 0.8, so the slot looks full length) |
| SX_CLUMP | 0.35 |
| BRIGHT | 1.35 (average brightness close to v1.5) |
| others | as in the "real CRT + light clump" column above |

Tried and rejected: SX_GAP 0.08 with SX_END 0.3 (sharp ends turn the gaps into visible
dark rows), and SX_HALO 0.45 (washes the picture out).

BRIGHT was raised so the average picture brightness matches v1.5.
With no clump, whites peak lower and look a little grey; the light clump keeps whites white.
Much wider beams (0.45+), or VERT_BLUR, smeared text vertically, so they were rejected.

## If it gets implemented
- These values may be enough as a new preset, with no shader change.
- Possible code work: make a slot show the beam exactly where it lands, so
  partial slots light from one end. Today SX_EVEN 0 gives this only roughly.
- Slot length was left as in 4k-slot (SX_LEN 3.0).

### Revision 3: clump cell slightly longer than the bar (mockup, code change)
The author asked for the bright clump to look about 1px longer than its RGB bar, centred
on it (a 6px bar gives a 7px cell), or 8px with see-through ends. The aim is not to remove
the vertical slot pitch but to fill the seam with the light of the slots around it.
At 4K with 4k-slot the slot period is 10px, so the bar is about 9.6px and the seam about 0.4px.
The seam you can see also includes the soft ends of the bars (SX_END).

How the mockup does it (rgb_slot clump block, slot chain only):
- Loop over this slot and the slots directly above and below it (same triad column).
- The own cell stays exactly as before (`mix(outc, C*cell*cgain, ck)`).
- Each cell gets an extension: coverage of a cell `CEXT` px longer, minus the bar's own
  coverage. Only the part past the bar's end counts. `CSOFT` adds extra soft
  (see-through) px at each end.
- The extension is mixed in by `k` (how bright the slot is, 0..1), NOT by SX_CLUMP x k.
  With SX_CLUMP 0.35 the first try was almost invisible.
- Result: bright seams take the colour of the slots around them. In mid or dark areas
  (blue windows) the seams stay, so the slot pitch is kept. Overall light goes up about 3%.

Variants: A = CEXT 1, CSOFT 0 (+0.5px each end, sharp).
B = CEXT 2, CSOFT 1 (+1px each end, see-through ends).
If adopted, CEXT/CSOFT would become parameters (e.g. SX_CEXT, SX_CSOFT).

Mockup code (WebGL version, so the uniforms have no `global.` prefix):
```glsl
    {
        float o   = mod(tri, 2.0) < 1.0 ? 0.0 : floor(0.5 * S);
        float yq  = py - o - 0.5;
        float sb  = floor(yq / S);
        float cx  = (tri + 0.5) * T;
        float sxu = (pxs + (cx - px) / sxs) * OutputSize.z;
        float Wc  = T * clamp(SX_CELLW, 0.3, 1.0);
        float hc  = gk_cover(px - cx, Wc, eh);
        float hg  = T / (Wc * (1.0 - 0.5 * eh));
        vec3 C0 = vec3(0.0); float M0 = 0.0;
        for (int m = -1; m <= 1; m++) {
            float s0 = (sb + float(m)) * S;
            float yy = yq - s0 - 0.5 * S;
            vec3 C = vec3(0.0);
            float ycw = mix(s0 + o + 0.5 + 0.5 * S, py, clamp(SX_SLIDE, 0.0, 1.0));
            for (int j = 0; j < 6; j++) {
                float ry = ycw + (float(j) - 2.5) / 6.0 * linePx;
                C += texture(Source, vec2(sxu, ry * OutputSize.w)).rgb;
            }
            C = max(C / 6.0, vec3(0.0));
            float M = max(C.r, max(C.g, C.b));
            float k = clamp((M - SX_CSTART) / max(SX_CEND - SX_CSTART, 0.01), 0.0, 1.0);
            k = k * k * (3.0 - 2.0 * k);
            vec3 ca3 = max(texture(Source, vec2(sxu, (s0 + o + 0.5 + 0.05 * S) * OutputSize.w)).rgb, vec3(0.0));
            vec3 cb3 = max(texture(Source, vec2(sxu, (s0 + o + 0.5 + 0.95 * S) * OutputSize.w)).rgb, vec3(0.0));
            float ma = max(ca3.r, max(ca3.g, ca3.b)), mb = max(cb3.r, max(cb3.g, cb3.b));
            float egc = 1.0 - clamp(SX_EDGE, 0.0, 1.0) * smoothstep(0.15, 0.5, abs(ma - mb) / max(max(ma, mb), 0.05));
            k *= egc;
            float ck  = clamp(SX_CLUMP, 0.0, 1.0) * k;
            float gap = S * clamp(SX_GAP, 0.0, 0.9)
                      * (1.0 - clamp(SX_FILL, 0.0, 1.0) * smoothstep(SX_FSTART, max(SX_FEND, SX_FSTART + 0.01), M) * egc)
                      * (1.0 - clamp(ck * max(SX_CVERT, 1.0), 0.0, 1.0));
            float L   = max(S - gap, 0.5);
            float cg  = hg * (S / (L * (1.0 - 0.5 * ev)));
            float vIn = gk_cover(yy, L, ev);
            float Lc  = L + CEXT;                                   // cell a little longer than the bar
            float ec  = clamp((L * ev + 2.0 * CSOFT) / Lc, 0.05, 1.0); // extra soft (see-through) px per end
            float vEx = max(gk_cover(yy, Lc, ec) - vIn, 0.0);       // only the part past the bar's own end
            if (m == 0) { outc = mix(outc, C * hc * vIn * cg, ck); C0 = C; M0 = M; }
            // the bright cell reaches past its bar into the seam: the seam takes the colour of the
            // slots around it (by how bright they are), so the seam stays but is filled with their light
            outc = mix(outc, C * hc * cg * (1.0 - 0.5 * ev), k * vEx);
        }
        float ca = mix(clamp(SX_COVD, 0.0, 1.0), clamp(SX_COVB, 0.0, 1.0), smoothstep(0.0, 1.0, M0));
        outc = mix(outc, C0, ca);
    }
```
