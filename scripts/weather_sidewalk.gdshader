shader_type spatial;
// Original static dry/damp pavement on existing sidewalk geometry.
// No reflections, time, texture reads, extra lights or vertex displacement.
uniform vec4 surface_tint : source_color = vec4(0.7765, 0.7451, 0.6902, 1.0);
uniform bool rainy = false;
varying vec3 pavement_local;
void vertex() {
    pavement_local = VERTEX;
}
void fragment() {
    // Broad stationary irregular patches, avoiding dense repeating lines.
    float patch = 0.5 + 0.5 * sin(pavement_local.x * 1.35 + sin(pavement_local.z * 1.8)) * cos(pavement_local.z * 1.12 + 0.6 * sin(pavement_local.x * 0.82));
    float shade = rainy ? mix(0.89, 1.0, patch) : mix(0.96, 1.04, patch);
    ALBEDO = surface_tint.rgb * shade;
    ROUGHNESS = rainy ? mix(0.68, 0.76, patch) : 0.88;
    METALLIC = 0.0;
    SPECULAR = 0.35;
}
