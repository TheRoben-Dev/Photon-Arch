#version 440
// The photon field (dossier style): a dot-matrix planet lit from the upper
// left, struck by a beam of dots, with a small moon on a tilted orbit. Every
// dot is one cell of a square grid; its size is the brightness there.
// Drawn on the GPU so the CPU only advances a few numbers 30 times a second.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 size;        // item size in pixels
    vec2 center;      // planet centre in pixels
    float radius;     // planet radius in pixels
    float dotStep;    // grid pitch in pixels
    float beam;       // beam direction, radians (light travels along it)
    float spin;       // surface rotation, radians
    float pulse;      // 0..1 while a photon travels down the beam, else < 0
    float moonAngle;  // position on the orbit, radians
    vec4 paper;       // dot colour
};

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

const float TILT = -0.32;

vec2 moonPos() {
    vec2 r = vec2(cos(moonAngle) * radius * 1.62, sin(moonAngle) * radius * 0.42);
    float c = cos(TILT), s = sin(TILT);
    return center + vec2(r.x * c - r.y * s, r.x * s + r.y * c);
}

float lambert(vec2 n2) {
    float nz = sqrt(max(0.0, 1.0 - dot(n2, n2)));
    return max(0.0, -0.55 * n2.x - 0.6 * n2.y + 0.58 * nz);
}

// brightness of the cell centred at c
float value(vec2 c, vec2 m, bool moonFront) {
    vec2 d = c - center;
    float dist = length(d);
    float mR = radius * 0.14;
    vec2 dm = c - m;
    bool inMoon = length(dm) < mR;
    if (inMoon && moonFront)
        return 0.3 + 0.7 * lambert(dm / mR);
    if (dist < radius) {
        vec2 n = d / radius;
        float nz = sqrt(max(0.0, 1.0 - dot(n, n)));
        float l = pow(lambert(n), 1.3);
        float lat = asin(clamp(n.y, -1.0, 1.0));
        float lon = atan(n.x, nz) + spin;
        float pat = 0.5 + 0.22 * sin(3.0 * lon + 2.1 * sin(lat * 3.0))
                        + 0.16 * sin(6.0 * lon - lat * 5.0 + 1.0) + 0.12 * cos(lat * 9.0);
        float v = l * (0.45 + 0.75 * clamp(pat, 0.0, 1.0)) + 0.03;
        if (moonFront && length(c - m - vec2(18.0, 14.0)) < mR * 1.05) v *= 0.35; // the moon's shadow
        return v;
    }
    if (inMoon)
        return 0.3 + 0.7 * lambert(dm / mR);
    float v = 0.0;
    vec2 b = vec2(cos(beam), sin(beam));
    float t = dot(d, b);
    float perp = abs(-d.x * b.y + d.y * b.x);
    float w = radius * 0.16;
    if (t < 0.0 && perp < w) {
        float k = 1.0 - perp / w;
        v = k * 0.5 * min(1.0, -t / (radius * 3.0) + 0.35);
        if (pulse >= 0.0) {
            float pos = -radius * 4.0 * (1.0 - pulse);
            float g = (t - pos) / (radius * 0.35);
            v += exp(-g * g) * 0.6 * k;
        }
    }
    if (dist < radius * 1.22) v = max(v, 0.05 * (1.0 - (dist - radius) / (radius * 0.22)));
    return v;
}

// hairline orbit: 1 where the pixel is on the tilted ellipse
float orbit(vec2 p, out float front) {
    vec2 q = p - center;
    float c = cos(-TILT), s = sin(-TILT);
    q = vec2(q.x * c - q.y * s, q.x * s + q.y * c);
    float a = radius * 1.62, bb = radius * 0.42;
    float f = (q.x * q.x) / (a * a) + (q.y * q.y) / (bb * bb) - 1.0;
    vec2 g = vec2(2.0 * q.x / (a * a), 2.0 * q.y / (bb * bb));
    float d = abs(f) / max(length(g), 1e-4);
    front = q.y > 0.0 ? 1.0 : 0.0;
    return 1.0 - smoothstep(0.0, 1.0, d);
}

void main() {
    vec2 p = qt_TexCoord0 * size;
    vec2 m = moonPos();
    bool moonFront = sin(moonAngle) > 0.0;
    vec2 cell = floor(p / dotStep);
    vec2 c = (cell + 0.5) * dotStep;
    float v = value(c, m, moonFront) + (hash(cell) - 0.5) * 0.06;
    float a = 0.0;
    if (v > 0.035) {
        float r = min(dotStep * 0.5, sqrt(v) * dotStep * 0.52);
        a = min(1.0, 0.3 + v) * (1.0 - smoothstep(r - 0.75, r + 0.75, length(p - c)));
    }
    float front;
    float o = orbit(p, front);
    float inPlanet = step(length(p - center), radius);
    // back half: dim and hidden by the planet; front half: over everything
    float oa = front > 0.5 ? o * 0.4 : o * 0.18 * (1.0 - inPlanet);
    a = max(a, oa);
    fragColor = vec4(paper.rgb, 1.0) * a * qt_Opacity;
}
