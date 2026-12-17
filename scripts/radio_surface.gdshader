shader_type spatial;
// Original static radio surfaces. No external texture, animation or emission.
uniform vec4 tint : source_color = vec4(0.55,0.37,0.25,1.0);
uniform int finish_kind = 0;
uniform float finish_roughness = 0.65;
uniform float finish_metallic = 0.0;
// Condition-dependent surface patina, independent of the authored wood grain.
uniform float patina_strength : hint_range(0.0,1.0) = 1.0;
uniform vec3 half_extent = vec3(0.15,0.08,0.06);
varying vec3 local_pos;
void vertex() { local_pos=VERTEX; }
void fragment() {
    vec3 p=local_pos;
    vec3 q=abs(p)/max(half_extent,vec3(0.001));
    float edge=smoothstep(0.82,0.99,max(min(q.x,q.y),max(min(q.x,q.z),min(q.y,q.z))));
    float brushed_phase=(p.x+p.z)*145.0;
    float brushed_detail=1.0-smoothstep(0.65,3.14,fwidth(brushed_phase));
    float grille_detail=1.0-smoothstep(0.65,3.14,max(fwidth(p.x*165.0),fwidth(p.y*165.0)));
    float detail=0.0;
    if (finish_kind==0) {
        float lane=(p.y+p.z)*105.0+1.4*sin(p.x*21.0);
        detail=0.68*sin(lane)+0.32*sin(lane*1.6+p.x*8.0);
    } else if (finish_kind==1) {
        detail=0.45*sin(p.x*55.0+sin(p.y*38.0))*sin(p.z*65.0+p.y*20.0);
    } else if (finish_kind==2) {
        detail=sin(brushed_phase)*0.6*brushed_detail;
    } else {
        detail=sin(p.x*165.0)*sin(p.y*165.0)*grille_detail;
    }
    float amount=finish_kind==0 ? 0.09 : (finish_kind==3 ? 0.12 : 0.045);
    // Broad irregular edge rub and dull handling patches; no time/noise shimmer.
    // The grille is never treated as a polished cabinet.
    float rub=edge*smoothstep(-0.2,0.8,sin(p.x*31.0+p.y*23.0+p.z*17.0)+0.35*sin(p.y*51.0));
    float handling=smoothstep(0.3,0.9,sin(p.x*18.0+p.z*21.0)*sin(p.y*29.0+p.x*13.0));
    float age=finish_kind==3 ? 0.0 : patina_strength;
    vec3 body=tint.rgb*(1.0+detail*amount);
    body=mix(body,body*0.83+vec3(0.025),age*handling*0.55);
    ALBEDO=clamp(body+vec3(edge*0.025+age*rub*0.085),vec3(0.0),vec3(1.0));
    ROUGHNESS=clamp(finish_roughness+edge*0.06+age*(rub*0.09+handling*0.035)+(finish_kind==2 ? detail*0.025 : 0.0),0.0,1.0);
    METALLIC=finish_metallic;
    SPECULAR=0.42;
}
