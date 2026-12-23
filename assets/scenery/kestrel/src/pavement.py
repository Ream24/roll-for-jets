group("04 • Threshold and hardstands")
asphalt = "34404a"
cement = "829292"
lineGold = "ffbd24"
g = Kit()
for i in range(3):
    land = Kit()
    land.box(0, 0, -6, 1200, 1200, 6, "889b59")
    for s in (-1, 1):
        put("Station ground", land, (600 * s, 900 - i * 1200, 0))
g.box(0, -195, -0.5, 72, 686, 0.61, "77835a")
g.box(0, -256, 0.08, 50, 273, 0.30, "2c2e32")
for x in [-23, 23]:
    g.box(x, -256, 0.37, 1, 273, 0.09, ivory)
for j in range(10):
    g.box(0, -135 - 24 * j, 0.38, 1.88, 12, 0.09, ivory)
for sign in [-1, 1]:
    for j in range(6):
        g.box(sign * (4.4 + j * 3.1), -376, 0.38, 1.8, 20, 0.14, ivory)
        g.box(sign * (4.4 + j * 3.1), 102, 0.38, 1.8, 14, 0.14, ivory)
    for j in range(3):
        g.box(sign * 15.3, -50 - 130 * j, 0.38, 6.6, 18, 0.14, ivory)
        for k in range(2):
            g.box(sign * (12 + k * 5), -79 - 130 * j, 0.38, 1.8, 8, 0.14, ivory)
    for j in range(2):
        line(g, [(sign * 17, 61 - j * 14), (0, 51 - j * 14)], 2, lineGold, 0.47)
    g.box(sign * 270, -81, 0.015, 110, 534, 0.23, "646f72")
    g.box(sign * 145, 53, 0.025, 238, 118, 0.29, cement)
    g.box(sign * 335, 31, 0.02, 180, 112, 0.24, "747f7c")
    g.box(sign * 145, -259, 0.01, 105, 327, 0.24, cement)
    g.box(sign * 159, -66, 0.011, 241, 50, 0.36, asphalt)
    g.box(sign * 155, -341, 0.011, 263, 44, 0.36, asphalt)
    g.box(sign * 236, -120, 0.01, 42, 491, 0.37, asphalt)
    line(
        g,
        [
            (sign * 236, 120),
            (sign * 236, -326),
            (sign * 221, -341),
            (sign * 50, -341),
            (sign * 24, -319),
        ],
        1.2,
        lineGold,
        0.43,
    )
    line(g, [(sign * 225, 120), (sign * 225, -326)], 0.64, ivory, 0.43)
    line(g, [(sign * 247, 120), (sign * 247, -326)], 0.64, ivory, 0.43)
    line(
        g, [(sign * 236, -66), (sign * 52, -66), (sign * 24, -90)], 1.06, lineGold, 0.43
    )
    for j in range(4):
        y = -124 - 51 * j
        line(g, [(sign * 235, y), (sign * 155, y)], 1, lineGold, 0.43)
        g.box(sign * 154, y, 0.28, 1.5, 12, 0.14, lineGold)
        for a in range(2):
            g.box(sign * 152, y - 22 + 0.72 * a, 0.28, 76, 0.32, 0.11, ivory)
        for k in (-1, 1):
            g.box(sign * 189, y + 10 * k, 0.28, 4, 1, 0.11, lamp)
    for j in range(30):
        x = sign * 27.15
        y = 109 - 17 * j
        g.box(x, y, 0, 1.6, 2.4, 0.62, coal)
        g.box(x, y, 0.62, 1.25, 2, 0.56, ice if y > -305 else lamp)
    for j in range(13):
        g.box(sign * 22, -402 - 9 * j, 0.1, 3, 1.4, 0.49, orange)
        g.box(sign * 22, -402 - 9 * j, 0.59, 3, 1.4, 0.35, lamp)
    for j in range(12):
        g.box(sign * (45 + j * 34), 133, 0.33, 17, 0.75, 0.11, ivory)
    for j in range(3):
        offset = 99 + j * 112 if sign == 1 else 136 + j * 112
        line(g, [(sign * 249, -offset), (sign * 332, -offset)], 1.3, lineGold, 0.415)
    for j in range(6):
        yy = -91 - j * 47
        for t in (0, 1):
            g.box(sign * (51 + 5 * t), yy, 0, 2, 9, 0.24, "adbb71")
    for j in range(7):
        x = sign * (51 + 63 * j)
        g.box(x, 352, 0.022, 30, 29, 0.26, slate)
    for j in range(12):
        g.box(sign * 35.7, -373 + j * 42, 0, 3.8, 11, 0.17, "617b50")
