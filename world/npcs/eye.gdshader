shader_type spatial;

uniform vec4 eye_color : source_color = vec4(1.0);
uniform float angle : hint_range(-1.0, 1.0) = 0.3;
uniform float cut_height : hint_range(-0.1, 0.1) = 0.02;

varying vec3 local_position;

void vertex() {
    local_position = VERTEX;
}

void fragment() {
    if (local_position.z > local_position.x * angle + cut_height) {
        discard;
    }

    ALBEDO = eye_color.rgb;
}