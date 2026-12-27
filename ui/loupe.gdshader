// Composite the auxiliary camera's view within the inspection ring.
shader_type canvas_item;
render_mode unshaded;
uniform sampler2D scene : hint_screen_texture, repeat_disable, filter_linear;
uniform bool use_screen=false;
void fragment(){
	vec2 offset=UV-0.5;
	float r=2.0*length(offset);
	vec3 image=texture(TEXTURE,UV).rgb;
	// Refractive screen lookups can leave the sub-camera's field of view.
	// In this case preserve both images by enlarging the complete 3D pass.
	vec2 footprint=SCREEN_PIXEL_SIZE/max(fwidth(UV),vec2(0.000001));
	if(use_screen){
		image=textureLod(scene,SCREEN_UV-offset*footprint*(1.0-1.0/2.5),0.0).rgb;
	}
	image*=1.0-0.19*smoothstep(0.84,0.98,r);
	image=mix(image,vec3(0.105,0.122,0.136),smoothstep(0.947,0.957,r));
	image=mix(image,vec3(0.93,0.95,0.97),0.84*smoothstep(0.976,0.987,r));
	COLOR=vec4(image,1.0-smoothstep(0.987,1.0,r));
}
