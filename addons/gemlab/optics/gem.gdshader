// Convex gemstone optics. All positions inside the hull use local mesh units.
// A zero facet_count switches to an ellipsoid for smooth or high-poly objects.
shader_type spatial;
render_mode unshaded, cull_back, depth_draw_opaque;

group_uniforms Optics;
uniform float ior : hint_range(1.01, 2.8, 0.001) = 2.417;
uniform float dispersion : hint_range(0.0, 0.1, 0.0001) = 0.044;
uniform float birefringence : hint_range(0.0, 0.25, 0.0001) = 0.0;
uniform float dispersion_e : hint_range(0.0, 0.1, 0.0001) = 0.0;
uniform vec3 optic_axis = vec3(0.41,0.77,0.49);
uniform vec3 absorption = vec3(0.045,0.027,0.012);
uniform vec3 secondary_absorption = vec3(0.045,0.027,0.012);
uniform float density : hint_range(0, 3) = 1.0;
uniform float roughness : hint_range(0, 1) = 0.045;
uniform float fire_gain : hint_range(0, 4) = 1.0;
uniform int bounces : hint_range(1, 9) = 6;
group_uniforms Character;
uniform int phenomenon : hint_enum("Classic","Star","Opal","Moon","Tiger","Copper","Lapis","Watermelon","Ametrine","Alexandrite","Tanzanite","Labradorite","Malachite","Turquoise","Amber","Pearl") = 0;
uniform float effect_strength : hint_range(0,1) = 0.0;
uniform float fluorescence : hint_range(0,1) = 0;
uniform float inclusions : hint_range(0,1) = 0;
uniform float transmission_view : hint_range(0,1) = 0;
uniform bool banded = false;
uniform bool show_bands = true;
uniform float band_scale : hint_range(1,20) = 7;
group_uniforms Lighting;
uniform sampler2D studio : hint_default_black, filter_linear_mipmap, repeat_enable;
uniform sampler2D background : hint_screen_texture, filter_linear, repeat_disable;
uniform vec3 sun_dir = vec3(-0.52,0.81,0.27);
uniform vec3 sunlight = vec3(1.0,0.939,0.81);
uniform float light_energy = 1.0;
uniform float azimuth = 0;
group_uniforms Hull;
uniform int facet_count = 0;
uniform vec4 facets[96];
uniform vec3 bounds_center = vec3(0);
uniform vec3 half_size = vec3(1);
uniform bool edge_uv = false;
group_uniforms;

varying vec3 position_local;
varying vec3 face_local;
varying vec3 eye_local;

void vertex(){
	position_local = VERTEX;
	face_local = NORMAL;
	eye_local = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD,1.0)).xyz;
	if(PROJECTION_MATRIX[3][3]>0.5){
		eye_local=VERTEX+mat3(inverse(MODELVIEW_MATRIX))*vec3(0,0,1);
	}
}

float hash3(vec3 p) {
	p = fract(p * vec3(0.1031,0.11369,0.13787));
	p += dot(p,p.yxz+19.19);
	return fract((p.x+p.y)*p.z);
}
float noise3(vec3 p){
	vec3 i=floor(p), f=fract(p);
	f=f*f*(3.0-2.0*f);
	vec2 k=vec2(0,1);
	return mix(mix(mix(hash3(i),hash3(i+k.yxx),f.x),mix(hash3(i+k.xyx),hash3(i+k.yyx),f.x),f.y),
	           mix(mix(hash3(i+k.xxy),hash3(i+k.yxy),f.x),mix(hash3(i+k.xyy),hash3(i+1.0),f.x),f.y),f.z);
}
float sq(float a){return a*a;}
float schlick(float cos_theta,float eta){
	float f=sq((eta-1.0)/(eta+1.0));
	return mix(f,1.0,pow(clamp(1.0-cos_theta,0.0,1.0),5.0));
}

#include "phenomena.gdshaderinc"

// Local color zones and directional absorption for faceted specimens.
vec3 crystal_absorption(vec3 p,vec3 dir){
	vec3 v=(p-bounds_center)/half_size;
	float weight=0.0;
	if(phenomenon==7){
		// The long axis crosses the pink core and both sides of the green rind.
		float r=length(vec2(v.x+0.024*v.z,0.32*v.z))+0.014*(noise3(v*6.0)-0.5);
		vec3 rim=mix(vec3(0.23,0.12,0.27),secondary_absorption,smoothstep(0.55,0.69,r));
		return mix(absorption,rim,effect_strength*smoothstep(0.39,0.54,r));
	}else if(phenomenon==8){
		weight=smoothstep(-0.045,0.045,v.x+v.z*0.16);
	}else if(phenomenon==9){
		// Relative red and blue illumination approximates a change of illuminant.
		weight=smoothstep(0.31,0.75,sunlight.r-sunlight.b);
		return mix(vec3(1.38,1.04,1.26),mix(absorption,secondary_absorption,weight),effect_strength);
	}else if(phenomenon==10){
		weight=smoothstep(0.05,0.92,sq(dot(dir,normalize(optic_axis))));
	}
	return mix(absorption,secondary_absorption,weight*effect_strength);
}

