shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back;
// Static pane tint and restrained angle-dependent Fresnel approximation.
// No screen capture, refraction, emission, animation or real scene reflection.
uniform vec4 pane_tint : source_color = vec4(0.55, 0.79, 0.79, 0.24);
uniform float edge_strength : hint_range(0.0, 0.08) = 0.06;
uniform vec2 pane_half_extent = vec2(0.65, 1.45);
uniform bool side_pane = false;
uniform float fresnel_strength : hint_range(0.0, 0.08) = 0.05;
uniform float glass_roughness : hint_range(0.0, 1.0) = 0.16;
uniform float alpha_limit : hint_range(0.0, 0.5) = 0.42;
varying vec3 pane_local;

void vertex() {
    pane_local = VERTEX;
}

void fragment() {
    float horizontal = side_pane ? pane_local.z : pane_local.x;
    vec2 relative = abs(vec2(horizontal, pane_local.y)) / max(pane_half_extent, vec2(0.001));
    float edge = max(smoothstep(0.66, 1.0, relative.x), smoothstep(0.79, 1.0, relative.y));
    float facing = clamp(abs(dot(normalize(NORMAL), normalize(VIEW))), 0.0, 1.0);
    float grazing = pow(1.0 - facing, 3.0);
    ALBEDO = mix(pane_tint.rgb * (1.0 - edge * 0.08), vec3(0.88, 0.93, 0.94), grazing * fresnel_strength);
    ALPHA = clamp(pane_tint.a + edge * edge_strength + grazing * fresnel_strength, 0.0, alpha_limit);
    ROUGHNESS = glass_roughness;
    METALLIC = 0.0;
    SPECULAR = 0.5;
}
