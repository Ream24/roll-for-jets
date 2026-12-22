from designs import WEAPONS
import guns, rockets, beams, bursts, drones, wards  # each file adds its weapons
TIERS = "Wooden Common Uncommon Rare Epic Legendary Mythic Exotic Chromatic DarkMatter Godly Astral Ethereal Infinite".split()
KINDS = "Autocannon Missiles Laser Flak Drone PointDefense".split()
_order = sorted(WEAPONS, key=lambda i: (KINDS.index(i.split("_")[0]), TIERS.index(i.split("_")[1])))
_sorted = {i: WEAPONS[i] for i in _order}
WEAPONS.clear()
WEAPONS.update(_sorted)
