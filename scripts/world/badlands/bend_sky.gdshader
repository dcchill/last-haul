shader_type sky;
uniform bool midday = true;
uniform float twilight = -1.;
uniform float night = 0.;
uniform float storm = 0.;
uniform float drift = 0.;
uniform vec3 sunlight = vec3(.74,1.,.45);

float hash(vec2 p) {
	vec3 q=fract(p.xyx*vec3(.1031,.1030,.0973));
	q+=dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}

float layer(vec2 p) {
	vec2 d=floor(p), f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(hash(d),hash(d+vec2(1,0)),f.x),
		mix(hash(d+vec2(0,1)),hash(d+vec2(1,1)),f.x),f.y);
}

float cloud(vec2 p) {
	float value=0.;
	float gain=.51;
	for(int i=0;i<6;i++){
		value+=gain*layer(p);
		p=mat2(vec2(1.79,1.09),vec2(-1.09,1.79))*p;
		gain*=.5;
	}
	return value;
}

void sky() {
	float alt=max(0.,EYEDIR.y);
	float cos_a=max(dot(EYEDIR,normalize(sunlight)),0.);
	float late=twilight<0. ? (midday ? 0. : 1.) : twilight;
	vec3 top=mix(vec3(.007,.033,.128),vec3(.036,.097,.24),late);
	vec3 horizon=mix(vec3(.31,.51,.77),mix(vec3(.64,.32,.216),vec3(1.2,.57,.20),cos_a),late);
	vec3 air=mix(top,horizon,exp(-alt*mix(5.4,6.3,late)));
	air+=pow(cos_a,12.)*mix(vec3(.06),vec3(.38,.158,.033),late);
	// Project high, wind-sheared veils in angular space, leaving the
	// lower horizon clear behind the far ridges.
	vec2 st=EYEDIR.xz/(.057+alt)*vec2(.72,1.65);
	st.x+=drift;
	float weather=cloud(st*.31);
	float wisp=cloud(st*1.53+vec2(weather,weather*.54));
	float mass=.76*weather+.61*wisp;
	float front=storm*smoothstep(-.51,.53,-EYEDIR.x+.32*weather);
	mass+=front*.514;
	float density=smoothstep(mix(.79,.72,late),1.025,mass)*smoothstep(.02,.21,alt);
	vec3 lit=mix(vec3(1.2,1.16,1.13),vec3(1.33,.48,.20),late);
	vec3 base=mix(vec3(.42,.53,.69),vec3(.235,.129,.177),late);
	base=mix(base,vec3(.12,.139,.18),front);
	vec3 veil=mix(lit,base,smoothstep(.83,1.06,mass+.037*cloud(st*8.)));
	air=mix(air,veil,density*mix(mix(.57,.89,late),1.,front));
	air+=vec3(1.,.68,.35)*(smoothstep(.99993,.99997,cos_a)*4.+.38*pow(cos_a,200.));
	vec3 after_dark=mix(vec3(.0013,.0031,.011),vec3(.037,.061,.118),exp(-alt*5.));
	after_dark+=density*vec3(.012,.017,.024);
	after_dark+=vec3(.59,.74,.96)*(smoothstep(.99993,.99997,cos_a)*2.1+.11*pow(cos_a,108.));
	COLOR=mix(air,after_dark,night);
}