// HDR reflections plus daylight through a mullioned window and a narrow sun.
vec3 room(vec3 d){
	float c=cos(azimuth),s=sin(azimuth);
	vec3 q=vec3(c*d.x+s*d.z,d.y,-s*d.x+c*d.z);
	vec2 uv=vec2(atan(q.z,q.x)/TAU+0.5,acos(clamp(q.y,-1.0,1.0))/PI);
	vec3 hdr=textureLod(studio,uv,roughness*6.5).rgb;
	vec3 sky=mix(vec3(0.98,0.85,0.67),vec3(0.59,0.81,1.0),smoothstep(-0.22,0.38,q.y));
	vec2 pane=vec2(q.z,q.y-0.23)/max(0.001,-q.x);
	float blur=roughness*0.32+0.008;
	vec2 window=1.0-smoothstep(vec2(0.83,0.64)-blur,vec2(0.83,0.64)+blur,abs(pane));
	float frame=smoothstep(0.016-blur,0.023+blur,abs(abs(pane.x)-0.29))*smoothstep(0.012-blur,0.02+blur,abs(pane.y-0.13));
	float beam=pow(max(dot(d,sun_dir),0.0),mix(900.0,60.0,roughness));
	float rim=smoothstep(0.985-blur,0.99+blur,dot(q,normalize(vec3(0.73,0.42,-0.58))));
	float strip=abs(0.81*q.y+0.46*q.x-0.38*q.z);
	float softbox=(1.0-smoothstep(0.045-blur,0.065+blur,abs(strip-0.47)))
		+ 0.7*(1.0-smoothstep(0.027,0.033+blur,abs(q.z-0.125)));
	vec3 tint=mix(vec3(1.09,0.94,0.78),vec3(0.58,0.81,1.18),smoothstep(-0.72,0.35,q.y));
	vec3 glossy=max(hdr-0.036,vec3(0.0));
	return sky*(0.007+3.8*window.x*window.y*frame + 4.0*rim)+tint*1.76*softbox
		+ min(glossy*2.65,vec3(14.0))*tint
		+ sunlight*beam*22.0*light_energy;
}

// Intersect the inward ray with the first supporting plane it leaves.
float next_hit(vec3 p,vec3 d,out vec3 norm){
	float t=1e8;
	norm=-d;
	if(facet_count>0){
		for(int i=0;i<96;i++){
			if(i>=facet_count){break;}
			vec4 plane=facets[i];
			float v=dot(d,plane.xyz);
			if(v>0.00001){
				float dist=(plane.w-dot(p,plane.xyz))/v;
				if(dist<t && dist>0.000001){
					t=dist;
					norm=plane.xyz;
				}
			}
		}
	}else{
		vec3 a=(p-bounds_center)/half_size, b=d/half_size;
		float bb=dot(b,b),ab=dot(a,b);
		t=max(0.0001,(-ab+sqrt(max(0.0,ab*ab-bb*(dot(a,a)-1.0))))/bb);
		norm=normalize((a+b*t)/half_size);
	}
	return t;
}

// Use the same sequence of facets for the spectral samples. Their directions
// differ. Intermediate samples keep fire from looking like three RGB copies.
vec3 spectral_exit(vec3 lo,vec3 mid,vec3 hi,mat3 world){
	vec3 a=room(normalize(world*mix(mid,lo,0.87)));
	vec3 b=room(normalize(world*mix(mid,lo,0.31)));
	vec3 c=room(normalize(world*mid));
	vec3 d=room(normalize(world*mix(mid,hi,0.39)));
	vec3 e=room(normalize(world*mix(mid,hi,0.87)));
	vec3 color=a*vec3(0.66,0.0,0.0)+b*vec3(0.34,0.29,0.0)+c*vec3(0,0.59,0.04)
		+d*vec3(0.0,0.12,0.41)+e*vec3(0.0,0.0,0.55);
	// Narrow skylight slits sampled across wavelengths.
	vec3 stripe=normalize(vec3(0.71,0.48,0.33));
	vec3 direct=vec3(dot(world*lo,stripe),dot(world*mid,stripe),dot(world*hi,stripe))/length(world[0]);
	float width=0.009+roughness*0.12;
	color+=2.5*(vec3(1.0)-smoothstep(vec3(0),vec3(width),abs(abs(direct)-0.67)));
	return color;
}
vec3 exit_ray(vec3 a,vec3 n,float ri,vec3 fallback){
	vec3 r=refract(a,-n,ri);
	return dot(r,r)<0.1 ? fallback : r;
}

