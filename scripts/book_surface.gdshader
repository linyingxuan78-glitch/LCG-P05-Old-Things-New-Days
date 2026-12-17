shader_type spatial;
// Original static book materials. Geometry and inventory IDs are unchanged.
uniform vec4 tint : source_color = vec4(0.6,0.45,0.3,1.0);
uniform vec4 ornament : source_color = vec4(0.8,0.7,0.45,1.0);
uniform int book_role = 0;
uniform int motif_id = 1;
uniform float finish_roughness = 0.8;
uniform float patina_strength : hint_range(0.0,1.0) = 1.0;
uniform vec3 half_extent = vec3(0.01,0.06,0.04);
varying vec3 local_pos;
void vertex() { local_pos=VERTEX; }
void fragment() {
    vec3 p=local_pos;
    vec3 q=p/max(half_extent,vec3(0.0001));
    // Compute pixel footprints outside material-role branches.
    float page_phase=p.x*3300.0;
    float cover_phase_y=p.y*550.0;
    float cover_phase_xz=(p.x+p.z)*510.0;
    float page_detail=1.0-smoothstep(0.65,3.14,fwidth(page_phase));
    float cover_detail=1.0-smoothstep(0.65,3.14,max(fwidth(cover_phase_y),fwidth(cover_phase_xz)));
    float grain=0.0;
    float decoration=0.0;
    float edge=smoothstep(0.82,0.99,max(abs(q.y),abs(q.z)));
    if (book_role==0) {
        // Page layers run across the thickness axis; slight edge discoloration.
        grain=sin(page_phase)*0.045*page_detail;
        grain-=edge*0.035;
    } else if (book_role==1 || book_role==2) {
        grain=sin(cover_phase_y)*sin(cover_phase_xz)*0.035*cover_detail;
        float border=1.0-smoothstep(0.012,0.035,abs(max(abs(q.y),abs(q.z))-0.80));
        if (book_role==1) { decoration=border*0.35; }
        if (book_role==2) { decoration=(1.0-smoothstep(0.02,0.05,abs(abs(q.y)-0.60)))*0.28; }
    } else {
        // Original abstract cover art, no existing comics or book illustrations.
        vec2 uv=vec2(q.z,q.y);
        float motif=0.0;
        if (motif_id==1) {
            motif=1.0-smoothstep(0.06,0.13,abs(abs(uv.x)+abs(uv.y)-0.75));
        } else if (motif_id==2) {
            motif=1.0-smoothstep(0.05,0.14,abs(length(uv)-0.53));
        } else if (motif_id==3) {
            motif=smoothstep(0.35,0.65,sin(uv.x*7.0)*sin(uv.y*7.0));
        } else if (motif_id==4) {
            motif=1.0-smoothstep(0.04,0.12,abs(uv.y-0.35*sin(uv.x*4.0)));
        } else {
            motif=1.0-smoothstep(0.04,0.12,abs(max(abs(uv.x),abs(uv.y))-0.55));
        }
        decoration=motif*0.65;
    }
    // Cover handling and corner rub, independent of original motifs.
    // Page yellowing is permanent and intentionally not altered by care.
    float dull=smoothstep(0.1,0.85,0.65*sin(q.y*4.0+q.z*3.0)+0.35*cos(q.y*7.0-q.z*2.0));
    float rub=edge*smoothstep(-0.15,0.8,sin(q.y*8.0+q.z*7.0));
    float age=book_role==0 ? 0.0 : patina_strength;
    vec3 pigment=mix(tint.rgb*(1.0+grain),ornament.rgb,decoration);
    ALBEDO=clamp(pigment*(1.0-0.20*dull*age)+vec3(rub*0.04*age),vec3(0.0),vec3(1.0));
    ROUGHNESS=clamp(finish_roughness+(book_role==0 ? edge*0.025 : abs(grain)*0.12),0.0,1.0);
    METALLIC=0.0;
    SPECULAR=0.35;
}
