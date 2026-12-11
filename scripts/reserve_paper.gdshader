shader_type spatial;
// Original stationary kraft-paper finish for category-coloured reserve markers.
// Broad mottling and filtered fibres, no animation or texture dependencies.
uniform vec4 paper_color : source_color = vec4(0.73,0.64,0.48,1.0);
uniform float fibre_strength : hint_range(0.0,0.06) = 0.025;
varying vec3 local_p;
void vertex() {
    local_p = VERTEX;
}
void fragment() {
    float broad = sin(local_p.x*19.0 + sin(local_p.y*11.0)) * sin(local_p.z*17.0 + local_p.y*7.0);
    float phase = local_p.x*135.0 + local_p.y*85.0 + local_p.z*109.0;
    float filtered = 1.0-smoothstep(0.5,2.0,fwidth(phase));
    float fibre = sin(phase + 0.65*sin(local_p.y*44.0))*filtered;
    ALBEDO = paper_color.rgb*(1.0+0.035*broad+fibre_strength*fibre);
    ROUGHNESS = 0.94;
    METALLIC = 0.0;
    SPECULAR = 0.27;
}
