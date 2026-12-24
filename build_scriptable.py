import glob, json, os, random, sys

root = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(root, "tools"))
from ipa_text import phrase_ipa


def load_map(name):
    path = os.path.join(root, "data", name)
    if not os.path.exists(path):
        return {}
    return dict(l.rstrip("\n").split("|", 1) for l in open(path, encoding="utf-8") if "|" in l)


ipa_words, ipa_phrases = load_map("ipa.txt"), load_map("ipa_phrases.txt")
rows, seen, bad, dups = [], set(), [], 0
for path in sorted(glob.glob(os.path.join(root, "data", "0*.txt"))):
    for n, line in enumerate(open(path, encoding="utf-8"), 1):
        line = line.rstrip("\n")
        if not line.strip():
            continue
        f = [x.strip() for x in line.split("|")]
        while len(f) < 6:
            f.append("")
        if len(f) != 6 or not f[2] or not f[3] or f[0] not in ("B1", "B2", "C1", "C2"):
            bad.append(f"{os.path.basename(path)}:{n}: {line}")
            continue
        key = f[2].lower().removeprefix("to ").strip()
        if key in seen:
            dups += 1
            continue
        seen.add(key)
        f.append(phrase_ipa(f, ipa_words, ipa_phrases))
        rows.append(f)

random.Random(42).shuffle(rows)

levels = {}
for r in rows:
    levels[r[0]] = levels.get(r[0], 0) + 1
print("total", len(rows), "dups dropped", dups, "levels", dict(sorted(levels.items())))
no_ex = sum(1 for r in rows if not r[4])
one_ex = sum(1 for r in rows if r[4] and not r[5])
print("no examples", no_ex, "one example", one_ex)
no_ipa = [r[2] for r in rows if r[1] != "s" and not r[6]]
print("with ipa", sum(1 for r in rows if r[6]), "words without ipa", len(no_ipa), no_ipa[:20])
for b in bad:
    print("BAD", b)

with open(os.path.join(root, "Shared", "phrases.txt"), "w", encoding="utf-8") as f:
    f.write("\n".join("|".join(r) for r in rows) + "\n")

template = open(os.path.join(root, "scriptable", "template.js"), encoding="utf-8").read()
out = template.replace("/*PHRASES*/[]", json.dumps(rows, ensure_ascii=False, separators=(",", ":")))
dst = sys.argv[1] if len(sys.argv) > 1 else os.path.join(root, "LockWords.js")
open(dst, "w", encoding="utf-8").write(out)
print("wrote", dst, os.path.getsize(dst), "bytes")
