shader_type spatial;
// Static, low-contrast stylized cloth weave. No animated effects,
// external textures, displacement or emission.
uniform vec4 cloth_color : source_color = vec4(0.85,0.76,0.6,1.0);
uniform float weave_strength : hint_range(0.0,0.10) = 0.045;
uniform float weave_scale : hint_range(5.0,100.0) = 48.0;
uniform int cloth_pattern = 0;
uniform float patina_strength : hint_range(0.0,1.0) = 1.0;
varying vec3 local_pos;
void vertex() { local_pos = VERTEX; }
void fragment() {
    float vphase=(local_pos.x+local_pos.z)*weave_scale;
    float hphase=local_pos.y*weave_scale*0.85;
    float vertical=sin(vphase);
    float horizontal=sin(hphase);
    float weave=vertical*horizontal*(1.0-smoothstep(0.65,3.14,max(fwidth(vphase),fwidth(hphase))));
    float stripe_phase=local_pos.y*35.0;
    float stripe=cloth_pattern==1 ? 0.5*sin(stripe_phase)*(1.0-smoothstep(0.65,3.14,fwidth(stripe_phase))) : 0.0;
    float dull=smoothstep(0.12,0.9,0.65*sin(local_pos.y*39.0+local_pos.x*17.0)+0.35*cos(local_pos.z*31.0-local_pos.y*21.0));
    ALBEDO = cloth_color.rgb*(1.0+weave_strength*(weave+stripe))*(1.0-0.19*dull*patina_strength);
    ROUGHNESS = 0.86;
    METALLIC = 0.0;
    SPECULAR = 0.35;
}
