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
