shader_type spatial;
// Stationary, distance-filtered textile appearance on rounded garment meshes.
// No texture reads, transparency, displacement, animation or emission.
uniform vec4 cloth_color : source_color = vec4(0.7294, 0.5961, 0.4627, 1.0);
uniform float weave_strength : hint_range(0.0, 0.05) = 0.025;
uniform float stitch_strength : hint_range(0.0, 0.12) = 0.07;
uniform int variant_pattern = 0;
uniform float care_wear : hint_range(0.0,1.0) = 1.0;
varying vec3 cloth_local;
varying vec3 cloth_normal;
void vertex() {
    cloth_local = VERTEX;
    cloth_normal = NORMAL;
}
float weave(vec2 p) {
    vec2 phase = p * 210.0;
    // Filter out the weave as the projected threads become subpixel.
    float filter_width = max(fwidth(phase.x), fwidth(phase.y));
    float visibility = 1.0 - smoothstep(0.45, 2.0, filter_width);
    return sin(phase.x) * sin(phase.y) * visibility;
}
void fragment() {
    float wear = 0.5 + 0.5 * sin(cloth_local.x * 10.0 + 0.7 * sin(cloth_local.z * 12.0));
    float edge = smoothstep(0.16, 0.27, abs(cloth_local.x));
    float faded = clamp(wear * 0.65 + edge * 0.35, 0.0, 1.0);
    vec3 weight = abs(normalize(cloth_normal));
    weight /= max(weight.x + weight.y + weight.z, 0.001);
    float threads = weave(cloth_local.zy) * weight.x + weave(cloth_local.xz) * weight.y + weave(cloth_local.xy) * weight.z;
    // A broad fold ridge and quiet hem shading; actual fold normals come from mesh.
    float hem = smoothstep(0.156, 0.166, abs(cloth_local.z)) * (1.0 - smoothstep(0.173, 0.183, abs(cloth_local.z)));
    // Quiet stitched hems on the rounded upper surface only.
    // Derivative filtering removes tiny thread marks at distant camera views.
    float seam_distance = abs(abs(cloth_local.z) - 0.169);
    float seam_aa = max(fwidth(seam_distance), 0.0003);
    float seam = 1.0 - smoothstep(0.0012, 0.0012 + seam_aa, seam_distance);
    float stitch_phase = cloth_local.x * 420.0;
    float stitch_visibility = 1.0 - smoothstep(0.45, 2.0, fwidth(stitch_phase));
    float stitch = smoothstep(-0.20, 0.25, sin(stitch_phase)) * stitch_visibility;
    float top_face = smoothstep(0.6, 0.95, normalize(cloth_normal).y);
    float seam_end = 1.0 - smoothstep(0.225, 0.252, abs(cloth_local.x));
    float stitched_hem = seam * stitch * top_face * seam_end;
    float phase = cloth_local.x * 36.0;
    float stripe = sin(phase) * (1.0 - smoothstep(0.5,2.5,fwidth(phase)));
    float cross_phase = cloth_local.z * 42.0;
    float cross_stripe = sin(cross_phase) * (1.0 - smoothstep(0.5,2.5,fwidth(cross_phase)));
    float motif = variant_pattern == 1 ? stripe * 0.12 : (variant_pattern == 2 ? (stripe + cross_stripe + stripe * cross_stripe) * 0.065 : 0.0);
    // Broad uneven dulling is visible even on pale garments; preserve weave,
    // stitches and the authored colorway in every care state.
    float dull = smoothstep(0.18,0.90,0.60*sin(cloth_local.x*17.0+cloth_local.z*11.0)+0.40*cos(cloth_local.y*31.0-cloth_local.z*14.0));
    // Soft, large handling patches on the visible folded sides. The
    // side contribution avoids relying on tiny weave or top-only hems.
    // Keep the authored tint, seams, motifs and geometry in every care state.
    float side = 1.0 - smoothstep(0.20,0.80,abs(normalize(cloth_normal).y));
    float handling = smoothstep(-0.35,0.65,cos(cloth_local.x*9.0+cloth_local.z*7.0));
    float side_wear = side * (0.35+0.65*handling);
    vec3 pigment = mix(cloth_color.rgb,vec3(0.85,0.80,0.72),faded*0.24*care_wear);
    ALBEDO = pigment * (1.0-(0.20*dull+0.16*side_wear)*care_wear) * (1.0 + threads * weave_strength - hem * 0.045 + stitched_hem * stitch_strength + motif);
    ROUGHNESS = clamp(0.88 + 0.035*care_wear + threads * 0.02, 0.86, 0.95);
    METALLIC = 0.0;
    SPECULAR = 0.35;
}
