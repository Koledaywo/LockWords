import glob, os, re

WEAK = {
    "a": "ə", "an": "ən", "the": "ðə", "to": "tə", "of": "əv", "and": "ənd", "for": "fər",
    "from": "frəm", "at": "ət", "as": "əz", "than": "ðən", "be": "bi",
}
IPA_VOWELS = "aeiouæɑɒɔəɛɪʊʌɜɝɚ"
WORD = re.compile(r"[^\W\d_][\w'\-]*")


def load_rows(root):
    rows = []
    for path in sorted(glob.glob(os.path.join(root, "data", "0*.txt"))):
        for line in open(path, encoding="utf-8"):
            if line.strip():
                rows.append([x.strip() for x in line.rstrip("\n").split("|")])
    return rows


def parts(en):
    """'nephew / niece' → [['nephew'], ['niece']]; без «≠ …», скобок и ведущего to."""
    en = en.split("≠")[0]
    en = re.sub(r"\([^)]*\)", "", en)
    out = []
    for part in re.split(r"/|\bvs\.?(?=\s)", en):
        words = WORD.findall(part.lower())
        if len(words) > 1 and words[0] == "to":
            words = words[1:]
        if words:
            out.append(words)
    return out


def entry_words(row):
    if len(row) < 3 or row[1] == "s":
        return []
    return [w for p in parts(row[2]) for w in p]


def phrase_ipa(row, words, overrides):
    if row[2] in overrides:
        return overrides[row[2]]
    if row[1] == "s":
        return ""
    chunks = []
    for p in parts(row[2]):
        out = []
        for i, w in enumerate(p):
            if len(p) > 1 and w in WEAK:
                t = WEAK[w]
                if w == "the" and i + 1 < len(p) and words.get(p[i + 1], "x").lstrip("ˈˌ")[:1] in IPA_VOWELS:
                    t = "ði"
            elif w in words:
                t = words[w]
            else:
                return ""
            out.append(t)
        chunks.append("/" + " ".join(out) + "/")
    return " · ".join(chunks)
