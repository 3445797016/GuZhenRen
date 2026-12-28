shader_type spatial;
render_mode unshaded, cull_disabled;
uniform sampler2D tiles : source_color, filter_linear_mipmap;
uniform vec3 tint : source_color;
uniform vec3 water : source_color;
uniform vec2 bridges;
uniform bool has_water;
uniform bool city;
uniform bool bone;
uniform bool sand;
uniform bool snow;
uniform bool mist;
uniform bool lava;
uniform bool island;
uniform vec4 pool;
uniform vec4 roads[10];
varying vec2 ground;
varying float distance_to_path;

void vertex(){
	ground = (MODEL_MATRIX * vec4(VERTEX,1.)).xz;
	VERTEX.y = -0.085 * ground.y;
	float dist = 12.;
	for(int i=0;i<10;i++){
		vec2 line = roads[i].zw-roads[i].xy;
		float size2 = dot(line,line);
		if(size2>0.01){
			vec2 d=ground-roads[i].xy;
			dist=min(dist,length(d-line*clamp(dot(d,line)/size2,0.,1.)));
		}
	}
	distance_to_path=dist;
}
vec3 tile(vec2 p,vec2 offset){
	vec2 q=1.-abs(fract(p*.5)*2.-1.);
	return textureGrad(tiles,offset+.012+q*.476,dFdx(p)*.476,dFdy(p)*.476).rgb;
}
void fragment(){
	vec2 p=ground;
	vec3 turf=tile(p/5.5,vec2(0.));
	vec3 path=tile(p/4.5,city?vec2(.5,0.):vec2(0.,.5));
	vec3 rock=tile(p/6.,vec2(.5,.5));
	float rough=turf.g-.24;
	vec3 base=mix(turf,tint,.28);
	if(bone) base=mix(rock,tint,.48);
	if(island) base=mix(path,tint,.59);
	if(snow) {
		base=mix(rock,tint,.78);
		path=mix(path,vec3(.58,.7,.78),.62);
	}
	if(sand){
		float dune=sin(p.y*4.+sin(p.x*.79)*2.+sin(p.y*.7));
		base=mix(rock,tint,.82)*(.96+.04*dune);
		path=mix(path,tint,.54);
	}
	if(city) base=mix(rock,path,.65);
	float shade=sin(p.x*.47+p.y*.2)*cos(p.y*.53+sin(p.x*.75));
	base=mix(base,path,1.-smoothstep(.65,1.65,distance_to_path+rough));
	base*=.97+.09*shade;
	if(has_water){
		float shore=abs(p.y)+.08*sin(p.x*2.7)+rough*.28;
		if(pool.z>0.){
			shore=3.+(length((p-pool.xy)/pool.zw)-1.)*4.+.09*sin(p.x*4.);
		}
		if(island){
			float coast=length(vec2(p.x/19.,(abs(p.y)-9.)/7.));
			shore=min(shore,3.+(1.-coast)*8.+.08*sin(p.x*3.));
		}
		float swell=sin(p.y*13.+sin(p.x*3.-TIME)+TIME*1.7)*cos(p.x*4.-TIME*2.3+sin(p.y*8.));
		vec3 current=mix(water,rock,.18)+swell*.042;
		if(lava) current=mix(vec3(.26,.035,.01),vec3(1.35,.43,.04),.55+.45*sin(p.x*2.+p.y*5.+swell+TIME));
		if(island) current*=.68+.32*smoothstep(-4.,3.,shore);
		current+=vec3(.21,.25,.24)*smoothstep(.78,.98,swell);
		current+=vec3(.13,.16,.12)*(1.-smoothstep(.0,.2,abs(shore-2.82+.1*swell)));
		base=mix(base,rock,1.-smoothstep(3.1,3.6,shore));
		base=mix(base,current,1.-smoothstep(2.81,3.06,shore));
		float dx=min(abs(p.x-bridges.x),abs(p.x-bridges.y));
		if(pool.z<=0. && dx<1.4 && abs(p.y)<3.55){
			float slat=fract((p.y+.04)*2.7);
			base=vec3(.43,.26,.13)*(.85+.14*sin(floor(p.y*2.7)*41.)+.09*sin(p.x*29.));
			base*=.53+.47*smoothstep(.0,.11,slat);
		}
	}
	if(mist){
		float vapor=sin(p.x*.49+TIME*.66+sin(p.y*.8))+sin(p.y*1.9+TIME*.33);
		base=mix(base,tint,.29*smoothstep(-.45,1.65,vapor));
	}
	float edge=max(abs(p.x)/20.,abs(p.y)/15.);
	ALBEDO=base*(1.-.71*smoothstep(.9,1.45,edge));
}