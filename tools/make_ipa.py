"""Дополняет data/ipa.txt транскрипциями из CMU Pronouncing Dictionary.

    curl -LO https://raw.githubusercontent.com/cmusphinx/cmudict/master/cmudict.dict
    python3 tools/make_ipa.py cmudict.dict

Уже записанные в data/ipa.txt слова не трогает, так что ручные правки сохраняются.
Слова, которых нет в словаре, и слова с несколькими вариантами ударения печатает
в конце: их стоит проверить глазами.
"""
import os, re, sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from ipa_text import entry_words, load_rows

VOWELS = {
    "AA": "ɑː", "AE": "æ", "AO": "ɔː", "AW": "aʊ", "AY": "aɪ", "EH": "e", "EY": "eɪ",
    "IH": "ɪ", "IY": "iː", "OW": "oʊ", "OY": "ɔɪ", "UH": "ʊ", "UW": "uː",
}
CONSONANTS = {
    "B": "b", "CH": "tʃ", "D": "d", "DH": "ð", "F": "f", "G": "g", "HH": "h", "JH": "dʒ",
    "K": "k", "L": "l", "M": "m", "N": "n", "NG": "ŋ", "P": "p", "R": "r", "S": "s",
    "SH": "ʃ", "T": "t", "TH": "θ", "V": "v", "W": "w", "Y": "j", "Z": "z", "ZH": "ʒ",
}
ONSETS = {tuple(o.split()) for o in """
P R|P L|B R|B L|T R|D R|K R|K L|G R|G L|F R|F L|TH R|SH R|T W|D W|K W|G W|TH W|S W
S P|S T|S K|S M|S N|S L|S F|P Y|B Y|K Y|F Y|M Y|V Y|HH Y|G Y
S P R|S P L|S T R|S K R|S K W|S P Y|S K Y""".strip().replace("\n", "|").split("|")}
ONSETS |= {(c,) for c in CONSONANTS if c != "NG"}


def vowel(ph):
    base, stress = ph[:-1], ph[-1]
    if base == "AH":
        return "ə" if stress == "0" else "ʌ"
    if base == "ER":
        return "ɚ" if stress == "0" else "ɝː"
    if base == "IY" and stress == "0":
        return "i"
    return VOWELS[base]


def to_ipa(phones):
    nuclei = [i for i, p in enumerate(phones) if p[-1].isdigit()]
    marks = {}
    if len(nuclei) > 1:
        prev = -1
        for i in nuclei:
            stress = phones[i][-1]
            if stress in "12":
                cluster = phones[prev + 1:i]
                k = len(cluster)
                if prev >= 0:
                    while k and tuple(cluster[len(cluster) - k:]) not in ONSETS:
                        k -= 1
                marks[i - k] = "ˈ" if stress == "1" else "ˌ"
            prev = i
    out = []
    for i, p in enumerate(phones):
        out.append(marks.get(i, ""))
        out.append(vowel(p) if p[-1].isdigit() else CONSONANTS[p])
    return "".join(out)


def stress_shape(ipa):
    return re.sub(r"[əɪiʌeæɑɔuʊɝɚː]", "", ipa)


def main():
    root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    cmu = {}
    for line in open(sys.argv[1], encoding="utf-8"):
        line = line.split("#")[0].split()
        if not line:
            continue
        word = re.sub(r"\(\d+\)$", "", line[0])
        cmu.setdefault(word, []).append(line[1:])

    path = os.path.join(root, "data", "ipa.txt")
    known = {}
    if os.path.exists(path):
        for line in open(path, encoding="utf-8"):
            if "|" in line:
                w, t = line.rstrip("\n").split("|", 1)
                known[w] = t

    usage, missing, ambiguous = {}, [], []
    for row in load_rows(root):
        for w in entry_words(row):
            usage.setdefault(w, row[2])

    for w, example in sorted(usage.items()):
        if w in known:
            continue
        variants = cmu.get(w) or cmu.get(w.replace("-", ""))
        if variants:
            ipas = [to_ipa(v) for v in variants]
            known[w] = ipas[0]
            if len({stress_shape(x) for x in ipas}) > 1:
                ambiguous.append(f"{w}: {' | '.join(dict.fromkeys(ipas))}   ← {example}")
        elif "-" in w and all(p in cmu for p in w.split("-")):
            known[w] = "-".join(to_ipa(cmu[p][0]) for p in w.split("-"))
        else:
            missing.append(f"{w}   ← {example}")

    with open(path, "w", encoding="utf-8") as f:
        for w in sorted(known):
            f.write(f"{w}|{known[w]}\n")
    print("words", len(known))
    for line in ambiguous:
        print("CHECK", line)
    for line in missing:
        print("MISSING", line)


if __name__ == "__main__":
    main()
