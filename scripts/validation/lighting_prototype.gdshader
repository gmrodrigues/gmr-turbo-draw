shader_type canvas_item;
render_mode unshaded;

uniform sampler2D protected_ink : filter_nearest, repeat_disable;
uniform sampler2D normal_height : filter_nearest, repeat_disable;
uniform sampler2D reflectance : filter_nearest, repeat_disable;
uniform sampler2D transmission : filter_nearest, repeat_disable;
uniform vec2 document_size;
uniform vec3 ambient = vec3(0.25);
uniform int light_count = 0;
uniform vec4 light_geometry[8];
uniform vec4 light_energy[8];
uniform bool use_surface = false;
uniform bool use_shadow = false;

void fragment() {
	vec4 paint = texture(TEXTURE, UV);
	vec4 ink = texture(protected_ink, UV);
	vec3 normal = vec3(0.0, 0.0, 1.0);
	vec2 material = vec2(0.0);
	if (use_surface) {
		normal = normalize(texture(normal_height, UV).rgb * 2.0 - 1.0);
		material = texture(reflectance, UV).rg;
	}
	float visible = use_shadow ? texture(transmission, UV).r : 1.0;
	vec3 light = ambient;
	vec3 specular = vec3(0.0);
	for (int i = 0; i < light_count; i++) {
		vec4 geometry = light_geometry[i];
		vec2 offset = geometry.xy - UV * document_size;
		vec3 ray = normalize(vec3(offset, max(1.0, geometry.w)));
		float attenuation = max(0.0, 1.0 - length(offset) / geometry.z);
		vec3 energy = light_energy[i].rgb * light_energy[i].a * attenuation * visible;
		light += energy * max(dot(normal, ray), 0.0);
		if (use_surface) {
			vec3 half_ray = normalize(ray + vec3(0.0, 0.0, 1.0));
			specular += energy * material.r * pow(max(dot(normal, half_ray), 0.0), mix(4.0, 64.0, material.g));
		}
	}
	// The fixture supplies premultiplied, already occluded paint and ink.
	float alpha = paint.a + ink.a;
	vec3 rgb = clamp(paint.rgb * light + paint.a * specular + ink.rgb, vec3(0.0), vec3(alpha));
	COLOR = vec4(alpha > 0.0 ? rgb / alpha : vec3(0.0), alpha);
}
