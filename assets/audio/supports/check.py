"""python3 -I check.py: every slice exists, is clean (no clipping, clicks or silence), loops join, and no two weapons of a kind sound alike."""
import sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).parent))
import synth as y
import numpy as np
bad, feats = [], {}
for id in y.S:
    for part in y.S[id]:
        x = y.slice_of(id, part)
        d = len(x) / y.SR
        if not np.isfinite(x).all() or np.abs(x).max() < 0.05: bad.append(f"{id} {part} silent")
        if np.abs(x).max() > 0.9: bad.append(f"{id} {part} clips")
        lim = {"Autocannon": 0.3, "Drone": 0.45, "PointDefense": 1.0}.get(id.split("_")[0], 2.2)
        if d > lim: bad.append(f"{id} {part} long {d:.2f}")
        if part == "Loop":
            step = np.abs(np.diff(x)); seam = abs(x[0] - x[-1])
            if seam > np.percentile(step, 99.9) * 1.5: bad.append(f"{id} loop seam {seam:.3f} vs {np.percentile(step, 99.9):.3f}")
        if part in ("Fire", "Loop"):
            z = x / np.abs(x).max()
            e = []
            for a in range(0, 24):
                f0 = 60 * 2 ** (a / 3)
                b = np.abs(y.flt(z, f0, f0 * 1.26, 1))
                q = len(b) // 8
                e += [np.log10(b[i * q : (i + 1) * q].mean() + 1e-3) for i in range(8)]
            feats[id] = np.array(e + [3 * np.log2(d)] * 8)
near = []
for a in feats:
    for b in feats:
        if a < b and a.split("_")[0] == b.split("_")[0]:
            near.append((float(np.sqrt(np.mean((feats[a] - feats[b]) ** 2))), a, b))
near.sort()
print(len(y.S), "weapons,", sum(len(v) for v in y.S.values()), "sounds; problems:", bad or "none")
print("closest pairs:", [(round(d, 2), a, b) for d, a, b in near[:5]], "median", round(near[len(near) // 2][0], 2))
