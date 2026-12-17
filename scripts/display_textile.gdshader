shader_type spatial;
render_mode cull_disabled;
// Static object-local textile detail. Preserve the imported palette atlas.
uniform vec4 textile_color : source_color = vec4(1.0);
uniform sampler2D palette_texture : source_color, filter_nearest, repeat_disable;
uniform bool use_palette = false;
uniform int textile_profile = 0; // hanging cloth, cushion, flat rug, rolled rug
uniform float detail_strength : hint_range(0.0, 0.15) = 0.07;
uniform vec3 surface_origin = vec3(0.0);
uniform vec3 surface_extent = vec3(1.0);
uniform float seam_strength : hint_range(0.0, 0.16) = 0.0;
uniform float crease_strength : hint_range(0.0, 0.12) = 0.0;
uniform float patina_strength : hint_range(0.0,1.0) = 1.0;
uniform vec4 variant_color : source_color = vec4(1.0);
uniform float variant_mix : hint_range(0.0, 1.0) = 0.0;
uniform int variant_pattern = 0;
varying vec3 local_position;
varying vec3 local_normal;
void vertex() {
    local_position = VERTEX;
    local_normal = NORMAL;
}
float filtered_wave(float phase) {
    return sin(phase) * (1.0 - smoothstep(0.6, 2.5, fwidth(phase)));
}
float soft_line(float distance_to_line, float half_width) {
    float aa = max(fwidth(distance_to_line), 0.001);
    return 1.0 - smoothstep(half_width, half_width + aa, distance_to_line);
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
    } else if (textile_profile == 2) {
        weave = filtered_wave(p.x * 480.0) * filtered_wave(p.z * 450.0);
        rough = 0.97;
    } else {
        weave = filtered_wave(p.y * 440.0) * (w.x * filtered_wave(p.z * 450.0) + w.z * filtered_wave(p.x * 450.0));
        rough = 0.97;
    }
    // Indexed surface bounds exclude the original shared rack vertices.
    // This is surface shading, not displacement or physical cloth simulation.
    vec3 q = clamp((p - surface_origin) / max(surface_extent, vec3(0.001)), vec3(0.0), vec3(1.0));
    float seam = 0.0;
    float crease = 0.0;
    if (textile_profile == 0) {
        // Quiet double hem near the bottom; fade the stitches at distance.
        float thread = 0.5 + 0.5 * filtered_wave((p.x + p.z) * 540.0);
        float hem = soft_line(abs(q.y - 0.055), 0.012);
        float hem_top = soft_line(abs(q.y - 0.095), 0.008);
        seam = (hem * (0.5 + 0.5 * thread) + hem_top * 0.45) * (1.0 - w.y);
        crease = max(0.0, -folds) * smoothstep(0.06, 0.26, q.y) * (1.0 - smoothstep(0.74, 1.0, q.y));
    } else if (textile_profile == 1) {
        // The audited pillow is a thin Z-axis cushion: perimeter seam.
        float side = 1.0 - smoothstep(0.38, 0.88, w.z);
        seam = soft_line(abs(q.z - 0.5), 0.024) * side;
        crease = side * (0.35 + 0.35 * max(0.0, -folds));
    } else if (textile_profile == 2) {
        // Subtle concentric textile border on the existing round rug.
        float radius = length((q.xz - vec2(0.5)) * 2.0);
        seam = soft_line(abs(radius - 0.88), 0.014) * w.y;
        crease = smoothstep(0.86, 1.0, radius) * w.y * 0.6;
    }
    if (textile_profile == 3) {
        // Rolled rug end: concentric layer shading plus a quiet bound edge.
        // Cylinder is real geometry; the wrapped layers are surface detail.
        float radius = length((q.xz - vec2(0.5)) * 2.0);
        float cap = smoothstep(0.65,0.95,w.y);
        seam = (0.5 + 0.5 * filtered_wave(radius * 37.6991)) * cap;
        crease = (1.0 - smoothstep(0.015,0.06,min(q.y,1.0-q.y))) * (1.0-cap);
    }
    float shade = clamp(1.0 + detail_strength * (weave * 0.35 + folds * 0.65)
        - seam_strength * seam - crease_strength * crease, 0.72, 1.10);
    // Broad motifs remain legible at shelf distance, unlike micro-weave.
    vec2 motif_uv = textile_profile == 2 ? q.xz : vec2(mix(q.x,q.z,w.x),q.y);
    float stripe_x = filtered_wave(motif_uv.x * 37.6991);
    float stripe_y = filtered_wave(motif_uv.y * 31.4159);
    float motif = 0.0;
    if (variant_pattern == 1) {
        motif = stripe_y * 0.12;
    } else if (variant_pattern == 2) {
        motif = (stripe_x + stripe_y + stripe_x * stripe_y) * 0.065;
    } else if (variant_pattern == 3) {
        motif = filtered_wave(length((motif_uv - vec2(0.5)) * 2.0) * 25.1327) * 0.13;
    }
    float value = dot(base, vec3(0.2126,0.7152,0.0722));
    vec3 recolor = variant_color.rgb * clamp(0.65 + value * 0.55,0.65,1.10);
    base = mix(base,recolor,variant_mix);
    // Separate broad handling dullness from the imported palette and motifs.
    float dull=smoothstep(0.12,0.85,0.65*sin(motif_uv.x*7.0+motif_uv.y*5.0)+0.35*cos(motif_uv.y*11.0-motif_uv.x*3.0));
    ALBEDO = base * shade * (1.0 + motif) * (1.0-0.17*dull*patina_strength);
    ROUGHNESS = rough;
    METALLIC = 0.0;
    SPECULAR = 0.22;
}
