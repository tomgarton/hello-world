#include <SwiftUI/SwiftUI_Metal.h>
using namespace metal;

// Foil for the shiny stickers (11 December 2026). The way of doing it follows the holo finish of the
// "StickerPeel" component from React Bits that Tom pointed to: a silvery film, slanted bands of rainbow that
// slide as the light moves, and tiny flakes that each face their own way and flash when they catch the light.
// Written fresh for this app; the peel itself is `paperCurl` in Paper.metal.

static float foilHash(float2 p) {
    float3 q = fract(float3(p.x, p.y, p.x) * 0.1031);
    q += dot(q, q.yzx + 33.33);
    return fract((q.x + q.y) * q.z);
}

// The colours light splits into, kept soft enough to sit with the app's pastels.
static float3 foilSpectrum(float t) {
    float3 c = 0.5 + 0.5 * cos(6.2832 * (t + float3(0.0, 0.33, 0.67)));
    return mix(c, float3(1.0), 0.36);
}

// A quatrefoil of half-width r about the origin: 1 inside, 0 outside, soft at the rim.
static float foilQuatrefoil(float2 p, float r) {
    float2 a = abs(p);
    float lobe = min(length(a - float2(r * 0.5, 0.0)), length(a - float2(0.0, r * 0.5)));
    return 1.0 - smoothstep(r * 0.42, r * 0.5, lobe);
}

// One layer of flakes on a grid of `cells` across. Each flake faces its own way; `power` is how sharply it
// flashes, `share` how many cells hold one. Returns how lit this point is, and gives the flake's own number.
static float foilFlakes(float2 uv, float cells, float3 halfway, float power, float share, float round, thread float &number) {
    float2 cell = floor(uv * cells);
    float2 place = float2(foilHash(cell), foilHash(cell + 7.3)) * 0.6 + 0.2;
    float2 offset = fract(uv * cells) - place;
    float3 facet = normalize(float3(float2(foilHash(cell + 2.1), foilHash(cell + 5.7)) * 2.0 - 1.0, 1.6));
    float flash = pow(max(dot(facet, halfway), 0.0), power);
    float size = 0.14 + 0.2 * foilHash(cell + 9.4);
    float shape = round > 0.5
        ? 1.0 - smoothstep(size * 0.6, size, length(offset))
        : 1.0 - smoothstep(size * 0.7, size, max(abs(offset.x), abs(offset.y)));
    number = foilHash(cell + 1.7);
    return flash * shape * step(1.0 - share, foilHash(cell + 3.1));
}

// `color` coming in is the sticker's own pastel foil. `light` is where the light is over the sticker, each
// way from -1 to 1. `finish`: 0 holo, 1 cosmos, 2 glitter.
[[ stitchable ]] half4 stickerFoil(float2 position, half4 color, float2 size, float2 light, float finish) {
    if (color.a < 0.004) { return color; }
    float2 uv = position / size;
    float3 tint = float3(color.rgb) / float(color.a);
    float2 glint = 0.5 + light * 0.5;
    float2 q = uv - glint;
    float near = exp(-dot(q, q) * 3.0);
    float3 toLight = normalize(float3(q.x * -1.0, q.y * -1.0, 0.8));
    float3 halfway = normalize(toLight + float3(0.0, 0.0, 1.0));

    // The film: silver that takes a little of the sticker's own colour.
    float3 silver = mix(float3(0.82, 0.84, 0.89), tint, 0.5) * (0.9 + 0.14 * near);
    float3 rainbow = foilSpectrum((uv.x + uv.y) * 0.85 - (glint.x + glint.y) * 1.2);
    // Slanted bands, wide and soft, that travel as the light moves.
    float along = fract((uv.x - uv.y) * 1.3 + glint.x * 1.8 - glint.y * 0.6);
    float band = smoothstep(0.12, 0.4, along) * (1.0 - smoothstep(0.44, 0.78, along));
    float3 colour;
    float number = 0.0;

    if (finish < 0.5) {
        colour = mix(silver, rainbow * 1.05, clamp(band * (0.5 + 0.35 * near) + 0.1 * near, 0.0, 0.85));
        // A fine grain of flakes, as in pressed foil.
        float flash = foilFlakes(uv, 110.0, halfway, 60.0, 0.45, 1.0, number);
        colour += foilSpectrum(number + glint.x) * flash * 1.3;
        colour += float3(pow(halfway.z, 140.0) * 0.35);
    } else if (finish < 1.5) {
        // Cosmos: deeper foil, so its lights have something to shine against.
        float3 deep = mix(silver, float3(0.42, 0.4, 0.74), 0.55);
        colour = mix(deep, rainbow * 0.92, clamp(band * 0.5 + 0.25 * near, 0.0, 0.8));
        // Big soft dots and quatrefoils that light in turn, over a dust of small ones.
        float2 cell = floor(uv * 7.0);
        float2 place = float2(foilHash(cell + 4.2), foilHash(cell + 8.8)) * 0.5 + 0.25;
        float2 offset = fract(uv * 7.0) - place;
        float3 facet = normalize(float3(float2(foilHash(cell + 2.1), foilHash(cell + 5.7)) * 2.0 - 1.0, 1.9));
        float lit = 0.14 + 0.86 * pow(max(dot(facet, halfway), 0.0), 26.0);
        float radius = 0.12 + 0.2 * foilHash(cell + 6.6);
        float shape = foilHash(cell + 0.9) > 0.55
            ? foilQuatrefoil(offset, radius * 1.5)
            : 1.0 - smoothstep(radius * 0.75, radius, length(offset));
        shape *= step(0.3, foilHash(cell + 3.1));
        colour = mix(colour, mix(float3(1.0), foilSpectrum(foilHash(cell) + glint.y), 0.3), shape * lit);
        float dust = foilFlakes(uv, 34.0, halfway, 30.0, 0.5, 1.0, number);
        colour += float3(dust) * 0.9;
        colour += float3(pow(halfway.z, 140.0) * 0.2);
    } else {
        // Glitter: little rainbow, many flakes in two sizes, each flashing alone.
        colour = mix(silver, rainbow, band * 0.18);
        float grain = foilHash(floor(uv * 150.0)) * 0.1 - 0.05;
        colour += grain;
        float small = foilFlakes(uv, 76.0, halfway, 22.0, 0.8, 0.0, number);
        colour += mix(float3(1.0), foilSpectrum(number), 0.55) * small * 1.5;
        float large = foilFlakes(uv + 0.37, 34.0, halfway, 16.0, 0.55, 0.0, number);
        colour += mix(float3(1.0), foilSpectrum(number + 0.4), 0.7) * large * 1.4;
    }
    colour = min(colour, float3(1.0));
    return half4(half3(colour) * color.a, color.a);
}
