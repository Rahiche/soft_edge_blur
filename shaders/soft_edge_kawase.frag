#include <flutter/runtime_effect.glsl>

// Single-pass Nyquist-safe 9-tap isotropic Dual-Kawase micro-blur fused with
// progressive quintic masking, vibrancy, smooth tint, and IGN dithering.
//
// Replaces the full-resolution Octave 0 C++ Gaussian blur pass in
// BlurMode.hybrid — running in 1 single draw call with zero ImageFilter.blur
// overhead and zero comb-echo aliasing on crisp 1-2px UI grids & typography.
uniform vec2 u_size;

// Physical bounds of this edge strip / frame: (left, top, 1/width, 1/height).
uniform vec4 u_invBounds;

// Config:
// x: edgeMode (0=top, 1=bottom, 2=left, 3=right, 4=unified 4-edge frame)
// y: vibrancy (-1.0..1.0)
// z: ditherStrength (0.0 or 1.0)
// w: kawaseRadiusPx (capped <= 2.4 physical px for strict Nyquist safety)
uniform vec4 u_config;

// For unified 4-edge mode (edgeMode >= 3.5):
// Reciprocal edge depths (1.0 / depthPx) for (top, bottom, left, right); 0=off.
uniform vec4 u_invEdgeSizes;

// Stop count in x; tileMode (1=mirror, 0=clamp) in y; unused z, w.
uniform vec4 u_meta;

// Up to 6 packed control-point stops: (pos0, alpha0, pos1, alpha1), ...
uniform vec4 u_cp01;
uniform vec4 u_cp23;
uniform vec4 u_cp45;

// Premultiplied RGBA tint (smooth full-edge quintic falloff).
uniform vec4 u_tint;
// Secondary premultiplied RGBA tint for tintGradient (alpha < 0 disables).
uniform vec4 u_tintEnd;

uniform sampler2D u_texture;

out vec4 frag_color;

float ign(vec2 p) {
  return fract(52.9829189 * fract(dot(p, vec2(0.06711056, 0.00583715))));
}

vec2 sampleUv(vec2 uv, vec2 minUv, vec2 maxUv) {
  if (u_meta.y > 0.5) {
    vec2 m = 1.0 - abs(mod(uv, 2.0) - 1.0);
    return clamp(m, minUv, maxUv);
  }
  return clamp(uv, minUv, maxUv);
}

float evalStops(float t) {
  float count = u_meta.x;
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
  vec2 localPx = fc - u_invBounds.xy;
  vec2 localUv = clamp(localPx * u_invBounds.zw, 0.0, 1.0);

  float edgeMode = u_config.x;
  float mask = 0.0;
  float gradT = 0.0;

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
    vec2 boxSize = vec2(1.0) / max(u_invBounds.zw, vec2(0.00001));
    float mTop = u_invEdgeSizes.x > 0.0
        ? evalStops(clamp(localPx.y * u_invEdgeSizes.x, 0.0, 1.0))
        : 0.0;
    float mBot = u_invEdgeSizes.y > 0.0
        ? evalStops(clamp((boxSize.y - localPx.y) * u_invEdgeSizes.y, 0.0, 1.0))
        : 0.0;
    float mLeft = u_invEdgeSizes.z > 0.0
        ? evalStops(clamp(localPx.x * u_invEdgeSizes.z, 0.0, 1.0))
        : 0.0;
    float mRight = u_invEdgeSizes.w > 0.0
        ? evalStops(clamp((boxSize.x - localPx.x) * u_invEdgeSizes.w, 0.0, 1.0))
        : 0.0;
    mask = max(max(mTop, mBot), max(mLeft, mRight));
    gradT = 1.0 - mask;
  }

  if (mask <= 0.001) {
    frag_color = vec4(0.0);
    return;
  }

  // Smoothly ramp the micro-blur radius from 0 at the sharp boundary (gradT=1)
  // up to u_config.w (<= 2.4 physical px) across the micro transition band.
  float rScale = clamp(1.0 - gradT / 0.97, 0.0, 1.0);
  float r = u_config.w * (rScale * rScale);

  vec4 col;
  if (r <= 0.15) {
    col = texture(u_texture, uv);
  } else {
    vec2 invSize = vec2(1.0) / u_size;
    vec2 minUv = 0.5 * invSize;
    vec2 maxUv = vec2(1.0) - minUv;

    // 9-tap isotropic Gaussian-weighted Dual-Kawase kernel:
    // center (w=0.20) + 4 inner diagonals at 0.65*r (w=0.12 each)
    //                 + 4 outer cardinals at 1.25*r (w=0.08 each)
    // Total weight = 0.20 + 0.48 + 0.32 = 1.00.
    // All taps sit within <= 3.0px of center -> strictly Nyquist-safe!
    vec2 d = invSize * (r * 0.65);
    vec2 c = invSize * (r * 1.25);

    col = texture(u_texture, uv) * 0.20;
    col += texture(u_texture, sampleUv(uv + vec2( d.x,  d.y), minUv, maxUv)) * 0.12;
    col += texture(u_texture, sampleUv(uv + vec2(-d.x,  d.y), minUv, maxUv)) * 0.12;
    col += texture(u_texture, sampleUv(uv + vec2( d.x, -d.y), minUv, maxUv)) * 0.12;
    col += texture(u_texture, sampleUv(uv + vec2(-d.x, -d.y), minUv, maxUv)) * 0.12;
    col += texture(u_texture, sampleUv(uv + vec2( c.x,  0.0), minUv, maxUv)) * 0.08;
    col += texture(u_texture, sampleUv(uv + vec2(-c.x,  0.0), minUv, maxUv)) * 0.08;
    col += texture(u_texture, sampleUv(uv + vec2( 0.0,  c.y), minUv, maxUv)) * 0.08;
    col += texture(u_texture, sampleUv(uv + vec2( 0.0, -c.y), minUv, maxUv)) * 0.08;
  }

  // Optional Apple-style vibrancy boost.
  float vib = u_config.y;
  if (abs(vib) > 0.001 && col.a > 0.001) {
    vec3 rgb = col.rgb / col.a;
    float luma = dot(rgb, vec3(0.2126, 0.7152, 0.0722));
    rgb = clamp(mix(vec3(luma), rgb, 1.0 + vib), 0.0, 1.0);
    col.rgb = rgb * col.a;
  }

  // Decoupled smooth full-edge quintic tint falloff (zero tint shelf).
  vec4 tint = u_tintEnd.a >= 0.0 ? mix(u_tint, u_tintEnd, gradT) : u_tint;
  if (tint.a > 0.001) {
    float u = clamp(gradT / 0.97, 0.0, 1.0);
    float smoothFalloff =
        1.0 - (u * u * u * (u * (u * 6.0 - 15.0) + 10.0));
    vec4 tMod = tint * smoothFalloff;
    col = vec4(
      tMod.rgb + col.rgb * (1.0 - tMod.a),
      tMod.a + col.a * (1.0 - tMod.a)
    );
  }

  // Optional 1/255 Interleaved Gradient Noise dithering to prevent 8-bit banding.
  if (u_config.z > 0.5) {
    float dither = (ign(fc) - 0.5) / 255.0;
    col.rgb = clamp(col.rgb + dither * col.a, 0.0, 1.0);
  }

  frag_color = col * mask;
}
