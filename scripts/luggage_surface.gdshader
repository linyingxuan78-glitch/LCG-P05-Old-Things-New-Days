shader_type spatial;
// Original static material detail. No external images, time, emission,
// transparency, displacement or screen reads. Local coordinates only.
uniform vec4 base_tint : source_color = vec4(0.58,0.40,0.28,1.0);
uniform float finish_roughness = 0.78;
uniform float finish_metallic = 0.0;
// Patina is removable; leather grain, woven pattern and shell tint are not.
uniform float patina_strength : hint_range(0.0,1.0) = 1.0;
uniform int finish_kind = 0;
uniform float detail_strength : hint_range(0.0,0.12) = 0.07;
uniform vec3 half_extent = vec3(0.2,0.2,0.1);
varying vec3 local_pos;
void vertex() { local_pos=VERTEX; }
float grain_hash(vec3 p) {
    return fract(sin(dot(p,vec3(12.9898,78.233,37.719)))*43758.5453);
}
void fragment() {
    vec3 p=local_pos;
    vec3 q=abs(p)/max(half_extent,vec3(0.001));
    float edges=max(min(q.x,q.y),max(min(q.x,q.z),min(q.y,q.z)));
    float worn=smoothstep(0.82,0.99,edges);
    float grain=0.0;
    if (finish_kind==0) {
        // Irregular leather-like stippling, deliberately subtle.
        grain=grain_hash(floor(p*150.0))*2.0-1.0;
        grain=grain*0.6+0.4*sin(p.x*65.0+sin(p.y*53.0)+p.z*41.0);
    } else if (finish_kind==1) {
        grain=sin((p.x+p.z)*130.0)*sin(p.y*125.0);
    } else if (finish_kind==2) {
        grain=0.4*sin(p.y*125.0+sin(p.x*25.0));
    } else if (finish_kind==3) {
        grain=sin((p.x+p.z)*100.0)*0.55;
    } else {
        grain=0.5*sin(p.y*90.0)*sin(p.x*70.0+p.z*70.0);
    }
    // Larger broken rub patches at the edges remain legible from shop distance.
    // Fabric keeps its weave and uses a softer contrast than hard shells.
    float patch=smoothstep(-0.35,0.85,sin(p.x*29.0+p.y*37.0+p.z*19.0)+0.30*sin(p.z*43.0+p.y*11.0));
    float rub=worn*patch;
    float wear=detail_strength*worn*0.65+patina_strength*rub*(finish_kind==1 ? 0.035 : 0.09);
    float handling=smoothstep(0.35,0.90,sin(p.x*19.0+p.z*22.0)*sin(p.y*27.0));
    vec3 body=base_tint.rgb*(1.0+detail_strength*grain);
    body=mix(body,body*0.85+vec3(0.018),patina_strength*handling*0.5);
    ALBEDO=clamp(body+vec3(wear),vec3(0.0),vec3(1.0));
    ROUGHNESS=clamp(finish_roughness+0.055*worn+patina_strength*rub*0.08,0.0,1.0);
    METALLIC=finish_metallic;
    SPECULAR=0.42;
}
