shader_type spatial;
// Folded sheet, anodised rainscreen and insulated vision spandrels.
// Position in shop metres. Derivatives fade the narrow seams in the distance.
uniform sampler2D grain : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D pack : repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec3 paint : source_color;
uniform vec3 room_light : source_color;
uniform int finish;
varying vec3 pos;
varying vec3 axis;
varying vec3 world;

void vertex() {
	pos = VERTEX;
	axis = NORMAL;
	world = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
}

void fragment() {
	vec2 uv = abs(axis.y)>.69 ? pos.xz : vec2(abs(axis.x)>.69?pos.z:pos.x,pos.y);
	vec2 cell = finish==0 ? vec2(.24,3.6) : vec2(1.42,1.88);
	vec2 edge = (0.5-abs(fract(uv/cell)-.5))*cell;
	vec2 fw = max(fwidth(uv),vec2(.0005));
	vec2 fold = 1.-smoothstep(.004-fw*.38,.011+fw*.55,edge);
	float rib = max(fold.x,fold.y);
	float n = texture(grain,uv*.38+world.xz*.013).r;
	float run = texture(grain,uv*vec2(.51,.049)).g;
	float wear = smoothstep(.38,.75,n*.43+run*.72);
	float grain_scale = 1.-smoothstep(.015,.12,fw.x);
	ALBEDO = paint*(.77+.33*n+.28*run)*(1.-.53*rib);
	ROUGHNESS = .51+.25*n-.21*wear;
	METALLIC = .24;
	if(finish==2) {
		float grazing = pow(1.-abs(dot(VIEW,NORMAL)),3.);
		float sky = smoothstep(-.24,.45,(mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL)).y);
		ALBEDO = mix(paint,vec3(.21,.30,.39),sky*.5+grazing*.29)*(.78+.34*n);
		ROUGHNESS = .13+.085*wear;
		METALLIC = .44;
		// A second, recessed transom and lit baffles behind sealed panels.
		// The occupied decks retain their separate transparent windows.
		vec3 ray = transpose(mat3(VIEW_MATRIX * MODEL_MATRIX)) * VIEW;
		vec2 back = uv - vec2(abs(axis.x)>.69 ? ray.z : ray.x,ray.y) * .79 / max(.48,abs(dot(ray,axis)));
		float bay = floor(back.x / 2.32);
		vec2 cell_uv = fract(back/vec2(2.32,3.76));
		float level = floor(back.y/3.76);
		float duty = fract(sin(bay*31.713+level*37.173)*817.12);
		float transom = smoothstep(.01,.044,min(cell_uv.x,1.-cell_uv.x));
		float spread = smoothstep(.07,.61,cell_uv.y) * (1.-smoothstep(.81,.92,cell_uv.y));
		float luminaire = 1.-smoothstep(.012,.042+fwidth(back.y)*.13,abs(cell_uv.y-.714));
		EMISSION = room_light * (.019+.47*step(.72,duty))*transom*(spread*.81+luminaire*.93)*(.86+.24*run)*(1.-.72*grazing);
	} else if(finish==3) {
		float chip = smoothstep(.68,.76,n*.62+run*.34+rib*.19);
		ALBEDO = mix(paint*(.62+.62*n+.23*run),vec3(.095,.089,.08),chip);
		METALLIC = .05+.57*chip;
	} else {
		float lip = (fold.x-fold.y)*grain_scale;
		vec3 bevel = normalize(vec3(axis.z+.0001,0.,-axis.x));
		NORMAL = normalize(NORMAL+mat3(VIEW_MATRIX*MODEL_MATRIX)*bevel*lip*.41);
	}
	// Trapped meltwater drags dirt down the vertical folds of the skin.
	float streak = texture(grain,uv*vec2(1.51,.082)+world.xz*.017).r;
	float wet = smoothstep(.41,.73,1.-streak*.66-run*.31+.16*(1.-smoothstep(.0,.063,edge.x)));
	wet *= (1.-abs(axis.y))*smoothstep(.19,.66,n*.36+run*.24+fract(uv.y/cell.y)*.36);
	ALBEDO *= vec3(1.)-wet*vec3(.39,.47,.51);
	ROUGHNESS = mix(ROUGHNESS,.73,wet*.67);

	if (finish != 2) {
		vec2 coating_uv = uv*.53+world.xz*.013;
		vec3 arm = texture(pack,coating_uv).rgb;
		vec2 rough = (texture(relief,coating_uv).rg-.5)*1.56;
		vec3 right = abs(axis.x)>.69 ? vec3(0,0,1) : vec3(1,0,0);
		vec3 up = abs(axis.y)>.69 ? vec3(0,0,1) : vec3(0,1,0);
		NORMAL = normalize(NORMAL+mat3(VIEW_MATRIX*MODEL_MATRIX)*(rough.x*right+rough.y*up));
		AO = arm.r;
		float frost = smoothstep(.53,.82,streak*.51+n*.34+run*.25)*(.31+max(0.,axis.y)*.63);
		ALBEDO = mix(ALBEDO,vec3(.59,.67,.73),frost);
		ROUGHNESS = mix(ROUGHNESS,arm.g,.42)+.11*frost;
		METALLIC *= 1.-frost;
	}
}
