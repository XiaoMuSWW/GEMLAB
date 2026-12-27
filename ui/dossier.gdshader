shader_type canvas_item;
render_mode unshaded;

uniform float taper=0.22;
uniform bool portrait=false;

float triangle(vec2 p){
	vec2 i=floor(p);
	vec2 f=fract(p);
	float half_cell=step(f.x,f.y);
	return fract(dot(i+half_cell*vec2(0.11,-0.19),vec2(0.7357,0.6257)));
}
void fragment(){
	vec2 uv=UV;
	float x=uv.x+uv.y*taper;
	float edge=1.0-x;
	vec3 metal=mix(vec3(0.082,0.095,0.104),vec3(0.194,0.217,0.240),uv.x+0.14*(1.0-uv.y));
	float distance_to_right=smoothstep(0.42,1.0,x);
	vec2 p=uv*vec2(4.0,4.8);
	float planes=triangle(p*mat2(vec2(1.0,0.47),vec2(-0.32,1.05)));
	metal+=vec3(0.99,1.0,1.08)*(planes-0.52)*0.069*(0.24+distance_to_right);
	metal+=0.04*smoothstep(0.9,1.0,x);
	float screen=fract(52.982*fract(dot(FRAGCOORD.xy,vec2(0.06711056,0.00583715))));
	metal+=0.019*(screen-0.5);
	float fade=max(smoothstep(0.78,1.0,x),0.68*smoothstep(0.75,1.0,uv.y));
	float dot_pattern=1.0-smoothstep(0.06,0.18,length(fract(uv*vec2(65,100))-0.5));
	metal+=0.086*dot_pattern*fade;
	// A narrow reflection travels along the machined edge of the panel.
	float phase=fract(TIME*0.112);
	float band=exp(-28.0*abs(uv.y+0.34*uv.x+0.18-1.7*phase));
	metal+=vec3(0.06,0.09,0.11)*band*fade*(0.25+dot_pattern);
	float px=fwidth(x);
	// A narrow bevel separates the instrument from the daylight field.
	float opacity=smoothstep(-px,px,edge);
	if(!portrait && edge<0.0){
		metal=vec3(0.08,0.125,0.154);
		opacity=max(opacity,0.2*exp(edge*35.0)+0.28*smoothstep(-0.015,-0.014,edge));
	}
	COLOR=vec4(metal,opacity);
}
