// Alpha-blended version of vfx_card for dust and smoke puffs (not glowing).
// Use `shade` for a two-tone toon look: light top, darker bottom.
shader_type spatial;
render_mode blend_mix, unshaded, cull_disabled, depth_draw_never, shadows_disabled;

#include "vfx_card.gdshaderinc"
