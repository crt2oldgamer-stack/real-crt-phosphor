// Real CRT Phosphor v1.5.0 (aperture grille pass UBO = ubo.inc + grille fields) - AI-assisted (Claude / ChatGPT), by gunkun. Non-commercial use free. See LICENSE.txt
layout(std140, set = 0, binding = 0) uniform UBO
{
    mat4 MVP;
    float GK_TITLE, GK_IN, RASTER_LINES, CONTENT_SCALE, GK_SIG, DITHER, SOFT_ALL, LUMA_BLUR, LUMA_TAIL, PEAKING;
    float CHROMA_BLUR, CHROMA_TAIL, SATURATION, HUE, GK_GRADE, LV_BLACK, LV_WHITE, S_LOW, S_HIGH, GAMMA_IN;
    float WP_R, WP_G, WP_B, GK_BEAM, VERT_BLUR, BEAM_DARK, BEAM_BRIGHT, GK_GLOW, GLOW, GLOW_R;
    float GK_RGB, MASK_PITCH, MASK_SIZE, CONVERGE, GK_POST, RGB_BLUR_X, RGB_BLUR_Y, KNEE, FINAL_BLUR, BRIGHT;
    float GK_INFO, GK_SP1, GK_SP2, GK_SP3, GK_SP4, GK_SP5, GK_SP6, GK_SP7;
    float GK_SP9, GK_AG, AFTERGLOW, AG_TIME, AG_RED;
    float GK_SP10, GK_CURVE, CURVATURE, CORNER, VIGNETTE, MASK_CURVE;
    float PRESCALE;
    float GK_SP8, GK_GR, ST_DARK, ST_BRIGHT, ST_EDGE, MELT_START, MELT_END, MELT_DARK, MELT_BRIGHT, MELT_BLOB;
} global;
vec3 gk_toLinear(vec3 c) { return pow(clamp(c, 0.0, 1.0), vec3(2.2 * global.GAMMA_IN)) * vec3(global.WP_R, global.WP_G, global.WP_B); }
