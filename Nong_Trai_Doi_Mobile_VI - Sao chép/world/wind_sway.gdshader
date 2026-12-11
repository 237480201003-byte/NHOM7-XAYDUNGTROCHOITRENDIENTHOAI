shader_type canvas_item;

// Gió thổi cho cây cối pixel art: phần gốc đứng yên, càng lên ngọn càng lắc.
// Độ lệch được làm tròn theo từng pixel nên chuyển động vẫn "pixel art".
// Dùng tọa độ thế giới nên gió lan thành từng đợt qua cánh đồng.

uniform float base_y = 0.0;        // y cục bộ của gốc cây (chân)
uniform float sway_height = 48.0;  // chiều cao vùng bị gió lay (px)
uniform float amp = 2.0;           // biên độ lắc tối đa ở ngọn (px)
uniform float speed = 1.4;         // tốc độ gió
uniform float phase = 0.0;         // lệch pha riêng của từng cây
uniform float stiffness = 1.8;     // càng lớn thì thân/gốc càng cứng
uniform float flutter_amount = 0.15;
uniform float wind_scale = 1.0;   // hệ số gió chung theo thời tiết (bão > 1, tuyết < 1)

varying vec2 lpos;
varying vec2 wpos;
varying vec4 vcol;

void vertex() {
	lpos = VERTEX;
	wpos = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	vcol = COLOR;
}

void fragment() {
	float t = clamp((base_y - lpos.y) / sway_height, 0.0, 1.0);
	float w = pow(t, stiffness);

	float wave = sin(TIME * speed + phase + wpos.x * 0.011 + wpos.y * 0.007);
	float gust = sin(TIME * speed * 0.35 + wpos.x * 0.004 - wpos.y * 0.003);
	float flutter = sin(TIME * speed * 3.3 + phase * 2.0 + t * 6.0);

	float off = (wave * 0.6 + gust * 0.4 + flutter * flutter_amount) * amp * wind_scale * w;
	off = floor(off + 0.5);

	vec4 c = texture(TEXTURE, UV + vec2(off * TEXTURE_PIXEL_SIZE.x, 0.0));
	COLOR = c * vcol;
}