for i in range(-2, 3):
    for j in range(4):
        g.box(6 * i, -392 - 16 * j, 0.25, 3, 2, 0.44, "!a1f298")
for j in range(6):
    x = 375 - j * 150
    for s in (-1, 1):
        g.box(x + s * 30, 192, 0.35, 1, 31, 0.12, ivory)
        for i in range(8):
            g.box(x + s * 34, 184 + i * 3, 0.35, 8, 1, 0.16, gold, s * 0.4)
    for k in range(3):
        g.box(x - 12 + 12 * k, 196, 0.35, 9, 1.1, 0.19, orange)
    label("0" + str(j + 1), (x + 18, 191, 0.452), 10, ivory, 0, True)
g.box(0, 363, 0.02, 1000, 25, 0.33, asphalt)
for j in range(29):
    g.box(-480 + 34 * j, 363, 0.35, 17, 0.92, 0.1, ivory)
put("Paved base", g)
label("18", (0, 82, 0.506), 22, ivory, pi, True)
label("36", (0, -349, 0.51), 22, ivory, 0, True)
for x, y in [(122, 48), (162, -384), (-141, -385)]:
    g = Kit()
    post(g, 0, 0, 0.42, 36, asphalt, 0, 12)
    ring(g, 0, 0, 0.49, 31, 1.2, 0.1, gold, 48)
    ring(g, 0, 0, 0.49, 23, 0.9, 0.1, ivory, 48)
    for s in [-1, 1]:
        g.box(s * 7, 0, 0.4, 4, 25, 0.16, ivory)
    g.box(0, 0, 0.4, 13, 4, 0.16, ivory)
    for i in range(12):
        a = tau * i / 12
        post(g, 34 * cos(a), 34 * sin(a), 0.83, 0.81, ice, 0.25, 8)
    put("Helipad", g, (x, y, 0))
for x, y in [(91, -45), (-88, -56)]:
    for s in (-1, 1):
        lineMark = Kit()
        for b in (-1, 1):
            line(lineMark, [(x + b * 4, y - 20 * s), (x, y - 24 * s)], 1, ivory, 0.46)
        put("Taxi", lineMark)


def barrier(x, y, w, yaw=0):
    g = Kit()
    g.box(0, 0, 0, w, 2.1, 1, slate)
    g.box(0, 0, 1, w, 1.4, 2.4, "adb3a1")
    for i in range(int(w / 4)):
        g.box(-w / 2 + 2 + 4 * i, 0, 1, 1.96, 1.6, 2.4, vermilion)
    put("Safety kerb", g, (x, y, 0.3), yaw)


for x in [-352, -312, -250, -161, 216, 287, 323, 386]:
    barrier(x, -9, 30)
for x in [-246, -130, 126, 180, 343]:
    barrier(x, 105, 29)


def fence(x, y, length, yaw):
    g = Kit()
    for j in range(length + 1):
        g.box(j * 12, 0, 0, 0.55, 0.55, 6.8, slate)
        if j % 5 == 0:
            g.box(j * 12, 0, 6.8, 0.72, 0.72, 0.42, orange)
        if j == length:
            continue
        for s in [1, -1]:
            g.beam(
                (j * 12, 0, 3.15 + 2.7 * s),
                (j * 12 + 12, 0, 3.15 - 2.7 * s),
                0.16,
                0.19,
                metal,
            )
    for h in [0.6, 5.75, 6.5]:
        g.box(length * 6, 0, h, length * 12, 0.3, 0.2, forest)
    put("Security fence", g, (x, y, 0), yaw)


for s in [-1, 1]:
    fence(s * 465, -370, 39, pi / 2)
    fence(s * 91, -445, 27, pi if s < 0 else 0)
    fence(s * 482, 120, 21, pi / 2)
fence(-480, 395, 80, 0)


def approach(x, y):
    g = Kit()
    for s in [-1, 1]:
        g.box(s * 1.1, 0, 0, 0.5, 0.75, 6, metal)
    for i in range(4):
        for j in range(3):
            g.box(
                i * 1.8 - 2.7,
                0,
                4.5 + 1.8 * j,
                1.8,
                1,
                1.8,
                ivory if (i + j) % 2 else vermilion,
            )
    post(g, 0, 0, 1, 0.69, red, 10)
    put("Approach", g, (x, y, 0))


for s in [-1, 1]:
    for j in range(3):
        approach(42 * s, -411 - j * 37)
