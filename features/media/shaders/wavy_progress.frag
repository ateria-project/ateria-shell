// Wavy media progress. Rebuild the checked-in pack with:
//   qsb --qt6 -O wavy_progress.frag -o wavy_progress.frag.qsb

#version 440

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 itemSize;
    float head;
    float phase;
    float amplitude;
    float wavelength;
    float thickness;
    float leftPad;
    float dpr;
    vec4 waveColor;
};

const float TAU = 6.283185307179586;

void main() {
    vec2 point = qt_TexCoord0 * itemSize;
    float x = point.x - leftPad;
    float center = itemSize.y * 0.5;

    if (head <= 0.0 || x > head) {
        fragColor = vec4(0.0);
        return;
    }

    // Travelling sine wave, smoothstep-tapered over the last half wavelength
    // so it always lands on the centre line under the thumb.
    float k = TAU / wavelength;
    float taperLength = min(wavelength * 0.5, head);
    float taper = clamp((head - x) / taperLength, 0.0, 1.0);
    float eased = taper * taper * (3.0 - 2.0 * taper);
    float amp = amplitude * eased;
    float angle = k * x + phase;
    float wave = sin(angle);
    float y = center + amp * wave;

    float distanceToCurve;
    if (x < 0.0) {
        // Round cap at the start of the played track.
        float capY = center + amplitude * sin(phase);
        distanceToCurve = length(vec2(x, point.y - capY));
    } else {
        // Perpendicular distance using the local slope, so the stroke keeps
        // its width on the steep parts of the wave.
        float dEased = -6.0 * taper * (1.0 - taper) / taperLength;
        float slope = amplitude * dEased * wave + amp * k * cos(angle);
        distanceToCurve = abs(point.y - y) * inversesqrt(1.0 + slope * slope);
    }

    // One-device-pixel antialiasing band, independent of the display scale.
    float radius = thickness * 0.5;
    float aa = 0.5 / max(dpr, 1.0);
    float alpha = 1.0 - smoothstep(radius - aa, radius + aa, distanceToCurve);

    float a = alpha * waveColor.a * qt_Opacity;
    fragColor = vec4(waveColor.rgb * a, a);
}
