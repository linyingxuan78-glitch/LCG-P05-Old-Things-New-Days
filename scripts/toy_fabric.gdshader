shader_type spatial;
// Shared normalized sphere coordinates keep the plush detail stable.
// Static shading only: no strand geometry, animation or displacement.
uniform vec4 fabric_color : source_color = vec4(0.65,0.47,0.32,1.0);
uniform int fabric_kind = 0;
uniform float detail_strength : hint_range(0.0,0.12) = 0.06;
uniform float fabric_roughness = 0.94;
uniform float patina_strength : hint_range(0.0,1.0) = 1.0;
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
    } else if (fabric_kind==3) {
        n=sin(p.x*53.0+p.z*43.0)*sin(p.y*53.0);
    }
    float stitch=0.0;
    if (fabric_kind==3) {
        float r=length(p.xy);
        float a=atan(p.y,p.x+0.00001);
        stitch=(1.0-smoothstep(0.012,0.028,abs(r-0.36)))*smoothstep(0.05,0.5,cos(a*14.0))*smoothstep(0.0,0.18,p.z);
    }
    float button_holes=0.0;
    if (fabric_kind==4) {
        float holes=min(length(p.xy-vec2(-0.14,0.0)),length(p.xy-vec2(0.14,0.0)));
        button_holes=(1.0-smoothstep(0.055,0.09,holes))*smoothstep(0.05,0.22,p.z);
    }
    // Filter fine fabric detail at a distance, leave permanent repair stitches.
    float footprint=max(length(dFdx(p)),length(dFdy(p)));
    n*=1.0-smoothstep(0.008,0.05,footprint);
    float dull=smoothstep(0.08,0.9,0.65*sin(p.x*8.0+p.y*7.0)+0.35*cos(p.z*11.0-p.y*5.0));
    float age=fabric_kind==4 ? 0.0 : patina_strength;
    vec3 shaded=fabric_color.rgb*(1.0+n*detail_strength)*(1.0-0.19*dull*age);
    shaded=mix(shaded,vec3(0.72,0.61,0.48),stitch*0.62);
    shaded*=1.0-button_holes*0.58;
    ALBEDO=clamp(shaded,vec3(0.0),vec3(1.0));
    ROUGHNESS=clamp(fabric_roughness+n*0.025,0.0,1.0);
    METALLIC=0.0;
    SPECULAR=0.25;
}
