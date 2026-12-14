// Card (quad) shader for the small layers of an effect: flashes, sparks, embers.
// facing 0: billboard toward the camera, spun by the particle angle.
// facing 1: stretched along the particle's Y axis (turn on Align Y in the process
//           material so Y follows velocity) and turned to face the camera around it.
// The mask is cut with a hard step (toon edge) plus a hot core; colour comes from
// the particle colour / colour ramp, brightness above 1 feeds Glow.
shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never, shadows_disabled;

#include "vfx_card.gdshaderinc"
