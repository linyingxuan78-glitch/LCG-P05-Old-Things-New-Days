// Static visual-only contact mask for furniture display plinths.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled, cull_disabled;
uniform float strength : hint_range(0.0, 0.5) = 0.22;
void fragment() {
    vec2 p = (UV - vec2(0.5)) * 2.0;
    float falloff = 1.0 - smoothstep(0.15, 1.0, length(p));
    ALBEDO = vec3(0.12, 0.09, 0.065);
    ALPHA = falloff * strength;
}