vec3 trace_gem(vec3 p, vec3 incident, vec3 normal, float ri, float spread, vec3 walk, mat3 world, mat4 clip){
	vec3 ray=refract(incident,normal,1.0/ri);
	vec3 axis=normalize(optic_axis);
	vec3 coeff=mix(absorption,secondary_absorption,sq(dot(axis,ray)))*density;
	// n at the sodium D line is closer to n_B than to n_G.
	float red=max(1.001,ri-0.24*spread*fire_gain);
	float blue=ri+0.76*spread*fire_gain;
	vec3 lo=refract(incident,normal,1.0/red);
	vec3 hi=refract(incident,normal,1.0/blue);
	vec3 energy=vec3(1.0);
	vec3 radiance=vec3(0.0);
	float unit=max(max(half_size.x,half_size.y),half_size.z);
	for(int j=0;j<9;j++){
		if(j>=bounces){break;}
		vec3 n;
		vec3 travel=normalize(ray+walk);
		float t=next_hit(p,travel,n);
		if(t>1e7){break;}
		if(phenomenon>=7 && phenomenon<=10){
			coeff=crystal_absorption(p+travel*t*0.5,travel)*density;
		}
		p+=travel*t;
		vec3 attenuate=exp(-coeff*(t/unit));
		float pump=1.0-0.5*(attenuate.g+attenuate.b);
		radiance+=energy*pump*vec3(0.079,0.0005,0.003)*fluorescence*light_energy*sunlight.b;
		energy*=attenuate;
		vec3 outgoing=refract(ray,-n,ri);
		if(dot(outgoing,outgoing)>0.1){
			vec3 left=exit_ray(lo,n,red,outgoing);
			vec3 right=exit_ray(hi,n,blue,outgoing);
			vec3 sample_light=spectral_exit(left,outgoing,right,world);
			if(transmission_view>0.0 && j==0){
				vec4 projected=clip*vec4(p+outgoing*unit*0.34,1);
				vec2 uv=projected.xy/projected.w*0.5+0.5;
				// Compatibility uses the render target's projected Y direction.
				vec3 behind=textureLod(background,uv,0.0).rgb;
				if(OUTPUT_IS_SRGB){behind=pow(behind,vec3(2.2));}
				sample_light=mix(sample_light,behind,transmission_view);
			}
			float fresnel=schlick(dot(outgoing,n),ri);
			radiance+=energy*(1.0-fresnel)*sample_light;
			energy*=fresnel;
			if(max(energy.x,max(energy.y,energy.z))<0.085){break;}
		}
		ray=reflect(ray,n);
		lo=reflect(lo,n);
		hi=reflect(hi,n);
		walk=vec3(0);
	}
	return radiance+energy*room(normalize(world*ray))*0.37;
}

// A position field through the stone keeps the chalcedony bands continuous.
vec3 agate(vec3 p,vec3 n,vec3 view){
	vec3 a=p+vec3(0.31,-0.15,0.29);
	float cloud=noise3(a*3.4)+0.45*noise3(a*8.2)+0.17*noise3(a*19.0);
	float r=length(vec3(a.x*0.78,a.y*1.19+0.22,a.z))
		+0.08*sin(a.z*5.3+1.7*a.x)+0.13*cloud;
	float ph=band_scale*(r+0.025*sin(17.0*r)+0.009*noise3(p*26.0));
	float vein=0.5+0.5*cos(TAU*ph);
	float fine=0.5+0.5*cos(TAU*(3.0*ph+cloud*0.5));
	float cell=0.5+0.5*sin(18.0*r+cloud*1.3);
	vec3 pigment=mix(vec3(0.15,0.025,0.014),vec3(0.86,0.24,0.057),cell);
	pigment=mix(pigment,vec3(1.02,0.69,0.41),0.55*smoothstep(0.15,0.85,vein));
	pigment*=0.76+0.22*fine+0.10*noise3(p*80.0);
	float ivory=smoothstep(0.8,0.98,vein)*smoothstep(0.21,0.82,1.0-cell)
		+0.84*smoothstep(0.95,0.995,fine)*vein;
	pigment=mix(pigment,vec3(1.45,1.24,0.97),clamp(ivory,0.0,1.0));
	pigment=mix(pigment,vec3(0.16,0.038,0.021)*cloud,1.0-smoothstep(0.17,0.29,r));
	float l=clamp(dot(n,sun_dir)*0.57+0.52,0.0,1.0);
	vec3 diff=0.26+sunlight*(l*l*1.32+0.09)*light_energy;
	if(!show_bands){
		pigment=vec3(0.76,0.28,0.11)*(0.9+0.14*cloud);
		ivory=0.0;
	}
	float path=2.0*clamp(dot(n,view),0.0,1.0);
	vec3 through=exp(-path*(vec3(0.94,2.22,3.79)+ivory)*density);
	vec3 backlight=through*sunlight*light_energy*(0.13+0.39*max(0.0,-dot(n,sun_dir)));
	return pow(pigment,vec3(0.73+0.61*density))*diff*vec3(0.71,0.51,0.53)+backlight;
}

