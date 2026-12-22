// Boo's big sibling: a small ghost that lives inside your prompt box.
// It stands on the bottom line at the right, sleeps there, and jumps for joy when
// you come back to Ghostty. boo.zsh sends one of 50 moods, hidden in tiny
// (invisible) changes to palette colours 16 and 232.
// Tweak these:
const float SIZE    = 0.58;  // body radius, in text rows
const float OPACITY = 0.85;  // 0 = invisible, 1 = solid
const float RIGHT   = 4.5;   // distance from the right edge, in text rows
const float NAP     = 30.0;  // quiet seconds before it falls asleep

// Per mood: eyes, mouth, motion, extra, hat, tint (4 bits each)
const int MOODS[50] = int[50](
    16, 1280, 1048849, 2114146, 3171171, 4198678, 7544836, 5256505,
    6324545, 6718481, 1155393, 4301127, 5279788, 3167833, 3191349, 2142763,
    1074196, 7364664, 7365720, 6717799, 5264899, 263472, 5527097, 5243161,
    3150964, 1508656, 5780794, 1049688, 6291809, 3191921, 5272605, 5801482,
    5256467, 7667736, 32785, 5279788, 3171164, 276025, 1344845, 4199237,
    4198520, 6325313, 3159414, 4682776, 5472307, 7341113, 7538024, 6292570,
    2278423, 3765322
);

float disc(vec2 p, vec2 r, float aa) {
    float d = (length(p / r) - 1.0) * min(r.x, r.y);
    return 1.0 - smoothstep(-aa, aa, d);
}
float box(vec2 p, vec2 b, float aa) {
    vec2 q = abs(p) - b;
    return 1.0 - smoothstep(-aa, aa, max(q.x, q.y));
}
float seg(vec2 p, vec2 a, vec2 b, float w, float aa) {
    vec2 pa = p - a, ba = b - a;
    float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0);
    return 1.0 - smoothstep(w - aa, w + aa, length(pa - ba * h));
}
// Half ring. up = 1 draws an arch, up = -1 draws a bowl.
float arc(vec2 p, float r, float w, float up, float aa) {
    return (1.0 - smoothstep(w - aa, w + aa, abs(length(p) - r))) * step(p.y * up, 0.0);
}
float cone(vec2 p, float w, float h, float aa) { // tip at y = -h, base at y = 0
    float d = max(abs(p.x) - w * (p.y + h) / h, p.y);
    return (1.0 - smoothstep(-aa, aa, d)) * step(-h, p.y);
}
float heart(vec2 q, float aa) {
    q.y = -q.y;
    float d = length(vec2(q.x, q.y - 0.75 * sqrt(abs(q.x)))) - 1.0;
    return 1.0 - smoothstep(-aa, aa, d);
}
float hash(float n) { return fract(sin(n * 91.7) * 4375.5); }
vec2 cursorMid(vec4 c) { return c.xy + vec2(0.5, -0.5) * c.zw; }
int low2(float c) { int v = int(floor(c * 255.0 + 0.5)); return v > 3 || v < 0 ? 99 : v; }

int shellMood() {
    int r = low2(iPalette[16].r), g = low2(iPalette[16].g), b = low2(iPalette[16].b);
    int m = r * 16 + g * 4 + b;
    return m < 50 ? m : 0;
}
// boo.zsh hides the ghost while a command runs or when text needs the space.
bool hidden() { return low2(iPalette[232].b - 8.0 / 255.0) == 1; }

void over(inout vec3 c, inout float a, vec3 nc, float na) {
    c = mix(c, nc, na);
    a = max(a, na);
}

