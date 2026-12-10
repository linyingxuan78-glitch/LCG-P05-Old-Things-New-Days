shader_type spatial;
// Original broad, stationary wear on existing folded cloth primitives.
// No fine weave, time, emission, displacement, transparency or texture reads.
uniform vec4 cloth_color : source_color = vec4(0.7294, 0.5961, 0.4627, 1.0);
varying vec3 cloth_local;
void vertex() {
    cloth_local = VERTEX;
}
void fragment() {
    float wear = 0.5 + 0.5 * sin(cloth_local.x * 10.0 + 0.7 * sin(cloth_local.z * 12.0));
    float edge = smoothstep(0.16, 0.27, abs(cloth_local.x));
    float faded = clamp(wear * 0.65 + edge * 0.35, 0.0, 1.0);
    ALBEDO = mix(cloth_color.rgb, vec3(0.85, 0.80, 0.72), faded * 0.12);
    ROUGHNESS = 0.90;
    METALLIC = 0.0;
    SPECULAR = 0.35;
}
