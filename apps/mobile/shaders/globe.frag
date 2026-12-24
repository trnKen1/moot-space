#version 460 core
#include <flutter/runtime_effect.glsl>

// Wraps a flat 2:1 map of the earth around a ball and draws the half you see.
// This runs once for every pixel, so there is no 3D model anywhere: each pixel
// works out which point of the ball it's looking at, then looks up its colour.

uniform vec2 uSize;     // the square the globe is drawn in, in pixels
uniform float uAngle;   // how far around you've moved, in radians
uniform float uTilt;    // how far up you've moved, in radians
uniform sampler2D uMap; // the middle of the map faces the sun

out vec4 fragColor;

const float PI = 3.14159265359;

void main() {
  // Where this pixel is on the globe's face: -1 to 1 both ways, 0 in the middle.
  vec2 p = FlutterFragCoord().xy / uSize * 2.0 - 1.0;
  float fromCentre = length(p);

  // Fade out over the last pixel or so, so the edge isn't jagged.
  float inside = 1.0 - smoothstep(1.0 - 3.0 / uSize.x, 1.0, fromCentre);

  // On a ball of radius 1, x² + y² + z² = 1. We know x and y, so this is how far
  // the surface bulges towards you here.
  float z = sqrt(max(0.0, 1.0 - fromCentre * fromCentre));

  // Moving up tips the ball towards you. That turns y and z into each other and
  // leaves x alone. (y points down here, so the north pole is at y = -1.)
  float y = p.y * cos(uTilt) - z * sin(uTilt);
  z = p.y * sin(uTilt) + z * cos(uTilt);

  float longitude = atan(p.x, z) + uAngle;
  float latitude = asin(clamp(y, -1.0, 1.0));

  vec2 onMap = vec2(fract(longitude / (2.0 * PI)), latitude / PI + 0.5);
  fragColor = texture(uMap, onMap) * inside;
}
