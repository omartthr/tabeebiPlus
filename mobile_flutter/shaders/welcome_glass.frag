#include <flutter/runtime_effect.glsl>

uniform vec2 u_size;
uniform sampler2D u_texture_input;

out vec4 frag_color;

void main() {
  vec2 uv = FlutterFragCoord().xy / u_size;
#ifdef IMPELLER_TARGET_OPENGLES
  uv.y = 1.0 - uv.y;
#endif

  // A small optical magnification, with a soft focus inside the glass.
  vec2 magnified = (uv - 0.5) / 1.045 + 0.5;
  vec2 centered = uv * 2.0 - 1.0;
  float edge = max(
    smoothstep(0.72, 0.98, abs(centered.x)),
    smoothstep(0.72, 0.98, abs(centered.y))
  );
  vec2 normal = normalize(centered + vec2(0.0001));
  vec2 displaced = clamp(magnified - normal * edge * 4.0 / u_size,
                         vec2(0.01), vec2(0.99));
  vec2 step_size = vec2(2.5) / u_size;
  vec4 center_color = texture(u_texture_input, displaced);
  vec4 blurred = center_color * 0.36 + 0.16 * (
    texture(u_texture_input, clamp(displaced + vec2(step_size.x, 0.0), vec2(0.01), vec2(0.99))) +
    texture(u_texture_input, clamp(displaced - vec2(step_size.x, 0.0), vec2(0.01), vec2(0.99))) +
    texture(u_texture_input, clamp(displaced + vec2(0.0, step_size.y), vec2(0.01), vec2(0.99))) +
    texture(u_texture_input, clamp(displaced - vec2(0.0, step_size.y), vec2(0.01), vec2(0.99)))
  );
  frag_color = vec4(blurred.rgb, center_color.a);
}
