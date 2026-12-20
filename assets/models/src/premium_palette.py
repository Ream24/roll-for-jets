"""Palette for the premium airframes and their crystal formations."""

tiers = [
    "Rare",
    "Epic",
    "Legendary",
    "Mythic",
    "Exotic",
    "Chromatic",
    "DarkMatter",
    "Godly",
    "Astral",
    "Ethereal",
    "Infinite",
]
palettes = [
    "246ae9 e5effd 122b54 6feaff 0756ff 56eaff",
    "462781 ba52fc 1b1637 dfaaff 8428fa ffbffa",
    "ef9112 fff2cc 2b222d ffd83a e35a00 ffea65",
    "e1e9fa f51e60 381735 ff7998 fe1458 ffc86f",
    "0b5855 11efb0 0b2232 ff4183 00ce83 9bffcf",
    "a3b3d2 f42c87 29234a 73f8ff 41d6ff ff61c2",
    "25203e 9934ff 100d23 dc72ff 6004ee f078ff",
    "eeeadd f4ab28 282541 ffe782 ff750f fff798",
    "182e6a 5284ff 101734 f8d592 3752ef 55faff",
    "b0d7e8 59dafa 2862a2 e2ffff 209aff 8cffff",
    "1b2342 cfd8f2 080e23 52eeff 7137ff 3efaff",
]


def rgb(c):
    return list(bytes.fromhex(c))


def colors(t):
    p = dict(
        zip(
            ("Shell", "Stripe", "Ink", "Lit", "Deep", "Hot"),
            palettes[tiers.index(t)].split(),
            strict=False,
        )
    )
    i = tiers.index(t)
    metal = [
        "cce3fe",
        "f5cbb0",
        "ffd583",
        "ffc4a0",
        "e3b571",
        "f3f5ff",
        "b99ed9",
        "f1a32a",
        "f6bf66",
        "effaff",
        "c5e0ff",
    ][i]
    coat = [
        "114496",
        "351560",
        "9d460e",
        "90203d",
        "05695c",
        "345588",
        "452c66",
        "945115",
        "174098",
        "52abd2",
        "343c65",
    ][i]
    gem = [
        "73d8ff",
        "dc75ff",
        "ffb435",
        "ff3266",
        "15ffbf",
        "ff6aed",
        "b648ff",
        "ffad29",
        "40aaff",
        "83faff",
        "23f4ff",
    ][i]
    return p | {
        "Metal": metal,
        "Coat": coat,
        "Satin": "5d708c",
        "Onyx": "101825",
        "Chrome": "cadcea",
        "Power": gem,
        "Heart": "f5ffff",
        "Midnight": "091326",
        "Alloy": "5c728d",
        "Carbon": "181d2b",
        "Vent": "070d19",
        "Bright": "ecfbff",
        "Edge": "8ca3bc",
        "R1": "ff264e",
        "R2": "ffa515",
        "R3": "fbf858",
        "R4": "17fc9a",
        "R5": "11cdff",
        "R6": "8345ff",
    }


cuts = [
    (4, "0846c7", "00b5ff", "92faff"),
    (5, "5322bc", "ac50ff", "ffcfff"),
    (5, "b64508", "ff9427", "ffff84"),
    (4, "9e0f43", "ff225f", "ffb288"),
    (5, "036758", "00e19b", "9affbb"),
    (6, "5233cc", "ff42bd", "64ffff"),
    (4, "330872", "9927fa", "ff79ff"),
    (6, "be5400", "ffad0a", "fffbb2"),
    (5, "142a9a", "157bff", "8bffff"),
    (6, "1954ad", "35cdff", "d9ffff"),
    (4, "4834c3", "10cdf6", "c2ffff"),
]


def jewels(i, j):
    n, dark, base, flare = cuts[i]
    if j > 0:
        n = 4 if j > 1 else 5
    if i == 5:
        dark, base, flare = [
            ("4136db", "27fada", "e1ffff"),
            ("ba145c", "ff5856", "fff374"),
            ("5516c9", "e416fe", "ffc0ed"),
        ][min(2, j)]
    if i == 8 and j == 1:
        dark, base, flare = "fd7725", "ffd46b", "fffbad"
    if i == 10 and j == 1:
        dark, base, flare = "4822ce", "b051ff", "eecfff"
    return n, dark, base, flare


def key(t, label):
    return (
        "Jet"
        + t
        + ("Spectrum" + "ABCDEF"[int(label[1]) - 1] if label.startswith("R") else label)
    )


def register(colors_map, metals, lights, glass):
    for i, t in enumerate(tiers):
        p = colors(t)
        for label, hue in p.items():
            name = key(t, label)
            colors_map[name] = hue
            if label in ("Lit", "Heart", "Power", "Hot", "Deep"):
                lights.add(name)
            elif label in (
                "Metal",
                "Coat",
                "Chrome",
                "Satin",
                "Onyx",
                "Edge",
                "Alloy",
                "Stripe",
            ):
                metals.add(name)
        for j, letter in enumerate("ABC"):
            _, _dark, base, flare = jewels(i, j)
            shell = key(t, "Glass" + letter)
            colors_map[shell] = base
            glass[shell] = 0.46
            core = key(t, "Core" + letter)
            colors_map[core] = flare
            lights.add(core)
        for suffix in ["Left", "Right"]:
            name = key(t, "Wrap" + suffix)
            colors_map[name] = p["Deep"]
            glass[name] = 0.67
    for label, value in {"Canopy": "091631", "Sky": "10547b", "Ice": "4bb3df"}.items():
        colors_map["Jet" + label] = value
