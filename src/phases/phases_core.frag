#version 140

// The screen as it was, on top of the screen as it is now. The new one comes in from the right, along the edge between
// day and night on a moon as large as the screen: a growing crescent, half, and full.

uniform sampler2D sampler; // as it was
uniform vec2 size;         // of the screen, in device pixels
uniform float phase;       // 0 to 1
uniform float pixel;       // one logical pixel in device pixels
uniform float night;       // 1 if it gets dark, 0 if it gets light

in vec2 texcoord0;
out vec4 fragColor;

const float PI = 3.14159265;
const vec3 IVORY = vec3(1.0, 0.93, 0.76);

void main()
{
    float r = length(size) * 0.5 + 2.0 * pixel;
    vec2 n = (texcoord0 - 0.5) * size / r;
    float past = (n.x - cos(PI * phase) * sqrt(max(0.0, 1.0 - n.y * n.y))) * r / pixel; // how far inside the new part, in logical pixels

    float old = 1.0 - smoothstep(-1.0, 1.0, past);
    // Moonlight along the edge. It falls on the light side and fades as the edge leaves the screen
    float side = mix(past, -past, night);
    float glow = side > 0.0 ? 0.42 * exp(-side / 70.0) : 0.3 * exp(side / 45.0) + 0.12 * exp(side / 5.0);
    glow *= smoothstep(0.0, 0.12, phase) * (1.0 - smoothstep(0.88, 1.0, phase));

    fragColor = vec4(texture(sampler, texcoord0).rgb * old * (1.0 - glow) + IVORY * glow, max(old, glow));
}
