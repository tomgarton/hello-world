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

// The sticker's edge peeled back (11 December 2026, second go: the potty card's `paperCurl` was too plain
// next to the reference). The same rolling as `paperCurl`: the sticker rolls round a thin cylinder lying on
// the page and lies face down beyond it. What is added: soft edges, a back with a sheen along the roll and a
// little grain, and the peeled part's soft shadow on the sticker and on the page beside it.
static float peelCover(float2 q, float2 size, SwiftUI::Layer layer) {
    if (q.x < 0.0 || q.y < 0.0 || q.x > size.x || q.y > size.y) { return 0.0; }
    return float(layer.sample(q).a);
}

// How much of the sticker's back is over point p: on the roll, or lying flat beyond it.
static float peelBack(float2 p, float2 axis, float2 n, float R, float2 size, SwiftUI::Layer layer) {
    float d = dot(p - axis, n);
    if (d > R) { return 0.0; }
    float2 foot = p - n * d;
    float pi = 3.14159265;
    float along = d >= 0.0 ? pi * R - asin(clamp(d / R, 0.0, 1.0)) * R : pi * R - d;
    return peelCover(foot + n * along, size, layer);
}

[[ stitchable ]] half4 stickerPeel(float2 position, SwiftUI::Layer layer, float2 size, float2 corner, float2 pull, float radius, half4 back, float sheen) {
    float len = length(pull);
    if (len < 0.5) { return layer.sample(position); }
    float2 n = -pull / len;                       // towards the edge that is lifted
    float2 axis = corner + pull;                  // a point on the roll's axis
    float R = min(radius, len * 0.45);            // the roll starts thin
    float d = dot(position - axis, n);
    float2 foot = position - n * d;
    float pi = 3.14159265;

    // What lies on the page here: the sticker, flat or climbing the roll, or nothing.
    half4 under = half4(0.0);
    if (d < 0.0) {
        under = layer.sample(position);
    } else if (d <= R) {
        float a = asin(clamp(d / R, 0.0, 1.0));
        float2 q = foot + n * (a * R);
        if (q.x >= 0.0 && q.y >= 0.0 && q.x <= size.x && q.y <= size.y) {
            under = layer.sample(q);
            under.rgb *= half(1.0 - 0.45 * (a / (pi * 0.5)));
        }
    }

    // The peeled part's shadow: its own outline, moved down and right and softened.
    float2 fall = float2(0.35, 0.7) * R + float2(1.0, 2.0);
    float soft = 2.0 + R * 0.5;
    float shade = 0.0;
    for (int i = 0; i < 28; i++) {
        float turn = float(i) * 2.39996;
        float reach = sqrt((float(i) + 0.5) / 28.0) * soft;
        shade += peelBack(position - fall + float2(cos(turn), sin(turn)) * reach, axis, n, R, size, layer);
    }
    shade = shade / 28.0 * 0.42;
    // Close under the roll it is darkest.
    if (d < 0.0) { shade = max(shade, 0.3 * exp(d / (R * 0.8)) * float(under.a)); }
    half4 colour = half4(under.rgb * half(1.0 - shade), under.a + (1.0 - under.a) * half(shade * 0.75));

    // The back of the sticker on top.
    float cover = peelBack(position, axis, n, R, size, layer);
    if (cover > 0.004) {
        float light = 0.98;
        if (d >= 0.0) {
            float a = asin(clamp(d / R, 0.0, 1.0));
            // Round the roll: bright where it faces up, a line of sheen along it, dark where it turns under.
            light = 0.62 + 0.3 * cos(a) + 0.22 * sheen * exp(-pow((a - 0.5) / 0.2, 2.0));
        } else {
            // Lying flat: a touch darker next to the roll, where it is still coming down.
            light = 0.98 - 0.1 * exp(d / (R * 1.2));
        }
        float rough = 0.03 + 0.05 * (1.0 - sheen);    // paper is rougher than vinyl
        float grain = (foilHash(floor(position * 2.0)) - 0.5) * rough;
        half3 paper = back.rgb * half(light + grain);
        colour = half4(mix(colour.rgb, paper, half(cover)), max(colour.a, half(cover)));
    }
    return colour;
}
