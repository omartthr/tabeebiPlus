#include <flutter/runtime_effect.glsl>

uniform vec2 u_size;
uniform sampler2D u_texture_input;

out vec4 frag_color;

void main() {
  vec2 uv = FlutterFragCoord().xy / u_size;
#ifdef IMPELLER_TARGET_OPENGLES
  uv.y = 1.0 - uv.y;
#endif

  vec2 from_center = uv * 2.0 - 1.0;
  float edge = max(
    smoothstep(0.68, 0.98, abs(from_center.x)),
    smoothstep(0.48, 0.96, abs(from_center.y))
  );
  vec2 direction = normalize(from_center + vec2(0.0001));
  vec2 offset = direction * edge / u_size;

  vec2 base_uv = clamp(uv - offset * 6.0, vec2(0.01), vec2(0.99));
  vec4 base = texture(u_texture_input, base_uv);
  vec3 separated = vec3(
    texture(u_texture_input, clamp(base_uv - offset * 5.0, vec2(0.01), vec2(0.99))).r,
    base.g,
    texture(u_texture_input, clamp(base_uv + offset * 5.0, vec2(0.01), vec2(0.99))).b
  );
  float lightness = dot(base.rgb, vec3(0.2126, 0.7152, 0.0722));
  float inner_edge = smoothstep(0.02, 0.07, uv.y) *
      (1.0 - smoothstep(0.93, 0.98, uv.y));
  float color_shift = inner_edge * edge *
      (1.0 - smoothstep(0.80, 0.98, lightness));

  frag_color = vec4(mix(base.rgb, separated, color_shift), base.a);
}
