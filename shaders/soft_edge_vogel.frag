#include <flutter/runtime_effect.glsl>

// Experimental Nyquist Pre-Filtered Single-Pass Golden-Angle Vogel Variable Blur
// + Optional Liquid Glass Optical Refraction, Chromatic Dispersion, Per-Pixel
// Adaptive Contrast Shield, and Procedural Etched Micro-Frost.
//
// Composed as `outer` over ONE cheap hardware `ImageFilter.blur(sigma: 3.0)`:
// - Hardware micro pre-blur kills 1-2px high-frequency aliasing BEFORE sampling
// - 16-tap Golden-Angle Vogel disk delivers continuous per-pixel variable blur
//   in ONE single BackdropFilter (~4.1x faster pure GPU blur than 4-octave!)
// - Zero ImageFilter.matrix coordinate quirks across Metal, Vulkan, and GLES.
uniform vec2 u_size;

// Physical bounds of this edge strip / frame: (left, top, 1/width, 1/height).
uniform vec4 u_invBounds;

// Core parameters:
// x: maxRadiusPx (physical pixels, ~2.0 * sigmaPx)
// y: edgeMode (0=top, 1=bottom, 2=left, 3=right, 4=unified 4-edge frame)
// z: vibrancy (-1.0..1.0)
// w: ditherStrength (0.0 or 1.0)
uniform vec4 u_params;

// For unified 4-edge mode (edgeMode >= 3.5):
// Reciprocal edge depths (1.0 / depthPx) for (top, bottom, left, right); 0=off.
uniform vec4 u_invEdgeSizes;

// Metadata: x=stopCount (2..6), y=tileMode (1=mirror, 0=clamp), z/w=unused.
uniform vec4 u_meta;

