shader_type spatial;
// Static, low-contrast stylized cloth weave. No animated effects,
// external textures, displacement or emission.
uniform vec4 cloth_color : source_color = vec4(0.85,0.76,0.6,1.0);
uniform float weave_strength : hint_range(0.0,0.10) = 0.045;
uniform float weave_scale : hint_range(5.0,100.0) = 48.0;
uniform int cloth_pattern = 0;
varying vec3 local_pos;
void vertex() { local_pos = VERTEX; }
void fragment() {
    float vertical = sin((local_pos.x+local_pos.z)*weave_scale);
    float horizontal = sin(local_pos.y*weave_scale*0.85);
    float weave = vertical*horizontal;
    float stripe = cloth_pattern == 1 ? 0.5*sin(local_pos.y*35.0) : 0.0;
    ALBEDO = cloth_color.rgb*(1.0+weave_strength*(weave+stripe));
    ROUGHNESS = 0.86;
    METALLIC = 0.0;
    SPECULAR = 0.35;
}
