shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform vec3 hue : source_color;
uniform float strength = 1.0;

void fragment(){
	float x = UV.x * 86.0;
	float y = UV.y;
	float t = TIME * .85;
	float flow = x + .74*sin(y*5.4+t+x*.42)+.23*cos(y*9.0-t*1.5);
	float ribbons = pow(.5+.5*cos(flow*2.5),6.0);
	float haze = .5+.5*sin(flow*.42+y*3.0+t);
	float fade = smoothstep(.02,.44,y+.13*haze)*smoothstep(.0,.06,min(UV.x,1.0-UV.x));
	ALBEDO = mix(hue,vec3(1.0),.32*ribbons)+hue*.26*haze;
	ALPHA = strength*fade*(.13+.18*haze+.27*ribbons);
}
