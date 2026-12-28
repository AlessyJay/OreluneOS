#version 140

#include "colormanagement.glsl"

// A curved band of moonlight that goes up over a window while it opens

uniform sampler2D sampler;
uniform vec4 modulation;
uniform int textureWidth;
uniform int textureHeight;
uniform float rise; // 0 to 1

in vec2 texcoord0;
out vec4 fragColor;

void main()
{
    vec4 colour = texture(sampler, texcoord0);

    // The top of a large disc that comes up from below
    vec2 at = vec2((texcoord0.x - 0.5) * float(textureWidth) / float(textureHeight), texcoord0.y);
    float above = length(at + vec2(0.0, 1.6)) - mix(1.5, 2.9, rise);
    float glint = above > 0.0 ? exp(-above * above * 160.0) : exp(-above * above * 14.0);
    colour.rgb += vec3(1.0, 0.93, 0.76) * glint * 0.2 * (1.0 - rise) * colour.a;

    colour = sourceEncodingToNitsInDestinationColorspace(colour) * modulation;
    fragColor = nitsToDestinationEncoding(colour);
}
