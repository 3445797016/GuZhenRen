shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never;
uniform vec3 hue : source_color;

void fragment(){
	float t=TIME*.7;
	float x=abs(UV.x-.5)*2.;
	float cap=smoothstep(0.,.33,UV.y);
	float ring=length(vec2(x,(UV.y-.94)*13.));
	float shaft=exp(-x*x*11.)*(.58+.18*sin(t+UV.y*4.));
	float silk=pow(.5+.5*sin(UV.x*49.+2.*sin(UV.x*18.+t)+UV.y*1.3),5.);
	float foot=exp(-ring*3.)+.4*exp(-abs(ring-.64)*36.);
	ALBEDO=hue+vec3(.22)*exp(-x*10.);
	ALPHA=cap*(foot+shaft*(.58+.42*silk))*(1.-smoothstep(.96,1.,UV.y));
}