void mainImage(out vec4 fragColor, in vec2 fragCoord) {
    vec2 res = iResolution.xy;
    vec4 term = texture(iChannel0, fragCoord / res);
    fragColor = term;

    int mood = shellMood();
    float idle = iTime - iTimeCursorChange;
    float back = iTime - iTimeFocus;
    bool here = iFocus > 0;
    float fresh = exp(-idle * 0.8);          // strong right after something happens
    if (here && back < 3.5) {                // you came back!
        mood = 8;
        fresh = 1.0 - smoothstep(2.5, 3.5, back);
        idle = min(idle, back);
    }
    bool asleep = !here || mood == 6 || (idle > NAP && mood < 7 && mood != 4);
    if (asleep) mood = 6;
    float nap = asleep ? 1.0 : 0.0;

    int k = MOODS[mood];
    int eyes = k & 15, mouth = (k >> 4) & 15, motion = (k >> 8) & 15;
    int extra = (k >> 12) & 15, hat = (k >> 16) & 15, tintId = (k >> 20) & 15;

    // ---- where: on the bottom line of the box, one row below the cursor
    if (hidden()) return;
    float cell = clamp(iCurrentCursor.w, 8.0, 120.0);
    float R = SIZE * cell;
    vec2 now = cursorMid(iCurrentCursor);
    float floorY = now.y + cell;
    float st = min(iTime, iTimeCursorChange + NAP);           // stops strolling to sleep
    float x = res.x - cell * (RIGHT + 1.5 * sin(st * 0.45));
    x = mix(res.x + R * 2.0, x, smoothstep(0.0, 1.2, iTime)); // walks in at the start
    vec2 pos = vec2(x, floorY - R * 1.06);

    float hop = 0.0, lean = 0.0;
    float walk = abs(cos(st * 0.45)) * (1.0 - nap);
    lean = 0.05 * sin(iTime * 7.0) * walk;
    hop = 0.05 * abs(sin(iTime * 7.0)) * walk;
    if (motion == 1) hop += abs(sin(iTime * 6.5)) * (0.06 + 0.55 * fresh);
    if (motion == 2) pos.x += sin(iTime * 38.0) * R * 0.14 * fresh;
    if (motion == 3) pos.x += sin(iTime * 47.0) * R * 0.035;
    if (motion == 4) lean += 0.16 * sin(iTime * 2.4);
    if (motion == 5) hop += 0.05 * abs(sin(iTime * 5.0));
    if (motion == 6) lean += 0.20;
    pos.y -= hop * R;

    // ---- local space: radius 1, y down, feet at y = 1.04
    vec2 w = (fragCoord - pos) / R;
    if (abs(w.x) > 2.4 || w.y < -2.9 || w.y > 1.6) return;
    vec2 p = w;
    p.x += lean * (p.y - 1.04);
    float squash = mix(1.0, 0.70 + 0.03 * sin(iTime * 1.8), nap);  // lies down, breathing
    p.y = (p.y - 1.04) / squash + 1.04;
    p.x /= mix(1.0, 1.16, nap);
    float aa = 1.4 / R;

    // Never draw outside the two lines.
    float inside = smoothstep(now.y - cell + 1.0, now.y - cell + 3.0, fragCoord.y)
                 * (1.0 - smoothstep(floorY - 2.0, floorY, fragCoord.y));

    // ---- body
    float hem = 0.98 + 0.07 * sin(p.x * 9.5 + iTime * 3.0);
    float side = p.y < 0.0 ? length(p) - 1.0 : abs(p.x) - 1.0;
    float d = max(side, p.y - hem);
    float body = 1.0 - smoothstep(-aa, aa, d);
    float glow = 0.13 * exp(-3.0 * max(length(p) - 1.0, 0.0)) * (1.0 - smoothstep(1.3, 1.9, length(p)));

    vec3 tint = vec3(1.0);
    if (tintId == 1) tint = vec3(0.72, 1.0, 0.78);
    if (tintId == 2) tint = vec3(1.0, 0.60, 0.64);
    if (tintId == 3) tint = vec3(1.0, 0.82, 0.60);
    if (tintId == 4) tint = vec3(1.0, 0.72, 0.87);
    if (tintId == 5) tint = vec3(0.68, 0.86, 1.0);
    if (tintId == 6) tint = vec3(1.0, 0.96, 0.62);
    if (tintId == 7) tint = vec3(0.80, 0.80, 0.90);
    vec3 col = mix(vec3(0.97, 0.96, 1.0), vec3(0.74, 0.72, 0.98), smoothstep(-0.6, 1.1, p.y)) * tint;
    vec3 ink = vec3(0.12, 0.10, 0.22);

    // ---- face
    vec2 look = now - pos;
    look = look / max(length(look), 1.0) * 0.09 * (1.0 - nap);
    if (eyes == 9) look = vec2(0.12, -0.05);
    vec2 f = p - look;
    vec2 e = vec2(abs(f.x) - 0.36, f.y + 0.15);
    float bt = mod(iTime, 4.3);
    float open = max(1.0 - smoothstep(0.0, 0.08, bt) * (1.0 - smoothstep(0.08, 0.16, bt)), 0.12);
    float eye = 0.0, shine = 0.0;
    bool arch = eyes == 1 || (eyes == 13 && f.x < 0.0);
    if (arch)            eye = arc(e - vec2(0.0, 0.06), 0.15, 0.045, 1.0, aa);
    else if (eyes == 2)  eye = max(seg(e, vec2(-0.12), vec2(0.12), 0.04, aa), seg(e, vec2(-0.12, 0.12), vec2(0.12, -0.12), 0.04, aa));
    else if (eyes == 4)  eye = arc(e + vec2(0.0, 0.04), 0.14, 0.04, -1.0, aa);
    else if (eyes == 5)  eye = max(seg(e, vec2(0.12, -0.11), vec2(-0.10, 0.0), 0.04, aa), seg(e, vec2(0.12, 0.11), vec2(-0.10, 0.0), 0.04, aa));
    else if (eyes == 6)  { eye = 0.0; col = mix(col, vec3(0.93, 0.20, 0.42), heart(e / 0.17, aa / 0.17)); }
    else if (eyes == 10) eye = max(1.0 - smoothstep(0.035 - aa, 0.035 + aa, abs(length(e) - 0.17)), disc(e - 0.06 * vec2(cos(iTime * 5.0), sin(iTime * 5.0)), vec2(0.06), aa));
    else {
        vec2 r = vec2(0.15, 0.21);
        if (eyes == 3 || eyes == 7) r *= 1.32;
        eye = disc(e, r * vec2(1.0, open), aa);
        shine = disc(vec2(f.x - 0.05, 0.0) * 0.0 + vec2(abs(f.x - 0.05) - 0.36, f.y + 0.23), vec2(eyes == 7 ? 0.085 : 0.05), aa) * step(0.6, open);
        if (eyes == 8)  { eye *= step(-0.02, e.y); shine = 0.0; eye = max(eye, seg(e, vec2(-0.17, -0.02), vec2(0.17, -0.02), 0.03, aa)); }
        if (eyes == 11) eye = max(eye * step(-0.10 - 0.5 * e.x, e.y + 0.05), seg(e, vec2(-0.20, -0.13), vec2(0.18, -0.32), 0.045, aa));
        if (eyes == 12) eye = max(eye, seg(e, vec2(-0.16, -0.36), vec2(0.18, -0.26), 0.035, aa));
    }
    col = mix(col, vec3(1.0, 0.50, 0.64), 0.7 * disc(vec2(abs(f.x) - 0.64, f.y - 0.16), vec2(0.15, 0.09), aa * 3.0));
    col = mix(col, ink, eye);
    col = mix(col, vec3(1.0), shine);

    vec2 m = f - vec2(0.0, 0.27);
    float mo = 0.0;
    if (mouth == 0) mo = disc(m, vec2(0.09, 0.05 + 0.07 * exp(-idle * 1.5) * (1.0 - nap)), aa);
    if (mouth == 1) mo = arc(m + vec2(0.0, 0.07), 0.15, 0.04, -1.0, aa);
    if (mouth == 2) mo = arc(m - vec2(0.0, 0.10), 0.15, 0.04, 1.0, aa);
    if (mouth == 3) mo = seg(m, vec2(-0.11, 0.0), vec2(0.11, 0.0), 0.035, aa);
    if (mouth == 4) mo = disc(m + vec2(0.0, 0.06), vec2(0.19, 0.23), aa) * step(-0.06, m.y);
    if (mouth == 5) mo = (1.0 - smoothstep(0.035 - aa, 0.035 + aa, abs(m.y - 0.05 * sin(m.x * 26.0)))) * step(abs(m.x), 0.19);
    if (mouth == 6) mo = disc(m - vec2(0.0, 0.05), vec2(0.13, 0.18), aa);
    if (mouth == 7) mo = arc(vec2(abs(m.x) - 0.09, m.y), 0.09, 0.035, -1.0, aa);
    col = mix(col, ink, mo);
    if (mouth == 4) col = mix(col, vec3(0.95, 0.42, 0.50), disc(m - vec2(0.0, 0.13), vec2(0.10, 0.06), aa) * mo);

    // ---- things worn or floating nearby. Coloured c, coverage a.
    vec3 c = col;
    float a = 0.0;
    vec2 h = p - vec2(0.0, -0.86);
    if (hat == 1) {
        float s = cone(h, 0.42, 0.95, aa);
        over(c, a, mix(vec3(0.98, 0.45, 0.70), vec3(0.45, 0.80, 1.0), step(0.5, fract(h.y * 3.2 + h.x))), s);
        over(c, a, vec3(1.0, 0.9, 0.4), disc(h - vec2(0.0, -0.98), vec2(0.12), aa));
    }
    if (hat == 2 || hat == 3) {
        vec3 cloth = hat == 2 ? vec3(0.90, 0.20, 0.25) : vec3(0.40, 0.48, 0.90);
        vec2 q = h; q.x -= 0.55 * pow(clamp(-h.y / 0.9, 0.0, 1.0), 2.0);
        over(c, a, cloth, cone(q, 0.72, 0.9, aa));
        over(c, a, vec3(1.0), box(h - vec2(0.0, 0.03), vec2(0.74, 0.10), aa));
        over(c, a, vec3(1.0), disc(h - vec2(0.55, -0.88), vec2(0.14), aa));
    }
    if (hat == 4) {
        vec2 g = vec2(abs(f.x) - 0.36, f.y + 0.15);
        over(c, a, vec3(0.35, 0.25, 0.45), 1.0 - smoothstep(0.04 - aa, 0.04 + aa, abs(length(g) - 0.29)));
        over(c, a, vec3(0.35, 0.25, 0.45), box(f + vec2(0.0, 0.17), vec2(0.08, 0.035), aa));
    }
    if (hat == 5) {
        vec2 g = vec2(abs(f.x) - 0.36, f.y + 0.13);
        over(c, a, vec3(0.05, 0.05, 0.10), max(box(g, vec2(0.28, 0.17), aa), box(f + vec2(0.0, 0.24), vec2(0.95, 0.05), aa)));
        over(c, a, vec3(0.55, 0.60, 0.80), seg(g, vec2(-0.12, 0.06), vec2(0.0, -0.08), 0.025, aa));
    }
    if (hat == 6) {
        float spikes = -0.28 - 0.24 * abs(fract(h.x * 2.4 + 0.5) - 0.5) * 2.0;
        over(c, a, vec3(1.0, 0.80, 0.25), box(vec2(h.x, 0.0), vec2(0.52, 1.0), aa) * step(spikes, h.y) * step(h.y, 0.08));
        over(c, a, vec3(0.90, 0.25, 0.40), disc(h + vec2(0.0, 0.08), vec2(0.08), aa));
    }
    if (hat == 7) {
        over(c, a, vec3(0.30, 0.32, 0.45), arc(p + vec2(0.0, 0.10), 1.07, 0.07, 1.0, aa));
        over(c, a, vec3(0.95, 0.45, 0.60), disc(vec2(abs(p.x) - 1.03, p.y + 0.05), vec2(0.17, 0.27), aa));
    }
    if (hat == 8) {
        over(c, a, vec3(0.60, 0.65, 0.80), seg(h, vec2(0.0, 0.0), vec2(0.0, -0.45), 0.04, aa));
        over(c, a, mix(vec3(0.5, 0.2, 0.25), vec3(1.0, 0.35, 0.40), step(0.0, sin(iTime * 5.0))), disc(h + vec2(0.0, 0.52), vec2(0.13), aa));
    }
    if (hat == 9) {
        over(c, a, vec3(0.40, 0.25, 0.60), cone(h, 0.55, 1.15, aa));
        over(c, a, vec3(0.40, 0.25, 0.60), disc(h - vec2(0.0, 0.03), vec2(1.02, 0.13), aa));
        over(c, a, vec3(1.0, 0.65, 0.25), box(h + vec2(0.0, 0.14), vec2(0.48, 0.06), aa));
    }

    if (extra == 1) for (int i = 0; i < 3; i++) {
        float t = fract(iTime * 0.35 + float(i) * 0.333);
        vec2 q = (w - vec2(float(i - 1) * 0.95 + 0.12 * sin(iTime * 2.0 + float(i)), -0.9 - 1.3 * t)) / 0.18;
        over(c, a, vec3(1.0, 0.50, 0.70), heart(q, 0.08) * sin(t * 3.14159));
    }
    if (extra == 2) for (int i = 0; i < 3; i++) {
        float t = fract(iTime * 0.25 + float(i) * 0.333);
        float s = 0.10 + 0.12 * t;
        vec2 q = (w - vec2(1.15 + 0.7 * t, -0.2 - 1.6 * t)) / s;
        float z = max(max(seg(q, vec2(-0.8, -0.9), vec2(0.8, -0.9), 0.2, 0.1), seg(q, vec2(0.8, -0.9), vec2(-0.8, 0.9), 0.2, 0.1)), seg(q, vec2(-0.8, 0.9), vec2(0.8, 0.9), 0.2, 0.1));
        over(c, a, vec3(0.75, 0.73, 1.0), z * sin(t * 3.14159));
    }
    if (extra == 3) for (int i = 0; i < 3; i++)
        over(c, a, vec3(0.75, 0.85, 1.0), disc(w - vec2(float(i - 1) * 0.34, -1.75), vec2(0.10), aa) * (0.3 + 0.7 * max(sin(iTime * 4.0 - float(i) * 0.9), 0.0)));
    vec2 s = w - vec2(1.35, -1.05 + 0.05 * sin(iTime * 5.0));
    if (extra == 4) over(c, a, vec3(1.0, 0.45, 0.45), max(seg(s, vec2(0.04, -0.45), vec2(0.0, 0.02), 0.075, aa), disc(s - vec2(-0.01, 0.25), vec2(0.085), aa)));
    if (extra == 5) over(c, a, vec3(1.0, 0.85, 0.45), max(max(arc(s + vec2(0.0, 0.25), 0.19, 0.06, 1.0, aa), seg(s, vec2(0.19, -0.25), vec2(0.0, 0.02), 0.06, aa)), disc(s - vec2(0.0, 0.25), vec2(0.075), aa)));
    if (extra == 6) {
        float t = fract(iTime * 0.7);
        vec2 q = w - vec2(1.12, -0.75 + 0.5 * t);
        over(c, a, vec3(0.45, 0.80, 1.0), max(disc(q, vec2(0.11), aa), cone(q - vec2(0.0, -0.03), 0.10, 0.26, aa)) * (1.0 - t * t));
    }
    if (extra == 7) for (int i = 0; i < 2; i++) {
        float t = fract(iTime * 0.4 + float(i) * 0.5);
        vec2 q = w - vec2((float(i) - 0.5) * 2.5 + 0.1 * sin(iTime * 3.0), -0.5 - 1.2 * t);
        over(c, a, vec3(0.70, 0.90, 1.0), max(max(disc(q, vec2(0.12, 0.09), aa), seg(q, vec2(0.10, 0.0), vec2(0.10, -0.42), 0.03, aa)), seg(q, vec2(0.10, -0.42), vec2(0.26, -0.30), 0.04, aa)) * sin(t * 3.14159));
    }
    if (extra == 8) for (int i = 0; i < 5; i++) {
        float n = float(i), tw = max(sin(iTime * 3.0 + n * 2.1), 0.0);
        vec2 q = abs(w - vec2(1.55 * cos(n * 1.3 + 3.3), -0.55 + 1.2 * sin(n * 1.3 + 3.3)));
        over(c, a, vec3(1.0, 0.95, 0.60), 1.0 - smoothstep(0.0, 0.12, (sqrt(q.x) + sqrt(q.y)) - 0.42 * tw));
    }
    if (extra == 9) {
        float t = fract(iTime * 0.6);
        over(c, a, vec3(0.45, 0.80, 1.0), disc(vec2(abs(f.x) - 0.40, f.y - 0.10 - 0.55 * t), vec2(0.07, 0.11), aa) * (1.0 - t));
    }
    if (extra == 10) for (int i = 0; i < 14; i++) {
        float n = float(i), t = fract(iTime * 0.45 + hash(n));
        vec2 q = w - vec2((hash(n + 7.0) - 0.5) * 4.0, -2.5 + 3.2 * t);
        float an = iTime * 4.0 + n;
        q = mat2(cos(an), -sin(an), sin(an), cos(an)) * q;
        over(c, a, 0.6 + 0.4 * cos(vec3(0.0, 2.1, 4.2) + n * 1.7), box(q, vec2(0.10, 0.05), aa) * (1.0 - t));
    }
    if (extra == 11) for (int i = 0; i < 2; i++) {
        float t = fract(iTime * 0.8 + float(i) * 0.5);
        vec2 q = vec2(abs(w.x) - 0.85 - 0.35 * t, w.y + 1.0 + 0.7 * t);
        over(c, a, vec3(0.92), disc(q, vec2(0.10 + 0.13 * t), aa * 3.0) * 0.8 * (1.0 - t));
    }
    if (extra == 12) for (int i = 0; i < 14; i++) {
        float n = float(i), t = fract(iTime * 0.16 + hash(n));
        vec2 q = w - vec2((hash(n + 3.0) - 0.5) * 4.4 + 0.15 * sin(iTime + n), -2.7 + 3.6 * t);
        over(c, a, vec3(1.0), disc(q, vec2(0.065), aa) * sin(t * 3.14159));
    }

    // ---- paint only on plain background, so text always stays on top
    float bg = 1.0 - smoothstep(0.03, 0.22, distance(term.rgb, iBackgroundColor));
    float shape = max(body, a);
    vec3 paint = mix(vec3(0.75, 0.73, 1.0) * tint, c, shape);
    float alpha = max(max(body * OPACITY, a * min(OPACITY + 0.25, 1.0)), glow) * bg * inside;
    fragColor = vec4(mix(term.rgb, paint, alpha), mix(term.a, 1.0, alpha)); // solid ghost on a see-through window
}
