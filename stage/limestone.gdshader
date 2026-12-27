shader_type spatial;
render_mode specular_disabled;

uniform vec3 cast_color=vec3(0.77,0.87,1);
uniform float transmission=1.0;
uniform float azimuth=0.0;
varying vec3 pos;
varying vec3 norm;

void vertex(){
	pos=VERTEX;
	norm=NORMAL;
}

void fragment(){
	vec3 porcelain=vec3(0.924,0.946,0.973);
	if(norm.y>0.96){
		vec2 q=pos.xz-0.12*vec2(cos(azimuth),sin(azimuth));
		float shade=exp(-dot(q,q)*4.7);
		porcelain*=1.0-0.24*shade;
		porcelain+=cast_color*0.085*shade*transmission;
	}
	ALBEDO=porcelain;
	EMISSION=porcelain*(0.797+0.04*norm.y);
}
void light(){
	DIFFUSE_LIGHT+=0.293*max(dot(LIGHT,NORMAL),0.0)*LIGHT_COLOR/PI;
}
