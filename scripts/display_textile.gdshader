shader_type spatial;
render_mode cull_disabled;
// Static object-local textile detail. Preserve the imported palette atlas.
uniform vec4 textile_color : source_color = vec4(1.0);
uniform sampler2D palette_texture : source_color, filter_nearest, repeat_disable;
uniform bool use_palette = false;
uniform int textile_profile = 0; // hanging cloth, cushion, rug
uniform float detail_strength : hint_range(0.0, 0.15) = 0.07;
varying vec3 local_position;
varying vec3 local_normal;
void vertex() {
    local_position = VERTEX;
    local_normal = NORMAL;
}
float filtered_wave(float phase) {
    return sin(phase) * (1.0 - smoothstep(0.6, 2.5, fwidth(phase)));
}
void fragment() {
    vec3 base = textile_color.rgb;
    if (use_palette) {
        base *= texture(palette_texture, UV).rgb;
    }
    vec3 p = local_position;
    vec3 w = abs(normalize(local_normal));
    w /= max(w.x + w.y + w.z, 0.001);
    float weave = w.x * filtered_wave(p.y * 340.0) * filtered_wave(p.z * 320.0)
        + w.y * filtered_wave(p.x * 340.0) * filtered_wave(p.z * 320.0)
        + w.z * filtered_wave(p.x * 340.0) * filtered_wave(p.y * 320.0);
    float folds = 0.0;
    float rough = 0.88;
    if (textile_profile == 0) {
        folds = w.x * filtered_wave(p.z * 46.0 + sin(p.y * 13.0) * 0.35)
            + w.z * filtered_wave(p.x * 46.0 + sin(p.y * 13.0) * 0.35);
    } else if (textile_profile == 1) {
        folds = filtered_wave((p.x + p.y) * 38.0) * 0.22;
        rough = 0.92;
    } else {
        weave = filtered_wave(p.x * 480.0) * filtered_wave(p.z * 450.0);
        rough = 0.97;
    }
    ALBEDO = base * (1.0 + detail_strength * (weave * 0.35 + folds * 0.65));
    ROUGHNESS = rough;
    METALLIC = 0.0;
    SPECULAR = 0.22;
}
