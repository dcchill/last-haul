shader_type spatial;
#include "res://shaders/cove_courses.gdshaderinc"
uniform vec2 lattice = vec2(0.);
// Authored Woodlands elevation masks and genuine scanned substrates. The
// original UV and roughness data remain the first material course.
global uniform float lh_cove_wet;
uniform sampler2D base_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D base_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D base_arm : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D exposed_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D exposed_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D exposed_arm : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D marks : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D elevation_mask : filter_linear_mipmap, repeat_disable;
uniform vec4 base_color : source_color = vec4(1.);
uniform vec3 base_scale = vec3(1.);
uniform float base_depth = 1.;
uniform float base_rough = 1.;
uniform float metal = 0.;
uniform float exposed_span = 2.7;
uniform int family = 0; // 0 brick, 1 plaster, 2 cast stone, 3 metal, 4 timber
uniform bool triplanar = false;
uniform bool lime_render = false;
uniform bool painted_masonry = false;
uniform bool slab = false;
uniform bool floor_finish = false;
uniform bool exterior = true;
uniform bool has_atlas = true;
uniform vec4 envelope = vec4(-5.,-10.,5.,0.);
uniform float height = 5.;
uniform float age = .65;
uniform float palette_offset = 0.;
uniform bool base_ao = true;
uniform sampler2D study_grade : filter_nearest, repeat_disable;
uniform vec4 study_bounds = vec4(-2670.,-420.,950.,1075.);
uniform bool study = false;
varying vec3 pos;
varying vec3 norm;
varying vec3 world;

void vertex() {
	pos = VERTEX;
	norm = NORMAL;
	world = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}

