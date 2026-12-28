#version 140

#include "colormanagement.glsl"

// A window on its way to being a small moon

uniform sampler2D sampler;
uniform vec4 modulation;
uniform int textureWidth;
uniform int textureHeight;
uniform float moon;       // 0: a window, 1: a new moon, which is dark
uniform float middleX;    // the window without its shadow, as parts of the picture
uniform float middleY;
uniform float halfX;
uniform float halfY;

in vec2 texcoord0;
out vec4 fragColor;

const float PI = 3.14159265;
const vec3 IVORY = vec3(1.0, 0.93, 0.76);
const vec3 NIGHT = vec3(0.05, 0.07, 0.15);

void main()
{
    vec4 colour = texture(sampler, texcoord0);
    vec2 size = vec2(textureWidth, textureHeight);
    vec2 at = (vec2(texcoord0.x, 1.0 - texcoord0.y) - vec2(middleX, middleY)) * size;
    vec2 box = vec2(halfX, halfY) * size;
    float r = min(box.x, box.y);

    // From a window to a disc
    float becoming = smoothstep(0.0, 0.5, moon);
    vec2 outside = abs(at) - mix(box, vec2(r), becoming) + mix(min(r, 14.0), r, becoming);
    float edge = length(max(outside, 0.0)) + min(max(outside.x, outside.y), 0.0) - mix(min(r, 14.0), r, becoming);
    colour *= mix(1.0, 1.0 - clamp(0.5 + edge / max(fwidth(edge), 0.001), 0.0, 1.0), smoothstep(0.0, 0.12, moon));

    // The surface turns to moonlight, rounder towards the rim
    vec2 n = at / r;
    float bright = dot(colour.rgb, vec3(0.2126, 0.7152, 0.0722));
    float round_ = sqrt(max(0.0, 1.0 - dot(n, n)));
    vec3 surface = IVORY * (0.94 * colour.a + 0.06 * bright) * mix(0.82, 1.0, round_);
    vec3 lit = mix(colour.rgb, surface, smoothstep(0.1, 0.42, moon));

    // It wanes: the edge of the light goes over it as it does over the moon
    float light = cos(PI * smoothstep(0.3, 1.0, moon)) * sqrt(max(0.0, 1.0 - n.y * n.y));
    float day = mix(1.0, 1.0 - smoothstep(-0.07, 0.07, n.x - light), smoothstep(0.25, 0.4, moon));
    float dark = 1.0 - smoothstep(0.55, 0.95, moon);
    colour = mix(vec4(NIGHT * colour.a, colour.a) * dark, vec4(lit, colour.a), day);
    colour *= 1.0 - smoothstep(0.92, 1.0, moon);

    colour = sourceEncodingToNitsInDestinationColorspace(colour) * modulation;
    fragColor = nitsToDestinationEncoding(colour);
}
