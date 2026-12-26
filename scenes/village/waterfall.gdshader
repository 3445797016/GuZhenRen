shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
float streak(vec2 p){
	vec2 cell=floor(p);
	vec2 f=fract(p);
	f=f*f*(3.-2.*f);
	vec4 t=dot(cell,vec2(1.,37.))+vec4(0.,1.,37.,38.);
	vec4 n=fract(sin(t)*19647.34);
	return mix(mix(n.x,n.y,f.x),mix(n.z,n.w,f.x),f.y);
}
void fragment(){
	vec2 uv=UV;
	float t=TIME*1.4;
	float x=uv.x-.5+.014*sin(uv.y*10.-t);
	float mask=(1.-smoothstep(.16,.26+uv.y*.16,abs(x)))*smoothstep(0.,.12,uv.y);
	float flow=streak(vec2(uv.x*39.,uv.y*8.-t*6.));
	float lines=streak(vec2(uv.x*23.,uv.y*2.-t*3.));
	float foam=streak(vec2(uv.x*17.,uv.y*22.-t*4.));
	float mist=smoothstep(.75,1.,uv.y+foam*.14)*(1.-smoothstep(.27,.49,abs(x)));
	ALBEDO=mix(vec3(.22,.53,.61),vec3(.91,1.,1.),.25+flow*.64+mist*.35);
	ALPHA=clamp(mask*(.28+lines*.6+flow*.2)+mist*foam,0.,.96)*(1.-smoothstep(.93,1.,uv.y));
}
