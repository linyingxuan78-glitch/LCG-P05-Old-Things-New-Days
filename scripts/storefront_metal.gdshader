shader_type spatial;
// Static aged brass on two existing window crossbars; no animated shine.
uniform vec4 brass_color : source_color = vec4(0.7451, 0.6314, 0.4314, 1.0);
varying vec3 metal_local;
void vertex() {
    metal_local = VERTEX;
}
void fragment() {
    float variation = 0.65 * sin(metal_local.x * 13.0) + 0.35 * sin(metal_local.x * 23.0 + metal_local.y * 16.0);
    ALBEDO = brass_color.rgb * (1.0 + variation * 0.08);
    METALLIC = 0.35;
    ROUGHNESS = 0.62 + variation * 0.06;
    SPECULAR = 0.5;
}
