#include <flutter/runtime_effect.glsl>
precision highp float;

// Two rows of two equal cells. The original ink, shading, metallic trim
// and alpha stay in the texture, so each region can be dyed independently.
uniform vec2 size;
uniform vec2 cell;
uniform vec3 hair;
uniform vec3 skin;
uniform vec3 robe;
uniform vec3 sash;
uniform vec3 inner;
uniform sampler2D sheet;
out vec4 fragColor;

vec3 dye(vec3 target, float light, float mid) {
    vec3 shadow = target * clamp(light / mid, 0., 1.);
    return mix(shadow, vec3(1.), max(0., (light - mid) / (1. - mid)));
}

void main() {
    vec2 local = FlutterFragCoord().xy / size;
    vec4 pixel = texture(sheet, (cell + local) * .5);
    vec3 c = pixel.rgb / max(.001, pixel.a);
    float hi = max(max(c.r, c.g), c.b);
    float lo = min(min(c.r, c.g), c.b);
    float d = max(.0001, hi - lo);
    float hue = (hi == c.r) ? (c.g-c.b)/d :
                (hi == c.g) ? 2. + (c.b-c.r)/d : 4. + (c.r-c.g)/d;
    if (hue < 0.) hue += 6.;
    float sat = d / max(.001, hi);
    float light = (hi + lo) * .5;
    float weight = smoothstep(.06, .24, sat);
    vec3 ink = c;
    // A warm pixel in the common face/neck area belongs to the portrait,
    // even on red lips and dark linework. Preserve its original contrast.
    float collar = min(.49, .37 + .52 * (local.x - .34));
    float face = smoothstep(.31, .37, local.x) * (1. - smoothstep(.71, .76, local.x))
        * smoothstep(.14, .19, local.y) * (1. - smoothstep(collar - .025, collar + .02, local.y));
    if (face > 0. && (hue < 1.15 || hue > 5.35)) {
        ink = c * (skin / vec3(.95, .789, .70));
        weight = face * smoothstep(.005, .06, sat);
    } else if (hue > 4.20 && hue < 5.42) {
        ink = dye(hair, light, .24);
    } else if (hue > 3.52 && hue <= 4.20) {
        ink = dye(inner, light, .41);
    } else if (hue > 2.22 && hue <= 3.52) {
        ink = dye(robe, light, .35);
    } else if (hue >= 5.42 || hue < .25) {
        ink = dye(sash, light, .41);
    }
    fragColor = vec4(mix(c, ink, weight) * pixel.a, pixel.a);
}
