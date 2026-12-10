shader_type spatial;
// Original, static, local-space wood grain. No textures, TIME,
// screen reads, transparency, vertex displacement or animation.
uniform vec4 wood_color : source_color = vec4(0.7451, 0.6314, 0.4314, 1.0);
uniform float grain_strength : hint_range(0.0, 0.15) = 0.09;
varying vec3 board_local;

void vertex() {
    board_local = VERTEX;
}

void fragment() {
    // Broad longitudinal grain in local shelf coordinates. Vary the
    // phase gently along X, avoiding dense screen-space patterns.
    float lane = board_local.z * 28.0 + board_local.y * 24.0;
    float grain = sin(lane + 0.8 * sin(board_local.x * 3.0));
    float secondary = sin(lane * 1.7 + board_local.x * 1.4);
    float shade = 1.0 + grain_strength * (grain * 0.7 + secondary * 0.3);
    ALBEDO = wood_color.rgb * shade;
    ROUGHNESS = 0.78;
    METALLIC = 0.0;
    SPECULAR = 0.5;
}
