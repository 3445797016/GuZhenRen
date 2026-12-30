shader_type spatial;
render_mode unshaded, cull_disabled;
uniform sampler2D tiles : source_color, filter_linear_mipmap;
uniform sampler2D pigments : source_color, filter_linear_mipmap;
uniform vec3 sunlight : source_color;
uniform int surface;
uniform vec3 tint : source_color;
uniform vec3 water : source_color;
uniform vec2 bridges;
uniform vec4 local_centres;
uniform bool sea_of_qi;
uniform vec3 wash_color : source_color;
uniform float wash_strength;
uniform bool has_water;
uniform bool mist;
uniform bool lava;
uniform bool island;
uniform bool barrier;
uniform bool skyland;
uniform bool chaos;
uniform bool abyss;
uniform vec4 pool;
uniform float crescent;
uniform vec3 channel; // 流速、含沙纹理强度、浪花亮度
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
vec3 brush(vec2 p, vec2 origin){
	vec2 uv=1.-abs(fract(p*.5)*2.-1.);
	return textureGrad(pigments,origin+.008+uv*.484,dFdx(p)*.484,dFdy(p)*.484).rgb;
}
// 岩脉、火流和雾丝取同一套连续噪声，避免规则平行条带。
float grain(vec2 p){
	vec2 i=floor(p);
	vec2 t=fract(p);
	t=t*t*(3.-2.*t);
	// 相邻格点用同一算式，避免大坐标的浮点舍入差被散列放大成方块。
	vec4 xy=i.xxyy+vec4(0.,1.,0.,1.);
	vec4 h=fract(sin(xy.xyxy*17.13+xy.zzww*91.7)*4375.3);
	return mix(mix(h.x,h.y,t.x),mix(h.z,h.w,t.x),t.y);
}
#include "res://scenes/village/region_relief.gdshaderinc"
void fragment(){
	bool city=surface==3;
	bool snow=surface==6;
	vec2 p=ground;
	vec3 turf=tile(p/5.5,vec2(0.));
	vec3 path=tile(p/4.5,city?vec2(.5,0.):vec2(0.,.5));
	vec3 rock=tile(p/6.,vec2(.5,.5));
	float rough=turf.g-.24;
	vec3 base=mix(turf,tint,.28);
	vec3 paving=tile(p/6.,vec2(.5,0.));
	vec3 cloudstone=brush(p/10.,vec2(.5));
	vec2 drift=vec2(grain(p*.25),grain(p*.47+7.));
	vec2 wind=mat2(vec2(.8,.6),vec2(-.6,.8))*p;
	vec3 frost=brush((p+drift)/15.+vec2(.35,.17),vec2(0.));
	frost=mix(frost,brush(wind/9.,vec2(0.)),.34);
	vec3 sand=brush((p+vec2(3.,6.)+drift*.8)/13.,vec2(.5,0.));
	sand=mix(sand,brush(wind/17.,vec2(.5,0.)),.36);
	if(surface==0) base=mix(base,rock,.32*smoothstep(.41,.92,drift.x));
	if(surface==1) base=mix(base,path,.47);
	if(surface==2){
		base=mix(mix(rock,tile(wind/8.,vec2(.5)),.4),tint,.31);
		path=mix(path,base,.56);
	}
	if(city){base=mix(rock,paving,.68); path=mix(paving,cloudstone,.32);}
	if(surface==4){
		base=mix(paving,tint,.25);
		path=mix(paving,cloudstone,.72);
	}
	if(surface==5){
		base=mix(rock,turf,.28);
		path=paving;
	}
	if(snow){
		base=mix(frost,tint,.25);
		path=mix(frost*.65,rock,.26);
	}
	if(surface==7){
		base=mix(sand,tint,.32);
		path=mix(sand,path,.49);
	}
	if(surface==8){
		base=mix(sand,tint,.58);
		path=mix(paving,sand,.41);
	}
	float shade=sin(p.x*.47+p.y*.2)*cos(p.y*.53+sin(p.x*.75));
	float chips=grain(p*3.3+drift);
	float verge=distance_to_path+rough*1.4+.21*shade+.48*(chips-.5)+.43*(drift.y-.5);
	float bed=1.-smoothstep(.54,1.66,verge);
	base=mix(base,path,bed);
	base*=1.-.15*smoothstep(.56,.94,chips)*(1.-smoothstep(.05,.62,abs(verge-1.1)));
	base*=.92+.055*shade+.17*drift.x;
	if(landform>0) base=local_ground(base,p,drift,rock,turf,paving,cloudstone,sand,frost,TIME);
	// 在建筑脚下洇染灯光，树根以土石和苔色压暗。水面单独处理。
	vec2 yard=(p-local_centres.xy)*vec2(.83,1.12);
	vec2 root=(p-local_centres.zw)*vec2(.94,1.27);
	float ring=length(root)+.54*(chips-.5)+.8*(drift.x-.5);
	float soil=1.-smoothstep(.6,3.15,ring);
	base=mix(base,rock*.48+base*.36,soil*(.75-.39*bed));
	float sill=length(yard*vec2(.59,1.6))+.45*(chips-.5);
	base=mix(base,rock*.74,.43*(1.-smoothstep(.58,1.86,sill)));
	float light=exp(-.126*dot(yard,yard))*(.76+.32*drift.y);
	base+=wash_color*wash_strength*light;
	float mottling=grain(.16*p+drift*.53);
	base*=.84+.26*mottling+.08*chips;
	if(has_water){
		float shore=abs(p.y)+.08*sin(p.x*2.7)+rough*.28;
		if(channel.x>0.) shore+=.53*(drift.y-.51)+.12*(drift.x-.5);
		if(pool.z>0.){
			vec2 q=(p-pool.xy)/pool.zw;
			float bank=length(q)-1.;
			if(crescent>0.) bank=max(bank,1.-length(q-vec2(0.,crescent)));
			shore=3.+bank*4.+(crescent>0. ? 0. : .09*sin(p.x*4.));
		}
		if(island){
			float coast=length(vec2(p.x/19.,(abs(p.y)-9.)/7.));
			shore=min(shore,3.+(1.-coast)*8.+.08*sin(p.x*3.));
		}
		float swell=sin(p.y*13.+sin(p.x*3.-TIME)+TIME*1.7)*cos(p.x*4.-TIME*2.3+sin(p.y*8.));
		vec3 foam=brush((wind+drift*.68)/13.+.008*vec2(swell,sin(TIME+p.x)),vec2(0.,.5));
		vec3 current=mix(water,foam,island?.61:.34)+swell*.018;
		if(sea_of_qi){
			float vapor=grain(p*vec2(.31,.71)+drift+vec2(TIME*.19,0.));
			float filaments=sin(6.2*p.y+drift.y*3.8+vapor*5.+TIME*.71);
			current=mix(current,vec3(.46,.81,.94),.31+.36*vapor);
			current+=vec3(.14,.16,.19)*smoothstep(.60,.95,filaments)*vapor;
		}
		if(landform==SITE_GLASS){
			float reflected=grain(p*.17+vec2(TIME*.017,0.));
			current=mix(water,vec3(.85,.92,1.),.32+.44*smoothstep(.38,.74,reflected))+.012*swell;
		}else if(landform==SITE_SURF || landform==SITE_REEF){
			float wake=grain(vec2(p.x*.52+TIME*.34,p.y*2.3)+drift);
			current=mix(current,mineral,.23)+.18*smoothstep(.74,.93,wake);
		}else if(landform==SITE_GLACIER){
			float streak=abs(sin(.9*p.y+sin(.42*p.x+TIME*.21)+drift.x));
			current=mix(current,mineral,.52*(1.-smoothstep(.12,.55,streak)));
		}
		if(crescent>0.){
			float glint=grain(vec2(p.x*2.,p.y*17.+TIME*.38));
			float silver=exp(-1.4*abs(p.x-pool.x+.34*sin(12.*p.y+TIME)));
			current=water*(.77+.45*glint)+vec3(.53,.76,1.)*(.25+.75*silver)*smoothstep(.61,.94,glint);
		}
		if(channel.x>0.){
			vec2 drift_uv=vec2(p.x-TIME*channel.x,p.y);
			float stream=grain(drift_uv*vec2(.86,3.4)+drift*2.3);
			float froth=grain(drift_uv*vec2(1.2,8.7)+stream*1.85);
			current=water*(.64+channel.y*stream+.14*froth);
			current*=.78+.45*foam.g;
			current+=water*.23*smoothstep(1.9,3.,shore);
			current+=vec3(.81,.8,.69)*channel.z*smoothstep(.70,.97,stream*.45+froth*.55);
		}
		if(skyland){
			float vapor=sin(p.x*.45+sin(p.y*.64+TIME*.32))+cos(p.y*.71+TIME*.4);
			current=mix(water*.35,water,0.55+.2*vapor);
			if(chaos) current=mix(current,vec3(.79,.91,1.),smoothstep(.05,.7,vapor));
			vec2 star=fract(p*1.8)-.5;
			float flash=sin(dot(floor(p*1.8),vec2(35.7,73.4))+TIME);
			current+=vec3(.82,.88,1.)*(1.-smoothstep(.01,.082,length(star)))*smoothstep(.65,1.,flash);
		}
		if(abyss){
			float seam=abs(p.y+.64*sin(p.x*.86)+.27*sin(p.x*3.));
			current=mix(vec3(.025,.012,.044),water,.65*exp(-3.*seam)*(.76+.24*sin(TIME*3.-p.x)));
		}
		if(lava){
			vec2 flow=p*vec2(.72,1.37)+vec2(.16*TIME,0.)+drift*1.5;
			float crust=grain(flow)*.62+grain(flow*2.9)*.28+grain(flow*6.8)*.1;
			float crack=1.-smoothstep(.014,.12,abs(crust-.51));
			current=mix(rock*.28,vec3(.59,.135,.045),smoothstep(.32,.63,crust));
			current+=vec3(.63,.34,.055)*crack*(1.-smoothstep(1.6,3.,shore));
		}
		if(island) current*=.68+.32*smoothstep(-4.,3.,shore);
		if(landform!=SITE_GLASS && !lava && !abyss && !skyland && channel.x==0. && crescent==0.) current+=vec3(.14,.17,.16)*smoothstep(.78,.98,swell);
		current+=vec3(.13,.16,.12)*(1.-smoothstep(.0,.2,abs(shore-2.82+.1*swell)));
		if(channel.x>0.) base=mix(base,rock*.74,1.-smoothstep(3.03,3.58+.64*drift.x,shore));
		else base=mix(base,rock,1.-smoothstep(3.1,3.6,shore));
		base=mix(base,current,1.-smoothstep(2.81,3.06,shore));
		float dx=min(abs(p.x-bridges.x),abs(p.x-bridges.y));
		if(pool.z<=0.){
			// 桥面由贴地画件覆盖，水中只画桥影，在岸上将踏步接入来路。
			float under=1.-smoothstep(1.28,2.05,dx);
			float bank=abs(p.y);
			float approach=(1.-smoothstep(.85,1.83,dx+.22*drift.x))*smoothstep(3.01,3.36,bank)*(1.-smoothstep(3.7,4.9,bank+.24*chips));
			base=mix(base,mix(base,path,.48),approach);
			base*=1.-.39*under*(1.-smoothstep(3.22,4.03,bank));
		}
	}
	if(mist){
		float vapor=sin(p.x*.49+TIME*.66+sin(p.y*.8))+sin(p.y*1.9+TIME*.33);
		base=mix(base,tint,.29*smoothstep(-.45,1.65,vapor));
	}
	if(barrier){
		float flow=p.y+.32*sin(p.x*1.3+TIME)+.19*cos(p.x*3.-TIME);
		float band=1.-smoothstep(.3,4.,abs(flow));
		float filament=pow(grain(vec2(p.x*.32+TIME*.25,flow*1.4+drift.x)),3.);
		base=mix(base,tint*(.59+.45*drift.y),band*.73)+band*filament*(tint+.12);
	}
	float edge=max(abs(p.x)/20.,abs(p.y)/15.);
	ALBEDO=base*mix(sunlight,vec3(1.),.16)*(1.-.71*smoothstep(.9,1.45,edge));
}