void fragment() {
	vec3 n = normalize(norm);
	vec2 coord = UV*base_scale.xy;
	vec2 panel = vec2(abs(n.x)>abs(n.z)?pos.z:pos.x, pos.y);
	bool horizontal = abs(n.y)>.7;
	if (triplanar) {
		coord = horizontal ? pos.xz*base_scale.xz : vec2(panel.x,-panel.y)*base_scale.xy;
	}
	vec3 color, orm, normal;
	if (lattice.x>0.) {
		vec2 a, b, c;
		vec3 weights;
		course_samples(coord,lattice,a,b,c,weights);
		vec2 dx=dFdx(coord), dy=dFdy(coord);
		color=course_map(base_tex,dx,dy,a,b,c,weights);
		orm=course_map(base_arm,dx,dy,a,b,c,weights);
		normal=course_map(base_normal,dx,dy,a,b,c,weights);
	} else {
		color=texture(base_tex,coord).rgb;
		orm=texture(base_arm,coord).rgb;
		normal=texture(base_normal,coord).rgb;
	}
	color*=base_color.rgb;
	if (lime_render) {
		color = mix(vec3(.69,.60,.47),color,.48);
	}
	float rough = clamp(orm.g*base_rough,.18,.99);
	float wall = 1.-smoothstep(.23,.79,abs(n.y));
	float local_y = pos.y;
	float study_condition = 1.;
	float study_top = height;
	vec2 physical = horizontal ? pos.xz : panel;
	vec4 mask = vec4(0.);
	float outward = 1.;
	if (has_atlas) {
		vec2 cell = vec2(0.);
		float u = 0.;
		if (abs(n.z)>=abs(n.x)) {
			cell.x = n.z<0.?1.:0.;
			u = (pos.x-envelope.x)/max(.01,envelope.z-envelope.x);
			outward = 1.-smoothstep(.22,1.5,abs(pos.z-(n.z<0.?envelope.y:envelope.w)));
		} else {
			cell = vec2(n.x<0.?1.:0.,1.);
			u = (pos.z-envelope.y)/max(.01,envelope.w-envelope.y);
			outward = 1.-smoothstep(.22,1.5,abs(pos.x-(n.x<0.?envelope.x:envelope.z)));
		}
		vec2 atlas_uv = (cell+clamp(vec2(u,(height-pos.y)/(height+.8)),vec2(.003),vec2(.997)))*.5;
		mask=texture(elevation_mask,atlas_uv)*wall;
	} else if (study) {
		vec4 grade = texture(study_grade,(world.xz-study_bounds.xy)/study_bounds.zw);
		if (grade.r>0.) {
			local_y=world.y-grade.r;
			study_condition=grade.g;
			study_top=grade.b;
		}
		physical = horizontal ? world.xz : vec2(abs(n.x)>abs(n.z)?world.z:world.x,local_y);
	}
	vec2 field = physical;
	if (lattice.x>0.) {
		vec2 variation = textureLod(marks,physical*.053+palette_offset,5.).rg;
		field += (variation-.5)*.63;
	}
	vec3 coarse = texture(marks,field*vec2(.31,.19)+palette_offset).rgb;
	vec3 fine = texture(marks,field*1.43+coarse.r*.19).rgb;
	float ground = wall*(1.-smoothstep(.1,1.13,local_y+coarse.g*.33-.24));
	float eaves = wall*pow(texture(marks,field*vec2(.76,.075)+palette_offset).g,3.1);
	float outdoor = exterior ? (.23+.77*outward) : 0.;
	if (study) outdoor=1.;
	if (study) {
		float roof_wash = exp(-max(0.,study_top-local_y)/(1.3+coarse.r*2.1));
		mask.r = roof_wash*eaves*.72;
	}
	float condition = clamp(age*study_condition*(.72+.55*coarse.r),0.,1.2);
	float runoff = wall*condition*(mask.r*1.32 + .23*eaves)*outdoor;
	float damp = wall*condition*max(mask.g,ground*.91)*outdoor;
	// Interior finish loss is concentrated by floor junctions and leaking exterior seams.
	float inner = !exterior ? wall*condition*(.15*ground+.41*mask.r+.10*mask.g) : 0.;
	float fracture = smoothstep(.32,.62,mask.b*.77+coarse.g*.17+fine.g*.15+ground*.16)*condition;
	float loss = clamp(fracture*(exterior?(.26+.74*outward):.63),0.,.95);
	float salts = clamp(mask.a*condition*1.12+ground*.15*coarse.b,0.,.68)*outdoor;
	vec2 scan = physical/exposed_span + palette_offset*.19;
	if (lattice.x>0. && family==2) {
		// Avoid a repeated form-tie mark over every stone cap.
		scan += (textureLod(marks,physical*.21,5.).rg-.5)*.12;
	}
	vec3 damaged = texture(exposed_tex,scan).rgb;
	vec3 damage_orm = texture(exposed_arm,scan).rgb;
	vec3 damage_normal = texture(exposed_normal,scan).rgb;
	if (family==1) {
		// A porous lime coat fails in connected fragments over the original substrate.
		float peel = loss*smoothstep(.10,.49,coarse.r+fine.g*.25);
		if (painted_masonry) {
			// Lifted finish breaks around the perimeter of each surviving island.
			peel = smoothstep(.12,.55,peel+runoff*.32+damp*.18);
			if (lime_render) {
				float islands = smoothstep(.38,.72,mask.b*.91+coarse.g*.20+fine.r*.1);
				peel = max(peel,islands*condition*wall*outdoor);
			}
		}
		color = mix(color,damaged,peel*.92);
		orm = mix(orm,damage_orm,peel);
		normal = mix(normal,damage_normal,peel);
		rough = mix(rough,damage_orm.g,peel);
	} else if (family==2) {
		// Exposed aggregate, hairline cracks and mineral pits. Retain the native hue.
		float exposed_mix = clamp(.4+condition*.29+loss*.25,0.,.96);
		color = mix(color,damaged*base_color.rgb,exposed_mix);
		normal = mix(normal,damage_normal,exposed_mix*.66);
		orm = mix(orm,damage_orm,exposed_mix);
		rough = mix(rough,damage_orm.g,exposed_mix);
	} else if (family==3) {
		// Lifting paint leaves oxidized iron at edges, seams and wetted spots.
		float rust = smoothstep(.42,.87, fine.r*.54+loss*.38+runoff*.30+damp*.40+float(horizontal)*(coarse.g*.31+.10));
		color = mix(color,vec3(.14,.052,.018)*(.63+fine.b*.63),rust*.85);
		rough = mix(rough,.88,rust);
	} else if (family==4) {
		float bleach = loss*.56+fine.r*.12*condition;
		color = mix(color,color*.72+vec3(.06,.044,.028),bleach);
		rough = mix(rough,.87,bleach);
	}
	if (slab && horizontal) {
		// Original concrete apron control joints and dirt caught in the cuts.
		vec2 pitch = pos.z>0.?vec2(1.55,1.625):vec2(2.48,3.25);
		vec2 seam = abs(mod(pos.zx+pitch*.5,pitch)-pitch*.5);
		float width = max(.003,length(fwidth(pos.zx))*.55);
		float joint = (1.-smoothstep(.004,width+.009,min(seam.x,seam.y)))*min(.9,.015/width);
		color *= 1.-joint*.52;
		rough = max(rough,.77+joint*.17);
	}
	if (floor_finish && horizontal) {
		// Worn varnish along foot traffic, residual finish and settled dust.
		// Grain remains the original photographed boards at their metre scale.
		vec3 walked = texture(marks,pos.xz*vec2(.33,.15)).rgb;
		float scuff = smoothstep(.29,.73,walked.r*.54+coarse.g*.24+fine.b*.22)*condition;
		float scratched = smoothstep(.54,.83,texture(marks,pos.xz*vec2(2.4,.26)).r);
		color = mix(color,color*.81+vec3(.027,.021,.013),scuff*.70);
		color *= 1.-scratched*scuff*.13;
		rough = mix(rough,.88,scuff*.71);
	}
	float sediment = clamp(runoff*.72+damp*.46+inner*.51,0.,.82);
	color *= mix(vec3(1.),vec3(.42,.49,.46),sediment);
	color = mix(color,color*vec3(.55,.75,.47)+vec3(.012,.017,.006),damp*.28*coarse.b);
	color = mix(color,vec3(.53,.51,.43),salts*(.29+.36*smoothstep(.28,.69,fine.r)));
	color *= .85+.25*coarse.r;
	if (family==0) {
		float haze = clamp(runoff*.15+salts*.22,0.,.46);
		color = mix(color,color*vec3(.72,.75,.70)+vec3(.06,.056,.049),haze);
	}
	float wet = exterior?clamp(lh_cove_wet*(.35+.40*runoff+.28*damp+.23*float(horizontal)),0.,.91):0.;
	ALBEDO = color*(1.-wet*.33);
	ROUGHNESS = mix(clamp(rough+.12*sediment,.24,.99),.29,wet*.78);
	AO = (base_ao?orm.r:1.)*(1.-sediment*.11);
	METALLIC = metal*(1.-loss*.48);
	SPECULAR = mix(.38,.50,wet);
	NORMAL_MAP = normal;
	NORMAL_MAP_DEPTH = base_depth*(1.-wet*.25);
}
