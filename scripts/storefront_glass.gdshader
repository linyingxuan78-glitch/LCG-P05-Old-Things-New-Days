shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back;
// Original static edge tint for the two existing storefront panes.
// No screen/depth texture, refraction, reflection capture or time uniform.
uniform vec4 pane_tint : source_color = vec4(0.55, 0.79, 0.79, 0.24);
uniform float edge_strength : hint_range(0.0, 0.08) = 0.06;
varying vec3 pane_local;

void vertex() {
    pane_local = VERTEX;
}

void fragment() {
    float edge_x = smoothstep(0.43, 0.65, abs(pane_local.x));
    float edge_y = smoothstep(1.15, 1.45, abs(pane_local.y));
    float edge = max(edge_x, edge_y);
    ALBEDO = pane_tint.rgb * (1.0 - edge * 0.08);
    ALPHA = clamp(pane_tint.a + edge * edge_strength, 0.0, 0.42);
    ROUGHNESS = 0.16;
    METALLIC = 0.0;
    SPECULAR = 0.5;
}
