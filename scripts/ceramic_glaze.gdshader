shader_type spatial;
// Static decorative glaze and simulated crazing, not damaged geometry.
// Cylindrical ornament uses integer angular repetition for seam continuity.
uniform vec4 glaze_color : source_color = vec4(0.8,0.8,0.8,1.0);
uniform vec4 accent_color : source_color = vec4(0.3,0.3,0.3,1.0);
uniform float glaze_roughness = 0.4;
uniform float patina_strength : hint_range(0.0,1.0) = 1.0;
uniform int pattern_id = 0;
uniform float crackle_strength : hint_range(0.0,0.25) = 0.0;
uniform float glaze_variation : hint_range(0.0,0.15) = 0.06;
uniform float speckle_strength : hint_range(0.0,0.15) = 0.0;
uniform vec3 pot_center = vec3(0.0);
uniform float pot_bottom = 0.0;
uniform float pot_height = 1.0;
varying vec3 local_pos;
void vertex() { local_pos = VERTEX; }
void fragment() {
    float y = clamp((local_pos.y-pot_bottom)/max(pot_height,0.001),0.0,1.0);
    vec2 p = local_pos.xz-pot_center.xz;
    float angle = atan(p.y,p.x+0.00001);
    float rim = 1.0-smoothstep(0.012,0.032,abs(y-0.91));
    float base_band = 1.0-smoothstep(0.012,0.030,abs(y-0.12));
    float mask = 0.0;
    if (pattern_id == 1) {
        mask = smoothstep(0.46,0.62,y+0.035*sin(angle*3.0))*0.28+rim*0.12;
    } else if (pattern_id == 2) {
        mask = (1.0-smoothstep(0.025,0.05,abs(y-0.72)))*0.8+base_band*0.25;
    } else if (pattern_id == 3) {
        float band = smoothstep(0.16,0.22,y)*(1.0-smoothstep(0.76,0.82,y));
        float petals = sin(angle*5.0+0.55*sin(y*12.0))*sin(y*19.0);
        float stems = 1.0-smoothstep(0.045,0.14,abs(sin(angle*5.0+0.35*sin(y*15.0))));
        mask = band*(smoothstep(0.30,0.67,petals)*0.72+stems*0.23)+rim*0.65+base_band*0.55;
    } else if (pattern_id == 4) {
        mask = smoothstep(0.55,0.85,sin(angle*11.0+sin(y*17.0))*sin(y*23.0))*0.36;
    } else {
        float ring = 1.0-smoothstep(0.04,0.065,abs(y-0.35));
        float wave = 1.0-smoothstep(0.012,0.035,abs(y-0.68-0.055*sin(angle*6.0)));
        mask = ring*0.75+wave*0.48+rim*0.20;
    }
    // Warped periodic grid suggests fine glaze crazing without holes or displacement.
    float u = angle*1.9098593+0.18*sin(y*19.0+angle*3.0)+0.10*sin(angle*7.0);
    float v = y*9.0+0.23*sin(angle*4.0+y*11.0)+0.10*sin(angle*9.0);
    float line_u = abs(fract(u+0.5)-0.5);
    float line_v = abs(fract(v+0.5)-0.5);
    // Filter fine crazing as its periodic grid approaches the pixel footprint.
    float crackle_visibility = 1.0-smoothstep(0.12,0.5,max(fwidth(u),fwidth(v)));
    float crackle = (1.0-smoothstep(0.012,0.042,min(line_u,line_v)))*crackle_strength*crackle_visibility;
    float pooled = 0.55*sin(angle*3.0+y*8.0)+0.45*sin(y*22.0+sin(angle*5.0));
    float fleck_phase_a=angle*29.0+y*101.0;
    float fleck_phase_b=angle*19.0-y*137.0;
    float fleck_visibility=1.0-smoothstep(0.65,3.14,max(fwidth(fleck_phase_a),fwidth(fleck_phase_b)));
    float flecks = smoothstep(0.78,0.96,sin(fleck_phase_a)*sin(fleck_phase_b))*speckle_strength*fleck_visibility;
    vec3 pigment = mix(glaze_color.rgb,accent_color.rgb,clamp(mask,0.0,0.92));
    pigment *= 1.0+glaze_variation*pooled;
    // Removable dull surface patches, separate from permanent glaze ornament,
    // crazing and speckle. Matte styles remain matte after care.
    float haze=smoothstep(0.05,0.82,0.65*sin(angle*3.0+y*12.0)+0.35*cos(angle*5.0-y*19.0));
    vec3 glazed=mix(pigment,accent_color.rgb,clamp(crackle+flecks,0.0,0.3));
    ALBEDO = clamp(glazed*(1.0-0.19*haze*patina_strength),vec3(0.0),vec3(1.0));
    ROUGHNESS = clamp(glaze_roughness+glaze_variation*pooled*0.45+crackle*0.12+flecks*0.18+haze*0.12*patina_strength,0.0,1.0);
    METALLIC = 0.0;
    SPECULAR = 0.5;
}
