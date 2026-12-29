shader_type canvas_item;
render_mode unshaded;
uniform vec3 tint : source_color = vec3(.18,.84,.72);
uniform float fill = 1.;
uniform float purified = 0.;
uniform float wall_stage = 0.;
uniform float stress = 0.;
uniform float awakened = 1.;

float hash(vec2 p) {
	vec3 a = fract(p.xyx * vec3(.1031,.1030,.0973));
	a += dot(a,a.yzx+33.33);
	return fract((a.x+a.y)*a.z);
}
float noise(vec2 p) {
	vec2 f = fract(p);
	vec2 i = floor(p);
	f = f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),
		mix(hash(i+vec2(0,1)),hash(i+1.),f.x),f.y);
}
float cloud(vec2 p) {
	return .57*noise(p)+.28*noise(p*2.13)+.15*noise(p*4.07);
}
void fragment(){
	float t=TIME*.32;
	vec2 p=UV-vec2(.5,.47);
	float horizon=.17-.205*fill;
	float y=p.y-horizon;
	vec3 pearl=vec3(1.,.91,.66);
	vec3 ink=vec3(.013,.05,.075);
	vec3 jade=mix(tint,vec3(.52,.66,.75),.09);
	float mist=cloud(vec2(p.x*5.+t*.11,p.y*9.));
	float beam=noise(vec2(p.x/(p.y+1.04)*22.+.2*t,t*.15));
	float arc=length(p*vec2(1.38,1.06)+vec2(0.,.115));
	float band=arc+.026*mist;
	float veil=exp(-abs(band-.665)*19.);
	float glow=exp(-abs(y)*6.8-abs(p.x)*2.);
	vec3 sky=ink+jade*(.035+.25*mist+.24*beam)*(.66+.7*p.y);
	sky+=jade*(veil*.39+.17*exp(-abs(band-.658)*290.));
	sky+=glow*(jade*.34+vec3(.10,.16,.16));
	sky+=pearl*pow(beam,4.)*.11;
	// Perspective compression towards the luminous inner wall.
	float depth=max(y,.001);
	vec2 uv=vec2(p.x*4.,2.75)/(depth+.085);
	vec2 flow=uv+vec2(t*.46,t*.81);
	float swell=cloud(flow*.66);
	float ripples=noise(uv*vec2(1.5,4.4)+vec2(swell*3.,-t*1.7));
	float ridge=abs(sin(uv.y*3.+swell*11.+ripples*1.4+t));
	float glint=pow(1.-ridge,5.)*smoothstep(.28,.89,ripples);
	float detail=noise(uv*vec2(3.,10.)+vec2(t,ripples+t));
	float path=exp(-abs(p.x+.09*(swell-.5))*8.);
	vec3 sea=ink+jade*(.06+.45*swell+.21*ripples+.12*detail-.32*depth);
	sea+=jade*.19*pow(ripples,4.);
	sea+=glow*(jade*.18+vec3(.14,.20,.18));
	sea+=pearl*(glint*(.21+path*1.15)*detail+path*.26*ripples);
	sea+=vec3(.98,.78,.36)*purified*(.25+.7*glint);
	vec3 col=mix(sky,sea,smoothstep(-.005,.005,y+.012*(mist-.5)));
	col+=vec3(.65,.95,.85)*exp(-abs(y+.012*(mist-.5))*140.)*(.16+.55*glow);
	col*=1.-.64*smoothstep(.28,.68,length(p));
	// 水膜流动、石膜斑点和晶膜裂纹只作用于空窍边缘。
	float rim = exp(-abs(band-.66)*15.);
	float sheen = .5+.5*sin(arc*280.+mist*17.-t*4.);
	if(wall_stage>=1.){
		float texture_mask = wall_stage<2. ? sheen : noise(p*108.);
		col += rim*texture_mask*vec3(.26,.33,.34);
	}
	if(wall_stage>=3.){
		float edge=abs(fract(p.y*10.+abs(p.x)*3.+cloud(p*31.)*.54)-.5);
		col+=rim*vec3(.23,.35,.4)*(.55+step(.5,fract(arc*55.)));
		col+=rim*pearl*(1.-smoothstep(.0,.025,edge))*stress*2.4;
	}
	col*=.33+.67*awakened;
	col*=.52+.48*smoothstep(.02,.26,UV.y)*smoothstep(.04,.29,1.-UV.y);
	COLOR=vec4(col,1.);
}
