#include <flutter/runtime_effect.glsl>

// Set automatically by Flutter's Impeller ImageFilter.shader runtime.
uniform vec2 u_size;

// Widget physical-pixel bounding box in backdrop space: (left, top, right, bottom).
uniform vec4 u_bounds;

// Mode & edge configuration:
// x: edgeType (0=top, 1=bottom, 2=left, 3=right, 4=unified 4-edge frame)
// y: vibrancy (-1.0..1.0, 0.0 = neutral)
// z: ditherStrength (0.0 or 1.0)
// w: stopCount (2..6 for single-edge mode)
uniform vec4 u_config;

// For unified 4-edge mode (u_config.x >= 3.5):
// Physical pixel edge sizes for (top, bottom, left, right); 0 = inactive.
// For single-edge mode: unused.
uniform vec4 u_edgeSizes;

// 6 packed control-point stops: (pos0, alpha0, pos1, alpha1), ...
uniform vec4 u_cp01;
uniform vec4 u_cp23;
uniform vec4 u_cp45;

// Premultiplied RGBA tint color applied on the final pass (a == 0 disables tint).
uniform vec4 u_tint;

// Secondary premultiplied RGBA tint color for tintGradient (if u_tintEnd.a >= 0.0).
// Set u_tintEnd.a = -1.0 to disable gradient tint and use flat u_tint.
uniform vec4 u_tintEnd;

uniform sampler2D u_texture;

out vec4 frag_color;

float ign(vec2 p) {
  return fract(52.9829189 * fract(dot(p, vec2(0.06711056, 0.00583715))));
}

float evalStops(float t) {
  float count = u_config.w;
  float p0 = u_cp01.x;
  float a0 = u_cp01.y;
  float p1 = u_cp01.z;
  float a1 = u_cp01.w;
  if (t <= p0) return a0;
  if (t <= p1 || count <= 2.5) {
    float span = max(p1 - p0, 0.0001);
    return mix(a0, a1, clamp((t - p0) / span, 0.0, 1.0));
  }

  float p2 = u_cp23.x;
  float a2 = u_cp23.y;
  if (t <= p2 || count <= 3.5) {
    float span = max(p2 - p1, 0.0001);
    return mix(a1, a2, clamp((t - p1) / span, 0.0, 1.0));
  }

  float p3 = u_cp23.z;
  float a3 = u_cp23.w;
  if (t <= p3 || count <= 4.5) {
    float span = max(p3 - p2, 0.0001);
    return mix(a2, a3, clamp((t - p2) / span, 0.0, 1.0));
  }

  float p4 = u_cp45.x;
  float a4 = u_cp45.y;
  if (t <= p4 || count <= 5.5) {
    float span = max(p4 - p3, 0.0001);
    return mix(a3, a4, clamp((t - p3) / span, 0.0, 1.0));
  }

  float p5 = u_cp45.z;
  float a5 = u_cp45.w;
  float span = max(p5 - p4, 0.0001);
  return mix(a4, a5, clamp((t - p4) / span, 0.0, 1.0));
}

void main() {
  vec2 fc = FlutterFragCoord().xy;
  vec2 uv = fc / u_size;
  vec2 bSize = max(u_bounds.zw - u_bounds.xy, vec2(1.0));
  vec2 localPx = fc - u_bounds.xy;
  vec2 localUv = clamp(localPx / bSize, 0.0, 1.0);

  float mask = 0.0;
  float gradT = 0.0;
  float edgeMode = u_config.x;

  if (edgeMode < 3.5) {
    if (edgeMode < 0.5) {
      gradT = localUv.y;
    } else if (edgeMode < 1.5) {
      gradT = 1.0 - localUv.y;
    } else if (edgeMode < 2.5) {
      gradT = localUv.x;
    } else {
      gradT = 1.0 - localUv.x;
    }
    mask = evalStops(gradT);
  } else {
    // Unified 4-edge frame mode: smooth corner union without double-blur seams.
    float mTop = u_edgeSizes.x > 0.5
        ? evalStops(clamp(localPx.y / u_edgeSizes.x, 0.0, 1.0))
        : 0.0;
    float mBot = u_edgeSizes.y > 0.5
        ? evalStops(clamp((bSize.y - localPx.y) / u_edgeSizes.y, 0.0, 1.0))
        : 0.0;
    float mLeft = u_edgeSizes.z > 0.5
        ? evalStops(clamp(localPx.x / u_edgeSizes.z, 0.0, 1.0))
        : 0.0;
    float mRight = u_edgeSizes.w > 0.5
        ? evalStops(clamp((bSize.x - localPx.x) / u_edgeSizes.w, 0.0, 1.0))
        : 0.0;
    mask = max(max(mTop, mBot), max(mLeft, mRight));
    gradT = 1.0 - mask;
  }

  if (mask <= 0.001) {
    frag_color = vec4(0.0);
    return;
  }

  vec4 col = texture(u_texture, uv);

  // Optional saturation/vibrancy boost (unpremultiply -> adjust -> repremultiply).
  float vib = u_config.y;
  if (abs(vib) > 0.001 && col.a > 0.001) {
    vec3 rgb = col.rgb / col.a;
    float luma = dot(rgb, vec3(0.2126, 0.7152, 0.0722));
    rgb = clamp(mix(vec3(luma), rgb, 1.0 + vib), 0.0, 1.0);
    col.rgb = rgb * col.a;
  }

  // Optional tint color or 2-stop tint gradient with smooth quintic edge
  // falloff (never plateauing with an octave band) so there is zero tint shelf.
  vec4 tint = u_tintEnd.a >= 0.0 ? mix(u_tint, u_tintEnd, gradT) : u_tint;
  if (tint.a > 0.001) {
    float u = clamp(gradT / 0.97, 0.0, 1.0);
    float smoothFalloff = 1.0 - (u * u * u * (u * (u * 6.0 - 15.0) + 10.0));
    vec4 tMod = tint * smoothFalloff;
    col = vec4(
      tMod.rgb + col.rgb * (1.0 - tMod.a),
      tMod.a + col.a * (1.0 - tMod.a)
    );
  }

  // Subtle 1/255 IGN dithering to prevent dark-mode 8-bit gradient banding.
  if (u_config.z > 0.5) {
    float dither = (ign(fc) - 0.5) / 255.0;
    col.rgb = clamp(col.rgb + dither * col.a, 0.0, 1.0);
  }

  // Premultiplied alpha mask output for clean BackdropFilter SrcOver compositing.
  frag_color = col * mask;
}
