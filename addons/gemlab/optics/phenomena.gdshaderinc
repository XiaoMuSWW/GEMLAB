// Smooth stones. Domains are attached to the object. Only the illumination
// and the direction-dependent response change when the specimen turns.
float bell(float x) { return exp(-x*x); }
vec3 palette(float h) {
	return pow(0.5+0.5*cos(TAU*(h+vec3(0.0,0.66667,0.33333))),vec3(2.6));
}

// Closest cell in a slightly warped patchwork. z is an independent orientation.
vec3 mosaic(vec2 uv, float layer) {
	vec2 tile=floor(uv);
	vec3 best=vec3(10.0);
	for(int i=-1;i<=1;i++){
		for(int j=-1;j<=1;j++){
			vec2 off=vec2(float(i),float(j));
			vec3 key=vec3(tile+off,layer);
			vec2 dp=off+0.1+0.8*vec2(hash3(key),hash3(key+3.2))-fract(uv);
			float d=dot(dp,dp);
			if(d<best.x){best=vec3(d,hash3(key+6.1),hash3(key+8.7));}
		}
	}
	return best;
}
vec3 polished(vec3 p,vec3 n,vec3 eye,vec3 light){
	vec3 half_v=normalize(eye+light);
	vec3 q=n-0.78*half_v;
	vec3 depth=p-0.11*eye;
	float haze=noise3(depth*3.3)+0.34*noise3(depth*8.7)+0.11*noise3(depth*27.0);
	float lambert=0.54+0.46*dot(n,light);
	float facing=max(dot(n,eye),0.0);
	float power=effect_strength;
	vec3 tone=vec3(0.0);
	vec3 flash=vec3(0.0);
	if(phenomenon==1){
		// Three families of needles intersect in a moving six-rayed star.
		tone=mix(vec3(0.002,0.008,0.055),vec3(0.038,0.145,0.62),haze*0.63);
		float star=0.0;
		for(int j=0;j<3;j++){
			float a=PI*float(j)/3.0+0.18;
			vec2 axis=vec2(cos(a),sin(a));
			float r=dot(q.xz,axis);
			float silk=noise3(vec3(210.0*dot(p.xz,axis),p.y*9.0,a));
			star+=(0.83+0.34*silk)*(0.97*bell(65.0*r)+0.22*bell(19.0*r)+0.06*bell(6.0*r));
		}
		flash=vec3(0.87,0.94,1.2)*star*power*exp(-1.75*dot(q,q));
	}else if(phenomenon==2){
		// Overlapping domains approximate angle-dependent play of color.
		vec2 uv=depth.xz+depth.y*vec2(0.27,-0.23);
		uv+=0.072*vec2(noise3(p*9.0),noise3(8.0*p+11.0))+0.022*noise3(27.0*p);
		tone=vec3(0.004,0.009,0.025)*(0.51+1.45*haze);
		for(int j=0;j<3;j++){
			float k=float(j);
			vec3 cell=mosaic(uv*vec2(5.5,7.0)*(1.0+k*k)+0.19*k*eye.xz,k);
			float shift=dot(half_v,normalize(vec3(cell.y-0.5,0.66,cell.z-0.5)));
			float hue=0.86*cell.y+1.47*shift+0.055*haze;
			float shine=0.025+1.36*pow(max(0.0,cos(11.0*shift+TAU*cell.z)),4.0);
			float mask=(1.0-smoothstep(0.06,0.49,cell.x))*smoothstep(0.16,0.71,cell.z+haze*0.15);
			flash+=palette(hue)*mask*shine*power/(1.0+0.62*k);
		}
		flash*=0.57+0.6*noise3(p*80.0);
	}else if(phenomenon==3){
		float mist=noise3(vec3(depth.x*3.0,depth.y*17.0,depth.z*5.0)+1.6*haze);
		tone=vec3(0.13,0.16,0.225)*(0.45+0.7*haze+0.28*mist);
		tone+=vec3(0.4,0.31,0.19)*pow(1.0-facing,2.0);
		float halo=bell(1.9*(q.x+0.38*q.z))*bell(q.z*1.29);
		flash=power*(vec3(0.007,0.28,1.62)*halo+vec3(0.19,0.48,0.98)*pow(halo,5.0))*(0.74+0.5*mist);
	}else if(phenomenon==4){
		float strip=p.z+0.06*sin(p.x*3.1+p.z*4.0)+0.013*haze;
		float fibre=noise3(vec3(strip*197.0,p.x*2.0,p.y*2.0));
		float band=noise3(vec3(strip*13.0,p.x*0.56,0.5));
		float fine=0.45+0.74*fibre+0.24*noise3(vec3(strip*630.0,p.x*4.0,2));
		tone=mix(vec3(0.021,0.005,0.002),vec3(0.5,0.16,0.013),band*band)*fine;
		float r=q.x+0.27*q.z+0.21*(band-0.5);
		flash=vec3(1.35,0.66,0.12)*power*fine*(0.16+band)*(bell(11.0*r)+0.39*bell(4.0*r));
	}else if(phenomenon==11){
		// Labradorite: neighbouring lamellar domains share a preferred direction.
		vec3 slab=vec3(p.x+0.47*p.z,p.z-0.4*p.x,p.y);
		float layer=slab.x+0.11*slab.y+0.08*noise3(slab*5.0);
		float plane=noise3(vec3(layer*5.0,slab.y*1.4,slab.z*0.82));
		float seam=noise3(vec3(layer*94.0,slab.y*1.5,slab.z*3.0));
		float crack=abs(noise3(slab*3.2)+0.058*noise3(p*33.0)-0.51);
		float streak=smoothstep(0.002,0.038,crack+0.028*seam)*(0.67+0.59*seam);
		float a=half_v.x+0.33*half_v.z+0.24-0.63*(plane-0.5);
		float sheen=bell(6.4*a)*smoothstep(0.18,0.68,plane+0.25*haze);
		float chroma=0.71*plane+0.115*seam+0.255*haze+0.5*a;
		vec3 spectrum=mix(vec3(0.024,0.07,0.92),vec3(0.003,0.54,0.9),smoothstep(0.42,0.85,chroma));
		spectrum=mix(spectrum,vec3(1.14,0.72,0.09),smoothstep(0.89,1.13,chroma));
		tone=vec3(0.036,0.056,0.065)*(0.48+0.64*haze+0.43*plane)*mix(0.47,1.0,streak);
		flash=spectrum*power*sheen*streak*(0.57+0.77*facing);
	}else if(phenomenon==12){
		// Malachite: nested growth fronts from neighbouring centres.
		vec3 v=p+0.033*noise3(p*6.0)+0.01*noise3(p*17.0);
		float r=length((v-vec3(-0.36,0.85,0.13))*vec3(1.1,0.38,1.0));
		float b=length((v-vec3(0.54,0.77,-0.23))*vec3(1.0,0.42,0.96));
		float c=length((v-vec3(0.34,-0.35,0.89))*vec3(1.0,0.42,1.1));
		float h=max(0.22-abs(r-b),0.0);
		r=min(r,b)-h*h/0.88;
		h=max(0.27-abs(r-c),0.0);
		r=min(r,c)-h*h/1.08;
		float phase=TAU*(r*6.3+0.095*sin(18.0*r)+0.064*sin(39.0*r));
		float band=0.46+0.32*sin(phase)+0.15*cos(phase*2.4)+0.07*sin(phase*5.0);
		float thread=pow(max(0.0,cos(phase*1.46)),12.0);
		vec3 rings=mix(vec3(0.001,0.012,0.006),vec3(0.022,0.38,0.133),band*band);
		rings+=thread*vec3(0.092,0.24,0.089)*(0.3+band);
		tone=mix(vec3(0.009,0.145,0.056),rings,power)*(0.76+0.4*noise3(p*105.0));
	}else if(phenomenon==13){
		// Turquoise: irregular matrix with finer branches in the porous margins.
		float grain=noise3(p*130.0);
		float speck=noise3(p*36.0);
		vec3 base=p+0.095*noise3(p*7.1)+0.024*speck+0.01*grain;
		float rock=noise3(base*3.1);
		float a=abs(rock+0.085*noise3(base*13.0)-0.54);
		float b=abs(noise3(base*7.8+2.0)-0.51);
		float main_vein=1.0-smoothstep(0.009,0.021+0.03*speck*grain,a);
		float branch=(1.0-smoothstep(0.004,0.026,b))*(1.0-smoothstep(0.03,0.19,a));
		float matrix=max(main_vein,branch*0.98);
		vec3 blue=mix(vec3(0.012,0.32,0.58),vec3(0.038,0.73,0.65),smoothstep(0.15,0.84,rock+0.11*speck));
		blue*=0.71+0.29*grain+0.22*speck;
		vec3 host=mix(vec3(0.018,0.009,0.005),vec3(0.35,0.15,0.038),grain*grain*speck);
		tone=mix(blue,host,power*matrix);
	}else if(phenomenon==14){
		// Amber: warm transmission, curling resin strands and trapped bubbles.
		vec3 inside=p-0.35*facing*eye;
		float swirl=inside.z+0.21*inside.x+0.37*sin(inside.x*3.0+inside.y*1.75)+0.28*noise3(inside*4.7);
		float resin=noise3(vec3(swirl*5.0,inside.x*1.8,inside.y*1.8));
		float curl=noise3(vec3(swirl*37.0,inside.x*2.2,inside.y*1.4));
		float path=0.51+1.12*facing+power*(resin-0.5)*1.5;
		tone=vec3(1.35,0.87,0.28)*exp(-vec3(0.71,2.24,5.35)*path);
		tone+=power*vec3(0.38,0.12,0.005)*smoothstep(0.42,0.88,curl)*resin;
		flash=vec3(0.99,0.37,0.03)*pow(1.0-facing,1.8)*(0.36+haze);
		for(int i=0;i<3;i++){
			float layer=float(i);
			vec3 cell=(p-eye*(0.04+layer*0.14)*facing)*vec3(9.0,5.0,6.0)*(1.0+0.47*layer);
			float seed=hash3(floor(cell));
			vec3 offset=fract(cell)-vec3(0.35+0.28*seed,0.5,0.5);
			float size=0.13+0.15*hash3(floor(cell)+3.0);
			float d=length(offset)/size;
			float bubble=power*smoothstep(0.82,0.96,seed)*(1.0-smoothstep(0.76,1.05,d));
			tone*=1.0-0.86*bubble;
			flash+=bubble*vec3(1.34,0.8,0.25)*(0.24+1.79*bell((d-0.73)*7.0))*smoothstep(-0.11,0.095,dot(offset,light));
		}
	}else if(phenomenon==15){
		// Pearl: a broad, soft reflection with a shifting nacre overtone.
		float shell=noise3(p*3.2)+0.23*noise3(p*13.0)+0.035*noise3(p*78.0);
		float angle=clamp(dot(n,half_v),0.0,1.0);
		float phase=0.82*(1.0-facing)+0.63*angle+0.41*shell+0.13*p.x;
		vec3 iridescence=cos(TAU*(phase+vec3(0.16,0.76,0.49)));
		vec3 body=mix(vec3(0.088,0.074,0.13),vec3(0.68,0.59,0.55),smoothstep(0.11,1.0,lambert));
		tone=body*(0.79+0.2*shell)*(1.0+power*iridescence*0.34);
		flash=(vec3(0.43,0.49,0.59)+0.19*iridescence*power)*pow(1.0-facing,1.4);
		flash+=vec3(1.0,0.98,0.94)*(0.29*pow(angle,11.0)+2.95*pow(angle,115.0));
	}else{
		bool copper=phenomenon==5;
		float grain=noise3(p*54.0);
		if(copper){
			tone=mix(vec3(0.34,0.036,0.009),vec3(0.97,0.32,0.086),0.58*haze);
			tone*=0.58+0.41*grain+0.46*(1.0-facing);
		}else{
			tone=mix(vec3(0.003,0.009,0.076),vec3(0.012,0.068,0.52),smoothstep(0.2,1.32,haze));
			float vein=abs(p.z+0.46*p.x+0.68*(haze-0.5)+0.043*grain);
			tone=mix(tone,vec3(0.73,0.72,0.66),0.56*bell(39.0*vein)*smoothstep(0.2,0.63,grain));
			tone*=0.72+0.45*grain;
		}
		for(int j=0;j<2;j++){
			float k=float(j);
			vec3 grain_pos=(p-(copper?0.02*k:0.0)*eye)*vec3(21.0,13.0,24.0)*(1.0+1.48*k);
			vec3 cell=floor(grain_pos);
			vec3 center=0.25+0.5*vec3(hash3(cell+5.1),hash3(cell+2.5),hash3(cell+17.2));
			float size=(copper?0.23:0.32)*(0.4+0.85*hash3(cell+9.8));
			float flake=(1.0-smoothstep(size*0.55,size,length(fract(grain_pos)-center)))*smoothstep(copper?0.24:0.47,0.91,hash3(cell+6.2)+grain*0.14);
			float seed=center.y;
			float facing_flake=dot(half_v,normalize(vec3(sin(TAU*center.z),0.8+seed,cos(TAU*center.z))));
			float twinkle=pow(max(0.0,facing_flake),38.0);
			flash+=power*flake*(copper?vec3(1.0,0.42,0.15):vec3(1.3,0.62,0.039))*(0.79+twinkle*13.0);
		}
	}
	return pow(max(tone,vec3(0.0001)),vec3(0.38+0.62*density))*(0.25+0.85*lambert*light_energy)*(0.55+0.45*facing)
		+flash*(0.39+0.61*lambert)*light_energy;
}
