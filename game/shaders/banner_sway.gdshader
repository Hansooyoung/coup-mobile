shader_type canvas_item;

uniform float speed : hint_range(0.2, 6.0) = 1.8;
uniform float amplitude : hint_range(0.0, 12.0) = 3.0;

void vertex() {
	VERTEX.x += sin(TIME * speed + UV.y * 5.0) * amplitude * UV.y;
}
