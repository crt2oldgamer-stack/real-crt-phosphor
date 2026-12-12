// Real CRT Phosphor v1.5 draft (slot pass UBO = ubo.inc + slot fields) - AI-assisted (Claude / ChatGPT), by gunkun. Non-commercial use free. See LICENSE.txt
layout(std140, set = 0, binding = 0) uniform UBO
{
    mat4 MVP;
    float GK_TITLE, GK_IN, RASTER_LINES, CONTENT_SCALE, GK_SIG, DITHER, SOFT_ALL, LUMA_BLUR, LUMA_TAIL, PEAKING;
    float CHROMA_BLUR, CHROMA_TAIL, SATURATION, HUE, GK_GRADE, LV_BLACK, LV_WHITE, S_LOW, S_HIGH, GAMMA_IN;
    float WP_R, WP_G, WP_B, GK_BEAM, VERT_BLUR, BEAM_DARK, BEAM_BRIGHT, GK_GLOW, GLOW, GLOW_R;
    float GK_RGB, MASK_PITCH, MASK_SIZE, ST_DARK, ST_BRIGHT, ST_EDGE, MELT_START, MELT_END, MELT_DARK, MELT_BRIGHT;
    float MELT_BLOB, CONVERGE, GK_POST, RGB_BLUR_X, RGB_BLUR_Y, KNEE, FINAL_BLUR, BRIGHT;
    float MASK_TYPE, SLOT_HEIGHT, SLOT_GAP, SLOT_EDGE, SLOT_MELT, SLOT_LOCK, SLOT_LINES, SLOT_SHAPE, SLOT_VADJ, SLOT_DEPTH;
    float GK_INFO, GK_SP1, GK_SP2, GK_SP3, GK_SP4, GK_SP5, GK_SP6, GK_SP7, GK_SP8, GK_SLOT;
    float GK_SP9, GK_AG, AFTERGLOW, AG_TIME, AG_RED;
    float GK_SP10, GK_CURVE, CURVATURE, CORNER, VIGNETTE, MASK_CURVE;
    float PRESCALE;
    float GK_SX, SX_LOCK, SX_LINES, SX_HEIGHT, SX_GAP, SX_GROW, SX_ROWS, SX_GAPPX;
} global;
vec3 gk_toLinear(vec3 c) { return pow(clamp(c, 0.0, 1.0), vec3(2.2 * global.GAMMA_IN)) * vec3(global.WP_R, global.WP_G, global.WP_B); }