void fragment(){
	mat3 world=mat3(MODEL_MATRIX);
	mat4 clip=PROJECTION_MATRIX*VIEW_MATRIX*MODEL_MATRIX;
	vec3 n=normalize(face_local);
	vec3 incoming=normalize(position_local-eye_local);
	vec3 wn=normalize(MODEL_NORMAL_MATRIX*n);
	vec3 view=normalize(world*(-incoming));
	float cosi=clamp(dot(view,wn),0.0,1.0);
	vec3 refl=reflect(-view,wn);
	float f=schlick(cosi,ior);
	vec3 local=(position_local-bounds_center)/half_size;
	vec3 body;
	bool smooth_gem=(phenomenon>0 && phenomenon<=6) || phenomenon>=11;
	if(smooth_gem){
		body=polished(local,n,-incoming,normalize(transpose(world)*sun_dir));
	}else if(banded){
		body=agate(local,wn,view);
	}else{
		body=trace_gem(position_local,incoming,n,ior,dispersion,vec3(0),world,clip);
		if(birefringence>0.00001){
			vec3 axis=normalize(optic_axis);
			vec3 ray=refract(incoming,n,1.0/ior);
			float c=dot(axis,ray);
			float ne=max(1.001,ior-birefringence);
			float eff=inversesqrt(sq(c/ior)+(1.0-c*c)/(ne*ne));
			vec3 walk=-(axis-c*ray)*c*(1.0-sq(ne/ior));
			float de=mix(dispersion_e,dispersion,c*c);
			vec3 extra=trace_gem(position_local,incoming,n,eff,de,walk,world,clip);
			body=mix(body,extra,0.5);
		}
		if(inclusions>0.0){
			vec3 xyz=local+0.18*incoming;
			float noise=noise3(xyz*6.0)+0.41*noise3(xyz*17.0)+0.22*noise3(xyz*40.0);
			float silk=1.0-smoothstep(0.0,0.038,abs(noise+xyz.z*0.72-0.82));
			float moss=smoothstep(0.75,1.24,noise);
			float strata=noise3(xyz*vec3(12.0,5.0,2.0)+2.0*noise);
			body=body*(1.0-moss*inclusions*1.1)+inclusions*(moss*0.47+silk*0.22)*vec3(0.056,0.19,0.106);
			body=mix(body,body*(0.47+strata*0.88)+vec3(0.026,0.11,0.07)*pow(strata,5.0),inclusions);
		}
	}
	float direct=pow(max(0.0,dot(refl,sun_dir)),mix(1100.0,38.0,roughness));
	vec3 surface=room(refl)*(smooth_gem?0.27:(banded?0.48:1.0))+sunlight*direct*(smooth_gem?9.0:65.0)*light_energy;
	vec3 pigment=phenomenon>=7 && phenomenon<=10?crystal_absorption(position_local,incoming):absorption;
	vec3 tint=exp(-1.56*pigment*density);
	if(phenomenon>=7 && phenomenon<=10){
		if(phenomenon==7){
			body=body*exp(-0.42*pigment*density*effect_strength)+0.034*tint;
		}else{
			body+=tint*0.104;
		}
		if(phenomenon==8){
			body=mix(body,body*exp(-0.72*pigment*density)+0.20*tint,0.59*effect_strength);
		}
	}
	float chroma=smoothstep(0.4,1.5,length(absorption)*density);
	body+=chroma*tint*vec3(0.106,0.038,0.048)*(0.5+0.5*dot(wn,sun_dir))*(phenomenon==7?0.25:1.0);
	surface*=mix(vec3(1.0),mix(tint,vec3(1.0),0.085+0.8*smoothstep(0.65,6.0,max(surface.r,surface.g))),chroma*(1.0-f));
	vec3 col=body*(1.0-f)+surface*f;
	float edge=(1.0-smoothstep(0.0,max(0.0008,0.88*fwidth(UV.x)),UV.x));
	if(edge_uv){col+=edge*(0.036+0.184*max(0.0,dot(wn,sun_dir)))*sunlight;}
	col*=mix(vec3(1.0),sunlight,0.56)*(0.64+0.55*light_energy);
	// Shoulder with a little headroom for glints.
	col=clamp(col*(1.65*col+0.38)/(col*(1.48*col+0.80)+0.16),vec3(0.0),vec3(1.0));
	ALBEDO=OUTPUT_IS_SRGB ? pow(col,vec3(1.0/2.2)) : col;
}
