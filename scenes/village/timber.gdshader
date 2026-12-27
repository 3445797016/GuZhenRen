shader_type spatial;
render_mode unshaded;
varying vec3 local;
varying float seed;

void vertex(){
	local = VERTEX;
	seed = fract(sin(MODEL_MATRIX[3].x*21.3)*437.63);
}

void fragment(){
	bool rail = abs(local.x) > .25 || (abs(local.z) <= .071 && abs(local.y) <= .081);
	float u = rail ? local.y : local.x;
	float v = rail ? local.x : local.y;
	float grain = u*95. + 1.7*sin(v*5.+seed*12.) + sin(v*11.+u*12.);
	float bark = .06*sin(grain)+.08*sin(grain*2.2)+.04*sin(grain*.57+v);
	float face = rail ? .8 : 1.-.32*smoothstep(.03,.22,abs(u));
	float value = (face+bark+seed*.18)*(.73+.27*smoothstep(-1.,.94,v));
	vec3 wood = vec3(.43,.31,.21)*value;
	if (!rail){
		float band = abs(abs(v)-.54);
		wood *= 1.-.32*(1.-smoothstep(.095,.18,band));
		wood = mix(wood,vec3(.18,.21,.13),.7*smoothstep(.48,1.12,-v+.09*sin(grain)));
	} else {
		wood += .085*smoothstep(.05,.078,u);
	}
	ALBEDO = wood;
}
