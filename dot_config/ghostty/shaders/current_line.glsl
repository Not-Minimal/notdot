// Franja de la línea actual (propio, no viene de ghostty-cursor-shaders)
// Resalta de lado a lado la fila del cursor, un poco más alta que la línea,
// y se desliza con animación al subir o bajar de fila. Funciona en la shell
// y en nvim. Se combina con la estela de cursor_warp.glsl (va antes en config).

vec3 sRGBToLinear(vec3 c) {
    return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), c));
}

// --- CONFIGURACIÓN ---
const float DURATION = 0.15;  // segundos que tarda en deslizarse a la nueva fila
// Color de la franja: blanco suave (aclara el fondo). Para otro tono, p. ej.
// vec3(0.8, 0.9, 1.0) azulado; para el color del cursor: iCurrentCursorColor.rgb
const vec3 BAND_COLOR = vec3(1.0, 1.0, 1.0);
const float BAND_ALPHA = 0.06; // intensidad (0.0 invisible, 1.0 opaco)
const float EXTRA = 0.15;      // alto extra arriba y abajo, en fracción de la línea
const float SOFT = 2.0;        // bordes suavizados, en píxeles

float easeOutCubic(float x) {
    return 1.0 - pow(1.0 - x, 3.0);
}

void mainImage(out vec4 fragColor, in vec2 fragCoord) {
    fragColor = texture(iChannel0, fragCoord.xy / iResolution.xy);

    float h = iCurrentCursor.w;
    if (h <= 0.0) {
        return;
    }

    // iCurrentCursor.xy es la esquina superior izquierda (origen abajo a la izquierda)
    float curY = iCurrentCursor.y - h * 0.5;
    float prevY = iPreviousCursor.y - iPreviousCursor.w * 0.5;
    if (iPreviousCursor.w <= 0.0) {
        prevY = curY;
    }

    float t = clamp((iTime - iTimeCursorChange) / DURATION, 0.0, 1.0);
    float y = mix(prevY, curY, easeOutCubic(t));

    float bandHalf = h * (0.5 + EXTRA);
    float d = abs(fragCoord.y - y) - bandHalf;
    float a = BAND_ALPHA * (1.0 - smoothstep(-SOFT, SOFT, d));

    vec3 color = sRGBToLinear(BAND_COLOR);
    fragColor.rgb = mix(fragColor.rgb, color, a);
}