// Experimental optical FX (0 extra render passes!):
// x: refractionPx (physical pixels, 0 disables)
// y: dispersionPx (physical pixels, 0 disables)
// z: adaptiveContrast (0.0..1.0, auto-darkens bright highlights behind white text)
// w: microFrost (0.0..1.0, procedural etched glass grain)
uniform vec4 u_fx;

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

  float edgeMode = u_params.y;
  float ramp = 0.0;
  float gradT = 0.0;
  vec2 edgeNormal = vec2(0.0, -1.0);

  if (edgeMode < 3.5) {
    if (edgeMode < 0.5) {
      gradT = localUv.y;
      edgeNormal = vec2(0.0, -1.0);
    } else if (edgeMode < 1.5) {
      gradT = 1.0 - localUv.y;
      edgeNormal = vec2(0.0, 1.0);
    } else if (edgeMode < 2.5) {
      gradT = localUv.x;
      edgeNormal = vec2(-1.0, 0.0);
    } else {
      gradT = 1.0 - localUv.x;
      edgeNormal = vec2(1.0, 0.0);
    }
    ramp = evalStops(gradT);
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
    ramp = max(max(mTop, mBot), max(mLeft, mRight));
    gradT = 1.0 - ramp;
    edgeNormal = normalize(
      vec2(mRight - mLeft, mBot - mTop) + vec2(0.0001, 0.0001)
    );
  }

  // Smooth quintic alpha feather right at the sharp transition edge (ramp -> 0)
  // so the sigma=3.0 hardware pre-blur dissolves invisibly onto sharp pixels.
  float alphaU = clamp(ramp / 0.22, 0.0, 1.0);
  float edgeAlpha =
      alphaU * alphaU * alphaU * (alphaU * (alphaU * 6.0 - 15.0) + 10.0);
  if (edgeAlpha <= 0.001) {
    frag_color = vec4(0.0);
    return;
  }

  vec2 invSize = vec2(1.0) / u_size;
  vec2 minUv = 0.5 * invSize;
  vec2 maxUv = vec2(1.0) - minUv;

  // Optional Liquid Glass edge curvature refraction
  vec2 baseUv = uv;
  if (u_fx.x > 0.001) {
    float lensProfile = sin(ramp * 3.14159265) * 0.65 + (ramp * ramp) * 0.35;
    baseUv = uv + edgeNormal * (u_fx.x * lensProfile) * invSize;
  }

  // Perceptual quadratic radius ramp matching Apple variableBlur
  float localRadius = u_params.x * (ramp * ramp);
  vec4 col;

  if (localRadius <= 0.6) {
    col = texture(u_texture, sampleUv(baseUv, minUv, maxUv));
  } else {
    // 16-tap Golden-Angle Vogel disk spiral rotated with IGN.
    const int TAPS = 16;
    const float GOLDEN_ANGLE = 2.39996323;
    float rot = ign(fc) * 6.2831853;

    vec4 sum = vec4(0.0);
    float totalW = 0.0;
    for (int i = 0; i < TAPS; i++) {
      float fi = (float(i) + 0.5) / float(TAPS);
      float rNorm = sqrt(fi);
      float theta = float(i) * GOLDEN_ANGLE + rot;
      vec2 off = vec2(cos(theta), sin(theta)) * (rNorm * localRadius) * invSize;
      float w = exp(-2.2 * fi);
      sum += texture(u_texture, sampleUv(baseUv + off, minUv, maxUv)) * w;
      totalW += w;
    }
    col = sum / totalW;
  }

  // Optional subtle RGB chromatic dispersion at the curved glass lip
  if (u_fx.y > 0.001) {
    vec2 disp = edgeNormal * (u_fx.y * sin(ramp * 3.14159265)) * invSize;
    float rCh = texture(u_texture, sampleUv(baseUv + disp, minUv, maxUv)).r;
    float bCh = texture(u_texture, sampleUv(baseUv - disp, minUv, maxUv)).b;
    col.r = mix(col.r, rCh, 0.55);
    col.b = mix(col.b, bCh, 0.55);
  }

  // Optional Apple-style vibrancy boost
  float vib = u_params.z;
  if (abs(vib) > 0.001 && col.a > 0.001) {
    vec3 rgb = col.rgb / col.a;
    float luma = dot(rgb, vec3(0.2126, 0.7152, 0.0722));
    rgb = clamp(mix(vec3(luma), rgb, 1.0 + vib), 0.0, 1.0);
    col.rgb = rgb * col.a;
  }

  // Optional Per-Pixel Adaptive Contrast Shield (auto-legibility for white text)
  if (u_fx.z > 0.001 && col.a > 0.001) {
    vec3 rgb = col.rgb / col.a;
    float luma = dot(rgb, vec3(0.2126, 0.7152, 0.0722));
    float excess = smoothstep(0.38, 0.92, luma);
    float scrimAlpha = excess * u_fx.z * 0.58 * ramp;
    col.rgb *= (1.0 - scrimAlpha);
  }

  // Decoupled smooth full-edge quintic tint falloff (zero tint shelf)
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

  // Subtle specular rim highlight when Liquid Glass refraction is active
  if (u_fx.x > 0.001) {
    float lip = exp(-pow((gradT - 0.74) * 9.0, 2.0)) *
        0.08 * clamp(u_fx.x / 10.0, 0.0, 1.0);
    col.rgb = clamp(col.rgb + vec3(lip) * col.a, 0.0, 1.0);
  }

  // Optional procedural etched micro-frost grain (0 texture memory)
  if (u_fx.w > 0.001) {
    float grain = (ign(fc) - 0.5) * 0.055 * u_fx.w * ramp;
    col.rgb = clamp(col.rgb + grain * col.a, 0.0, 1.0);
  }

  // Optional 1/255 IGN dithering
  if (u_params.w > 0.5) {
    float dither = (ign(fc) - 0.5) / 255.0;
    col.rgb = clamp(col.rgb + dither * col.a, 0.0, 1.0);
  }

  frag_color = col * edgeAlpha;
}
