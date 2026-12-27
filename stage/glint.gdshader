// A small lens response to a highlight from a polished edge.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, depth_test_disabled, fog_disabled;
uniform float intensity=1.0;
uniform float angle=0.12;
void fragment(){
	vec2 p=UV*2.0-1.0;
	float r=length(p);
	float c=cos(angle),s=sin(angle);
	p=mat2(vec2(c,s),vec2(-s,c))*p;
	vec2 q=p*mat2(vec2(0.707,0.707),vec2(-0.707,0.707));
	float spike=exp(-min(abs(p.x),abs(p.y))*105.0)*pow(max(0.0,1.0-r),2.9);
	float secondary=exp(-min(abs(q.x),abs(q.y))*108.0)*pow(max(0.0,1.0-r),6.4);
	vec3 glow=vec3(1.0,0.96,0.84)*(exp(-r*8.8)*0.5+1.6*exp(-r*42.0));
	ALBEDO=glow+vec3(0.72,0.91,1.0)*(1.25*spike+0.69*secondary);
	ALPHA=intensity;
}
