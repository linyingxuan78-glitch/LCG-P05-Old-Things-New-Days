shader_type spatial;
// Shared normalized sphere coordinates keep the plush detail stable.
// Static shading only: no strand geometry, animation or displacement.
uniform vec4 fabric_color : source_color = vec4(0.65,0.47,0.32,1.0);
uniform int fabric_kind = 0;
uniform float detail_strength : hint_range(0.0,0.12) = 0.06;
uniform float fabric_roughness = 0.94;
varying vec3 local_pos;
void vertex() { local_pos=VERTEX; }
void fragment() {
    vec3 p=local_pos;
    float n=0.0;
    if (fabric_kind==0) {
        n=(sin(p.x*71.0+sin(p.y*52.0))*sin(p.z*67.0+p.y*39.0))*0.7;
        n+=sin((p.x+p.y+p.z)*115.0)*0.3;
    } else if (fabric_kind==1) {
        n=sin(p.x*82.0+p.z*25.0)*sin(p.y*85.0+p.z*29.0);
    } else if (fabric_kind==2) {
        n=sin(p.y*55.0)*0.75+sin(p.x*84.0)*0.25;
    } else {
        n=sin(p.x*53.0+p.z*43.0)*sin(p.y*53.0);
    }
    ALBEDO=clamp(fabric_color.rgb*(1.0+n*detail_strength),vec3(0.0),vec3(1.0));
    ROUGHNESS=clamp(fabric_roughness+n*0.025,0.0,1.0);
    METALLIC=0.0;
    SPECULAR=0.25;
}
