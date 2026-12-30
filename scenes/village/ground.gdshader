shader_type spatial;
render_mode unshaded, cull_disabled;
uniform sampler2D tiles : source_color, filter_linear_mipmap;
uniform vec4 roads[24];
uniform float widths[24];
uniform vec2 stream[7];
varying vec2 ground;
varying vec3 weights;
float strip(vec2 p, vec2 a, vec2 b){
	vec2 ab=b-a;
	return length(p-a-ab*clamp(dot(p-a,ab)/dot(ab,ab),0.,1.));
}
void vertex(){
	ground=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;
	vec2 p=ground;
	float paving=9.;
	float earth=9.;
	for(int i=0; i<24; i++){
		if(widths[i]<=0.) break;
		float d=strip(p,roads[i].xy,roads[i].zw)-widths[i]*.5;
		if(i==4 || i==6 || i==9 || i==10 || i==11 || i==13 || i>=15) earth=min(earth,d);
		else paving=min(paving,d);
	}
	float water=9.;
	for(int i=0;i<6;i++){
		water=min(water,strip(p,stream[i],stream[i+1]));
	}
	if(p.y>50. && p.x<16.){
		water=abs(p.y-79.0+sin(p.x*.36)*.75);
		paving=max(paving,1.8-water);
	}
	weights=vec3(clamp(paving,-2.,2.),clamp(earth,-2.,2.),min(water,4.));
	VERTEX.y=-0.085*p.y;
}
vec3 tile(vec2 p,vec2 off){
	vec2 uv=p/4.8;
	vec2 folded=1.-abs(fract(uv*.5)*2.-1.);
	return textureGrad(tiles,off+0.009+folded*.482,dFdx(uv)*.482,dFdy(uv)*.482).rgb;
}
void fragment(){
	vec2 p=ground;
	vec3 grass=tile(p,vec2(0))*vec3(.69,.9,.92);
	vec3 stone=tile(p,vec2(.5,.0));
	vec3 earth=tile(p,vec2(0,.5));
	vec3 rock=tile(p,vec2(.5,.5));
	float noise=grass.g-.29;
	// Keep the washes broader than the individual cobbles.
	float wash=sin(p.x*.38+p.y*.14)*sin(p.y*.47-p.x*.11);
	grass=mix(grass,vec3(.21,.30,.24),.31)+vec3(.035,.027,.008)*wash;
	stone=mix(stone,vec3(.43,.44,.39),.28+.06*wash);
	earth=mix(earth,vec3(.46,.38,.25),.24);
	float cave=step(50.,p.y);
	vec3 base=mix(grass,rock,cave);
	base=mix(base,earth,1.-smoothstep(-.42,.6,weights.y+noise*1.7));
	base=mix(base,stone,1.-smoothstep(-.32,.43,weights.x+noise*1.45+wash*.16));
	float wet=weights.z+noise*.8;
	base=mix(base,rock,1.-smoothstep(1.05,1.65,wet));
	float wave=sin(p.y*19.-TIME*4.+sin(4.*p.x+TIME)+noise*7.)*sin(4.3*p.x+TIME+sin(p.y*6.));
	vec3 river=mix(rock*vec3(.45,.91,1.2),vec3(.16,.40,.39),.52)+wave*.045;
	river+=vec3(.18,.23,.19)*smoothstep(.72,1.,wave+noise);
	float foam = 1.-smoothstep(.025,.12,abs(wet-.84+.07*wave));
	river+=vec3(.19,.24,.21)*foam*smoothstep(-.4,.55,wave+noise*1.7);
	float ring=fract(TIME*.54);
	float ripple=abs(length((p-vec2(34.,-24.))*vec2(1.,1.25))-ring*1.32);
	river+=vec3(.27,.39,.42)*(1.-smoothstep(.02,.08,ripple))*(1.-ring);
	float tunnel=strip(p,vec2(35.,-23.),vec2(35.,-17.));
	base=mix(base,earth*vec3(.91,.59,.44),1.-smoothstep(.52,1.16,tunnel+noise*.65));
	base=mix(base,river,1.-smoothstep(.85,1.15,wet));
	float light=.93+.06*sin(.93*p.x+p.y*.6)+.06*sin(p.y*1.6-.8*p.x);
	base*=mix(vec3(.94,1.,1.02)*light,vec3(.43,.77,.88),cave);
	float radius=length(p-vec2(0,3.35));
	float rings=1.-smoothstep(.0,.035,min(abs(radius-2.98),abs(radius-3.14)));
	float moon=max(length(p-vec2(0.,3.35))-1.62,1.67-length(p-vec2(.52,2.95)));
	base=mix(base,vec3(.93,.77,.45),.48*max(rings,1.-smoothstep(-.01,.02,moon)));
	if(p.y>50. && p.x>16.){
		vec2 q=p-vec2(40.,72.);
		vec2 curl=vec2(sin(q.y*.97+noise),sin(q.x*.77+wash));
		float vein=sin(dot(q,vec2(.74,1.2))+noise*5.+curl.x+wash*2.);
		float wet_edge=smoothstep(.58,1.,vein+.2*wash);
		float shaft=1.-smoothstep(.7,7.,abs(q.x+q.y*.38+curl.y));
		float reach=1.-smoothstep(.83,1.3,length((q+curl)/vec2(16.,17.)));
		vec3 shale=rock*.46+earth*.18+stone*.12;
		base=shale*mix(vec3(.47,.68,.72),vec3(.86,1.,.94),shaft);
		base+=vec3(.015,.058,.058)*wet_edge*(.88+.12*sin(2.*TIME+q.y*3.));
		base+=vec3(.15,.084,.018)*(1.-smoothstep(.4,5.5,length(q-vec2(-5.,9.))));
		base*=.16+.84*reach;
	}else if(p.y>50.){
		float pool=1.-smoothstep(0.,4.3,abs(p.y-75.+sin(p.x*.92)));
		base+=pool*vec3(.04,.095,.17)*(.83+.17*sin(TIME*1.7+p.x));
		base*=1.-.78*smoothstep(.69,1.3,length((p-vec2(0.,79.))/vec2(11.,13.)));
	}
	ALBEDO=base;
}
