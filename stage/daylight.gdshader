shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
uniform bool pedestal=true;
uniform vec2 footprint[6];
uniform vec2 viewport_ratio;
uniform bool gauge = false;
uniform vec2 sight;
uniform vec2 world_scale;
uniform vec2 loupe_center;
uniform vec2 loupe_extent;

void vertex(){
	POSITION=vec4(VERTEX.xy,-0.99999,1.0);
}
void fragment(){
	vec2 p=SCREEN_UV;
	if(abs(PROJECTION_MATRIX[1][1])>8.0){
		p=loupe_center+(p-0.5)*loupe_extent;
	}
	vec3 paper=vec3(0.936,0.943,0.95);
	if(pedestal){
		// Signed edge distances in screen-height units, from the six projected corners.
		float d=-10.0;
		float offset_d=-10.0;
		for(int i=0;i<6;i++){
			vec2 a=footprint[i];
			vec2 t=normalize((footprint[(i+1)%6]-a)*viewport_ratio);
			vec2 n=vec2(t.y,-t.x);
			vec2 q=(p-a)*viewport_ratio;
			d=max(d,dot(q,n));
			offset_d=max(offset_d,dot(q-vec2(0.014,0.008),n));
		}
		paper*=1.0-0.11*exp(-abs(d)*197.0)-0.078*exp(-max(0.0,offset_d)*83.0);
	}
	// Reference mark on the backdrop for Iceland spar.
	if(gauge){
		vec2 pos=(p-sight)*world_scale;
		float radius_mark=length(pos);
		float guide=abs(abs(pos.x)+abs(pos.y)-0.22);
		float rings=abs(radius_mark-0.32);
		float tick=min(abs(pos.x),abs(pos.y));
		float lines=1.0-smoothstep(0.008,0.016,min(guide,min(rings,tick*1.8)));
		paper=mix(paper,vec3(0.17,0.122,0.05),lines*(1.0-smoothstep(0.404,0.413,radius_mark)));
	}
	ALBEDO=OUTPUT_IS_SRGB?paper:pow(paper,vec3(2.2));
}
