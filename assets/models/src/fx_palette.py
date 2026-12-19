"""Color keys shared by the kit exporters and the aircraft palette writer."""

ACCENTS = {
    "Common": ("91bdde", "e5fdff"),
    "Uncommon": ("40d450", "cbff54"),
    "Rare": ("2260ff", "20ecff"),
    "Epic": ("7f22e5", "f284ff"),
    "Legendary": ("ff620d", "ffda37"),
    "Mythic": ("ee0a4b", "ff6db0"),
    "Exotic": ("09ca82", "fa328b"),
    "Chromatic": ("045bfd", "ff245d"),
    "DarkMatter": ("5806be", "d163ff"),
    "Godly": ("ff9a06", "fff69c"),
    "Astral": ("2441f2", "52edff"),
    "Ethereal": ("33cfff", "bbffff"),
    "Infinite": ("0960ff", "fcffff"),
}
LIGHTS = {
    prefix + t: pair[i]
    for t, pair in ACCENTS.items()
    for i, prefix in enumerate(("Flux", "Spark"))
}
GLASS = {"Veil" + t: pair[0] for t, pair in ACCENTS.items()}
