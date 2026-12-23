#include "res://shaders/regional_clouds.gdshaderinc"

uniform int kind;
uniform float reach = 400.;
uniform sampler2D pigment : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D relief : hint_normal, filter_linear_mipmap, repeat_disable;
uniform sampler2D arm : filter_linear_mipmap, repeat_disable;
#ifndef WASH_PLANTS
uniform sampler2D bark : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D furrow : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D rind : filter_linear_mipmap, repeat_enable;
#endif
varying float dry;
varying float eye;
varying vec3 world;

void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	eye = distance(MAIN_CAM_INV_VIEW_MATRIX[3].xyz,root);
	dry = fract(dot(root.xz,vec2(.1271,.7192)));
	float habit = sin(dot(root.xz,vec2(.771,.318)));
	if (kind > 0 && kind < 4) {
		float side = smoothstep(-.28,.28,VERTEX.z*sign(habit));
		VERTEX.y *= 1.08 + .17*habit - .34*side*abs(habit);
		VERTEX.x *= 1.06 - .19*habit;
	} else if (kind > 4) {
		VERTEX.y *= .94+.21*habit;
		VERTEX.x *= 1.04-.2*habit;
	}
	// Shift the attached crown as one. Hold the willow bole fixed from
	// its buttresses to the top of its collision cylinder.
	float height = max(VERTEX.y-(kind==0 ? 1.81 : .0),0.);
	VERTEX.xz += vec2(dry-.5,fract(dry*5.)-.5)*height*.26;
	if (eye<120. && kind!=6) {
		float gust = sin(dot(root.xz,vec2(.3,.17))+TIME*1.7)+.35*sin(4.3*TIME+root.z);
		float flex = height*height*(kind==0 ? .19 : (kind==7 ? .47 : 2.7));
		VERTEX.x += .026*lh_air.w*gust*flex*(1.-smoothstep(75.,120.,eye));
	}
	VERTEX *= 1.-smoothstep(.78*reach,reach,eye);
	world = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}

void fragment() {
	bool wood = UV.x<0.;
	bool shoot = !wood && kind<4;
	vec4 albedo;
	vec2 slope;
	vec2 surface;
#ifndef WASH_PLANTS
	if (wood) {
		albedo = texture(bark,-UV);
		slope = texture(furrow,-UV).rg-.5;
		surface = texture(rind,-UV).rg;
	} else
#endif
	{
		albedo = texture(pigment,UV);
		slope = texture(relief,UV).rg-.5;
		surface = texture(arm,UV).rg;
	}
	vec3 up = VIEW_MATRIX[1].xyz;
	vec3 n = NORMAL;
	if (shoot) {
		// Each branch contains dozens of blades with their own orientation.
		// Carry light around hanging sprays and into the sheltered side.
		n = normalize((FRONT_FACING ? n : -n) + up*1.36);
	} else if (kind>4 && kind!=6) {
		n = normalize(n+up*.38);
	}
	// Reconstruct the tangent frame in view space, so the scan follows a
	// bent shoot, both sides of a pad and the grain of a branching bole.
	vec3 dx = cross(n,dFdx(VERTEX));
	vec3 dy = cross(dFdy(VERTEX),n);
	vec2 tx = dFdx(UV);
	vec2 ty = dFdy(UV);
	vec3 tangent = dy*tx.x + dx*ty.x;
	vec3 bitangent = dy*tx.y + dx*ty.y;
	float detail = 1.-smoothstep(25.,56.,eye);
	float norm = inversesqrt(max(max(dot(tangent,tangent),dot(bitangent,bitangent)),1.0e-18));
	NORMAL = normalize(n+(tangent*slope.x+bitangent*slope.y)*norm*detail*1.74);
	vec3 colour = albedo.rgb * COLOR.rgb;
	if (wood) {
		colour *= vec3(1.14,1.05,.98);
	} else {
		colour *= mix(vec3(.78,.87,.94),vec3(1.31,1.14,.91),dry);
		if (kind==0 || kind==1 || kind==2) {
			float light = dot(colour,vec3(.27,.58,.15));
			colour = mix(colour,light*vec3(1.04,.98,.89),.28);
		}
		if (kind==5) {
			colour *= vec3(1.43,.89,.84);
		} else if (kind==6) {
			colour *= mix(vec3(.82,.93,.97),vec3(1.08,.71,1.37),dry);
		} else if (kind==8) {
			colour *= mix(vec3(.84,.94,.81),vec3(1.12,.67,.57),dry);
		}
		if (kind!=6) {
			BACKLIGHT = colour*.24;
		}
	}
	ALBEDO = colour*cloud_shadow(world);
	AO = surface.r;
	ROUGHNESS = clamp(surface.g,.47,.98);
	SPECULAR = .19;
#ifndef WASH_PLANTS
	ALPHA = shoot ? albedo.a : 1.;
	ALPHA_SCISSOR_THRESHOLD = mix(.42,.18,smoothstep(6.,52.,eye));
#endif
}
