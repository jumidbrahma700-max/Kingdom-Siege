shader_type canvas_item;
render_mode unshaded;

// Clouds roll from the exterior of the screen toward its center.
// A guaranteed fully opaque frame separates the two scenes.
uniform float cover : hint_range(0.0, 1.0) = 1.0;
float hash(vec2 p) {
    return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}
float noise2(vec2 p) {
    vec2 i = floor(p);
    vec2 f = fract(p);
    f = f*f*(3.0-2.0*f);
    return mix(mix(hash(i), hash(i+vec2(1,0)), f.x),
               mix(hash(i+vec2(0,1)), hash(i+vec2(1,1)), f.x), f.y);
}
void fragment() {
    vec2 p=UV*vec2(9.5,5.4);
    p.x += TIME * 0.32;
    float n = noise2(p)*0.63 + noise2(p*2.0)*0.25 + noise2(p*4.0)*0.12;
    float edge = min(min(UV.x, 1.0-UV.x)*1.77, min(UV.y, 1.0-UV.y));
    float boundary = mix(-0.24, 0.78, cover);
    float alpha = 1.0-smoothstep(boundary-0.065, boundary+0.065, edge+(n-0.5)*0.25);
    vec3 col = mix(vec3(0.73,0.81,0.88),vec3(1.0,0.99,0.96),smoothstep(0.12,0.83,n));
    COLOR=vec4(col, cover<=0.001 ? 0.0 : (cover>=0.999 ? 1.0 : alpha));
}
