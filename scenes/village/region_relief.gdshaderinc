// 地貌编号与 region_relief.gd 的 TYPES 顺序一致。零保留给已经校对的河湖。
const int SITE_TERRACE = 1;
const int SITE_YARD = 2;
const int SITE_KARST = 3;
const int SITE_COURT = 4;
const int SITE_MARBLE = 5;
const int SITE_MIST = 6;
const int SITE_MEADOW = 7;
const int SITE_GRAVEL = 8;
const int SITE_LEDGE = 9;
const int SITE_FISSURE = 10;
const int SITE_SILVER = 11;
const int SITE_MARSH = 12;
const int SITE_CINDER = 13;
const int SITE_GLACIER = 14;
const int SITE_SAND = 15;
const int SITE_SOUL = 16;
const int SITE_OASIS = 17;
const int SITE_SURF = 18;
const int SITE_REEF = 19;
const int SITE_GLASS = 20;
const int SITE_STARS = 21;
uniform bool lake_horizon = false;
uniform int landform = 0;
uniform vec4 centres;
uniform vec2 radii = vec2(1.0);
uniform float bearing;
uniform vec3 mineral : source_color;

vec3 local_ground(vec3 base,vec2 p,vec2 drift,vec3 rock,vec3 turf,vec3 paving,vec3 marble,vec3 sand,vec3 ice,float clock){
	float c=cos(bearing), s=sin(bearing);
	mat2 turn=mat2(vec2(c,-s),vec2(s,c));
	vec2 q=turn*(p-centres.xy)/radii;
	vec2 r=turn*(p-centres.zw)/radii.yx;
	vec2 uv=turn*p;
	float d=min(length(q),length(r)*1.15);
	float noise=drift.x*.64+drift.y*.36;
	float bank=d+noise*.54-.26;
	float cover=1.-smoothstep(.48,1.34,bank);
	float seam=abs(bank-.86);
	float trail=1.-smoothstep(.3,1.8,distance_to_path);
	float fine=grain(uv*vec2(1.8,4.2));
	if(landform==SITE_TERRACE || landform==SITE_COURT || landform==SITE_MARBLE || landform==SITE_YARD){
		float wall=min(max(abs(q.x),abs(q.y)),max(abs(r.x),abs(r.y)));
		if(landform==SITE_YARD) wall=d;
		if(landform==SITE_TERRACE) wall+=.36*(noise-.5);
		float step_band=1.-smoothstep(.91,1.04,wall);
		if(landform==SITE_TERRACE) step_band=1.-smoothstep(.62,1.17,wall);
		vec3 slab=mix(paving,marble,landform==SITE_MARBLE?.65:.13);
		if(landform==SITE_YARD) slab=mix(sand*.72,rock,.48);
		slab*=.87+.22*noise;
		float rim=1.-smoothstep(.006,.024,abs(wall-.85));
		slab=mix(slab,mineral,rim*(landform==SITE_TERRACE?.16:.56));
		slab*=1.-.24*smoothstep(.88,.93,wall);
		base=mix(base,slab,.83*step_band);
		base+=mineral*.13*step_band*(1.-smoothstep(.008,.027,abs(wall-.91)));
	}else if(landform==SITE_KARST || landform==SITE_LEDGE || landform==SITE_GRAVEL){
		float fall=grain(uv*vec2(.18,.57)+drift);
		float contour=fract(3.5*bank+fall*.46);
		vec3 bed=rock*(.74+.49*fall)+mineral*.19;
		if(landform==SITE_GRAVEL) bed=mix(bed,sand,.29)+.09*fine;
		else bed*=.78+.25*smoothstep(.0,.17,contour);
		base=mix(base,bed,cover*(.88-.4*trail));
	}else if(landform==SITE_MEADOW || landform==SITE_MARSH || landform==SITE_OASIS){
		float lush=smoothstep(.35,.85,noise+.35*cover);
		vec3 leaf=turf*(.85+fine*.27)+mineral*.1;
		if(landform==SITE_MARSH) leaf=mix(leaf,rock*.44+mineral*.32,smoothstep(.52,.73,noise));
		base=mix(base,leaf,lush*(1.-trail*.84));
		if(lake_horizon){
			// 针灸林的远湖只从场地北界之外开始，不覆盖可行走地面。
			float shore=-p.y-15.-noise*1.2;
			float ripple=grain(vec2(p.x*1.21,p.y*12.+clock*.62)+drift);
			vec3 waterline=mix(vec3(.084,.42,.39),vec3(.61,.83,.71),ripple*.67);
			base=mix(base,waterline,smoothstep(.0,.5,shore));
			base+=.18*(1.-smoothstep(.0,.16,abs(shore-.37)));
		}
		if(landform==SITE_MEADOW) base+=mineral*.37*step(.83,fine)*lush;
	}else if(landform==SITE_SILVER){
		float glint=grain(uv*vec2(.77,15.)+drift*.22);
		base=(mineral*.54+rock*.46)*(.78+glint*.35-.15*trail);
		base+=.19*smoothstep(.77,.96,glint);
	}else if(landform==SITE_FISSURE || landform==SITE_CINDER || landform==SITE_GLACIER){
		float split=abs(grain(uv*vec2(.34,.62)+drift*.45)-.51);
		float vein=1.-smoothstep(.006,.049,split);
		if(landform==SITE_GLACIER){
			base=mix(base,ice*.74+mineral*.21,cover*.47);
			base*=1.-.22*vein*(1.-trail);
		}else{
			base=mix(base,rock*.45,cover*.68);
			float pulse=landform==SITE_CINDER?.7+.23*sin(clock*1.8+uv.x):.64;
			base+=mineral*vein*cover*pulse;
		}
	}else if(landform==SITE_SAND){
		float dune=fract(.35*uv.y+.56*noise+sin(uv.x*.29)*.4);
		base*=.85+.22*smoothstep(0.,.42,dune)-.16*smoothstep(.82,1.,dune);
		base=mix(base,mineral,.12*cover);
	}else if(landform==SITE_SOUL || landform==SITE_STARS || landform==SITE_MIST){
		float fog=grain(.21*uv+vec2(.046*clock,0.)+drift*.4);
		if(landform==SITE_STARS){
			base=mix(base,vec3(.06,.065,.14)+mineral*noise*.19,.66);
			base+=mineral*smoothstep(.89,.99,fine)*(.55+.35*sin(clock+p.x*3.));
		}else{
			base=mix(base,mineral,(landform==SITE_MIST?.44:.34)*smoothstep(.31,.89,fog)*(.46+cover));
		}
	}else{
		vec3 shelf=mix(rock,mineral,.32);
		if(landform==SITE_REEF) shelf=mix(shelf,marble,.35);
		base=mix(base,shelf,cover*(.58-.32*trail));
	}
	return base*(1.-.09*(1.-smoothstep(.02,.17,seam)));
}
