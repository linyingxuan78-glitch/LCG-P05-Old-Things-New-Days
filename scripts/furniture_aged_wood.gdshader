shader_type spatial;
// Project-authored static furniture finish, separate from shop fixtures.
// Local-space grain, stylized knots and restrained paint wear.
// No texture dependencies, emission, displacement or time.
uniform vec4 wood_color : source_color = vec4(0.76,0.60,0.41,1.0);
uniform vec4 exposed_wood : source_color = vec4(0.60,0.43,0.28,1.0);
uniform float grain_strength : hint_range(0.0,0.15) = 0.09;
uniform float grain_frequency = 75.0;
uniform float finish_roughness = 0.72;
uniform float paint_wear : hint_range(0.0,0.5) = 0.0;
uniform float patina_strength : hint_range(0.0,1.0) = 1.0;
uniform vec3 surface_center = vec3(0.0);
uniform vec3 half_extent = vec3(0.25);
varying vec3 local_pos;
varying vec3 local_normal;
void vertex() {
    local_pos=VERTEX;
    local_normal=NORMAL;
}
void fragment() {
    vec3 p=local_pos;
    vec3 n=abs(normalize(local_normal));
    // Give horizontal boards a longitudinal X grain; upright faces use Y.
    float crossgrain=mix(p.x+p.z*0.17,p.z,n.y);
    float along=mix(p.y,p.x,n.y);
    float bend=1.6*sin(along*9.0)+0.65*sin(along*23.0+crossgrain*14.0);
    float lane=crossgrain*grain_frequency+bend;
    // Attenuate subpixel grain instead of letting fine lines shimmer at distance.
    float fine_lane=lane*1.73+along*12.0;
    float grain=sin(lane)*0.65*(1.0-smoothstep(0.65,3.14,fwidth(lane)))
        +sin(fine_lane)*0.35*(1.0-smoothstep(0.65,3.14,fwidth(fine_lane)));
    float knots=pow(max(0.0,sin(along*17.0+crossgrain*22.0)),6.0)*0.35;
    vec3 wood=wood_color.rgb*(1.0+grain_strength*(grain-knots));
    vec3 q=abs(p-surface_center)/max(half_extent,vec3(0.001));
    float edge=smoothstep(0.84,0.99,max(min(q.x,q.y),max(min(q.x,q.z),min(q.y,q.z))));
    float irregular=sin(p.x*83.0+sin(p.y*29.0))*sin(p.z*69.0+p.y*57.0);
    float chip=paint_wear*edge*smoothstep(0.15,0.7,irregular);
    vec3 undercoat=exposed_wood.rgb*(1.0+grain*0.08);
    // Bare wood also develops uneven dulling; grain and paint chips stay.
    float dull=smoothstep(0.15,0.9,0.6*sin(along*12.0+crossgrain*17.0)+0.4*cos(along*19.0-crossgrain*8.0));
    float rub=edge*smoothstep(-0.2,0.8,sin(along*27.0+crossgrain*31.0));
    vec3 aged=mix(wood,undercoat,chip)*(1.0-0.18*dull*patina_strength);
    ALBEDO=clamp(aged+vec3(edge*0.012+rub*0.045*patina_strength),vec3(0.0),vec3(1.0));
    ROUGHNESS=clamp(finish_roughness+grain*0.018+edge*0.045+chip*0.12+dull*0.05*patina_strength,0.0,1.0);
    METALLIC=0.0;
    SPECULAR=0.43;
}
