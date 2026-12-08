shader_type canvas_item;
render_mode unshaded, blend_disabled;

uniform sampler2D protected_ink : filter_nearest, repeat_disable;
uniform vec2 tile_origin;
uniform sampler2D surface_colors : filter_nearest, repeat_disable;
uniform sampler2D surface_normals : filter_nearest, repeat_disable;
uniform sampler2D surface_materials : filter_nearest, repeat_disable;
uniform ivec2 surface_grid;
uniform vec3 ambient;
uniform int light_count;
uniform vec4 geometry[8];
uniform vec4 energy[8];
uniform int blocker_edge_count;
uniform vec4 blocker_edges[32];
uniform vec4 blocker_style[32];
uniform float blocker_softness[32];

float ray_intersects(vec2 start, vec2 ray, float reach, vec4 edge) {
	vec2 side = edge.zw - edge.xy;
	vec2 delta = edge.xy - start;
	float cross_product = ray.x * side.y - ray.y * side.x;
	if (abs(cross_product) < 0.00001) {
		return 0.0;
	}
	float distance = (delta.x * side.y - delta.y * side.x) / cross_product;
	float edge_fraction = (delta.x * ray.y - delta.y * ray.x) / cross_product;
	return distance > 0.01 && (reach < 0.0 || distance < reach)
		&& edge_fraction >= 0.0 && edge_fraction <= 1.0 ? 1.0 : 0.0;
}

vec3 transmission(vec2 point, vec2 ray, float reach) {
	vec3 transmittance = vec3(1.0);
	vec2 perpendicular = vec2(-ray.y, ray.x);
	for (int index = 0; index < blocker_edge_count; index++) {
		vec4 edge = blocker_edges[index];
		float coverage = ray_intersects(point, ray, reach, edge);
		float softness = blocker_softness[index];
		if (softness > 0.0) {
			vec2 shift = perpendicular * softness;
			coverage = (coverage + ray_intersects(point - shift, ray, reach, edge)
				+ ray_intersects(point + shift, ray, reach, edge)) / 3.0;
		}
		vec4 style = blocker_style[index];
		transmittance = min(transmittance, mix(vec3(1.0), style.rgb, coverage * style.a));
	}
	return transmittance;
}

void fragment() {
	vec4 art = texture(TEXTURE, UV);
	vec4 bypass = texture(protected_ink, UV);
	vec2 document_point = tile_origin + UV * 64.0;
	vec3 diffuse = ambient;
	vec3 rays[8];
	vec3 incident[8];
	for (int i = 0; i < light_count; i++) {
		vec4 source = geometry[i];
		float attenuation = 1.0;
		vec2 ray;
		vec3 hemisphere;
		float reach = -1.0;
		if (source.z > 0.0) {
			vec2 delta = source.xy - document_point;
			reach = length(delta);
			ray = reach > 0.0 ? delta / reach : vec2(0.0);
			attenuation = max(0.0, 1.0 - reach / source.z);
			hemisphere = normalize(vec3(delta, source.w));
		} else {
			ray = -source.xy;
			hemisphere = normalize(vec3(ray, 1.0));
		}
		rays[i] = hemisphere;
		incident[i] = vec3(0.0);
		if (attenuation > 0.0) {
			incident[i] = energy[i].rgb * energy[i].a * attenuation * transmission(document_point, ray, reach);
			diffuse += incident[i] * hemisphere.z;
		}
	}
	float alpha = art.a + bypass.a;
	vec3 rgb = art.rgb * diffuse + bypass.rgb;
	int slots = surface_grid.x * surface_grid.y;
	for (int slot = 0; slot < slots; slot++) {
		vec2 surface_uv = (vec2(float(slot % surface_grid.x), float(slot / surface_grid.x)) + UV) / vec2(surface_grid);
		vec4 paint = texture(surface_colors, surface_uv);
		if (paint.a <= 0.0) {
			continue;
		}
		vec3 normal = normalize(texture(surface_normals, surface_uv).rgb * 2.0 - 1.0);
		vec4 material = texture(surface_materials, surface_uv);
		vec3 light = ambient;
		vec3 highlight = vec3(0.0);
		for (int i = 0; i < light_count; i++) {
			float facing = max(dot(normal, rays[i]), 0.0);
			light += incident[i] * facing;
			if (facing > 0.0 && any(greaterThan(material.rgb, vec3(0.0)))) {
				vec3 halfway = normalize(rays[i] + vec3(0.0, 0.0, 1.0));
				highlight += incident[i] * material.rgb
					* pow(max(dot(normal, halfway), 0.0), mix(4.0, 96.0, material.a));
			}
		}
		rgb += paint.rgb * light + paint.a * highlight;
		alpha += paint.a;
	}
	alpha = min(alpha, 1.0);
	rgb = clamp(rgb, vec3(0.0), vec3(alpha));
	COLOR = vec4(alpha > 0.0 ? rgb / alpha : vec3(0.0), alpha);
}
