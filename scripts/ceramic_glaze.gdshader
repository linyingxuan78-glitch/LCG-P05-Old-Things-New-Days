shader_type spatial;
uniform vec4 glaze_color : source_color = vec4(0.8,0.8,0.8,1.0);
uniform vec4 accent_color : source_color = vec4(0.3,0.3,0.3,1.0);
uniform float glaze_roughness = 0.4;
uniform int pattern_id = 0;
uniform vec3 pot_center = vec3(0.0);
uniform float pot_bottom = 0.0;
uniform float pot_height = 1.0;
varying vec3 local_pos;
void vertex() { local_pos = VERTEX; }
void fragment() {
    float y = clamp((local_pos.y-pot_bottom)/max(pot_height,0.001),0.0,1.0);
    vec2 p = local_pos.xz-pot_center.xz;
    float angle = atan(p.y,p.x+0.00001);
    float mask = 0.0;
    if (pattern_id == 1) {
        mask = smoothstep(0.46,0.62,y)*0.28;
    } else if (pattern_id == 2) {
        mask = (1.0-smoothstep(0.025,0.05,abs(y-0.72)))*0.8;
    } else if (pattern_id == 3) {
        float band = smoothstep(0.11,0.18,y)*(1.0-smoothstep(0.80,0.87,y));
        mask = band*smoothstep(0.35,0.65,sin(angle*5.0)*sin(y*15.0))*0.86;
    } else if (pattern_id == 4) {
        mask = smoothstep(0.55,0.85,sin(angle*11.0+sin(y*17.0))*sin(y*23.0))*0.36;
    } else {
        mask = (1.0-smoothstep(0.04,0.065,abs(y-0.35)))*0.75;
    }
    ALBEDO = mix(glaze_color.rgb,accent_color.rgb,mask);
    ROUGHNESS = glaze_roughness;
    METALLIC = 0.0;
    SPECULAR = 0.5;
}
