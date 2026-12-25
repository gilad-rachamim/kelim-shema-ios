"""Builds Sources/texts.json from the Sefaria JSON files in tools/sefaria/. Run: python -I tools/build_texts.py

No liturgy is typed here: every word of the prayer comes from a source segment (picked by index).
The script only strips the source's HTML, moves its instructions into rubric blocks and groups the
segments into sections.
"""
import html, json, re
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent


def load(name):
    d = json.loads((ROOT / f"tools/sefaria/{name}.json").read_text(encoding="utf-8"))
    v = d["versions"][0]
    return v["text"], {"ref": d["ref"], "version": v["versionTitle"], "license": v["license"]}


def clean(s, reading_marks=False):
    s = re.sub(r"<[^>]+>", "", s)
    s = html.unescape(s)
    if reading_marks:  # Metsudah's own reading aids (masora circle, sheva-na mark), not part of the text
        s = s.replace("\u05af", "").replace("\u0592", "")
    s = s.replace("\u00a0", " ").replace("\u2009", " ")
    return re.sub(r"\s+", " ", s).strip()


def build(name, sections):
    src, info = load(name)
    marks = name != "edot"
    out = []
    for title, items in sections:
        blocks = []
        for it in items:
            kind, idx = it[0], it[1]
            opt = it[2] if len(it) > 2 else {}
            idx = idx if isinstance(idx, list) else [idx]
            raw = [src[i] for i in idx]
            b = {"k": kind, "src": idx[0]}
            if opt.get("night"):
                m = re.match(r"\s*<small>(ליל [^<]*)</small>(.*?)<small>\(([^<]*)\)</small>\s*$", raw[0])
                assert m, f"night line {idx[0]} changed in source"
                b["night"], b["letters"] = opt["night"], m.group(3)
                b["label"], raw = m.group(1), [m.group(2)]
            if opt.get("cut"):  # an inline instruction that the app shows as its own control
                assert opt["cut"] in raw[0], f"missing {opt['cut']} in segment {idx[0]}"
                raw = [raw[0].replace(opt["cut"], "")]
            if opt.get("label"):
                assert opt["label"] in clean(opt["cut"])
                b["label"] = opt["label"]
            b["t"] = "\n".join(clean(s, marks) for s in raw)
            assert b["t"], f"empty segment {name} {idx}"
            if opt.get("times"):
                b["times"] = opt["times"]
            blocks.append(b)
        out.append({"title": title, "blocks": blocks, **({"folded": True} if title == "וידוי" else {})})
    return {**info, "sections": out}


T3 = {"times": 3}
ash = [
    ("מחילה", [("t", 0)]),
    ("ברכת המפיל", [("t", 1)]),
    ("קריאת שמע", [("t", 2), ("t", 3), ("r", 4), ("w", 5), ("t", 6), ("t", 7), ("t", 8)]),
    ("שמירה בלילה", [("t", 9), ("t", 10), ("t", 11), ("t", 12), ("t", 13), ("t", 14), ("t", 15), ("t", 16), ("t", 17), ("t", 18)]),
    ("ברכה ושמירה", [("r", 19), ("t", 20, T3), ("t", 21, T3), ("t", 22, T3), ("t", 23, T3), ("t", 24), ("r", 25), ("t", 26, T3)]),
    ("אדון עולם", [("t", list(range(27, 37)))]),
]
sef = [
    ("מחילה", [("t", 0)]),
    ("ברכת המפיל", [("t", 1)]),
    ("קריאת שמע", [("r", 2), ("t", 3), ("t", 4), ("r", 5), ("w", 6), ("t", 7)]),
    ("שמירה בלילה", [("t", 8), ("t", 9), ("t", 10), ("t", 11), ("t", 12), ("t", 13), ("t", 14), ("t", 15), ("t", 16), ("t", 17)]),
    ("ברכה ושמירה", [("r", 18), ("t", 19, T3), ("t", 20, T3), ("t", 21, T3), ("t", 22, T3), ("t", 23), ("r", 24), ("t", 25, T3)]),
    ("אדון עולם", [("t", list(range(26, 36)))]),
]
edot = [
    ("לפני הקריאה", [("r", 1), ("t", 2), ("t", 4)]),
    ("ברכת המפיל", [("r", 5), ("t", 6)]),
    ("קריאת שמע", [("r", 7), ("t", 8), ("w", 9, {"cut": "<small>בלחש:</small>"}), ("t", 10), ("t", 11), ("t", 12), ("r", 13, {}), ]),
    ("שמירה בלילה", [("t", 14), ("t", 15, {"times": 3, "cut": "<small>ג' פעמים</small>"}), ("t", 16),
                      ("t", 17, {"cut": "<small>(תהילים צ״א)</small>"})]),
    ("וידוי", [("r", 18), ("t", 19)]),
    ("אנא בכח", [("r", 20)] + [("t", 21 + i, {"night": i + 1}) for i in range(7)] + [("w", 28, {"cut": "<small>בלחש:</small>"}), ("t", 29)]),
]
# segment 13 of Edot is an instruction followed by two words that are said: keep both in one block
edot[2][1][-1] = ("t", 13, {"cut": "<small>וחוזר ואומר</small>", "label": "וחוזר ואומר"})

data = {"ashkenaz": build("ashkenaz", ash), "sefard": build("sefard", sef), "edot": build("edot", edot)}
for n in ("ashkenaz", "sefard", "edot"):  # nothing from the source is dropped silently
    src, _ = load(n)
    used = set()
    for sec in {"ashkenaz": ash, "sefard": sef, "edot": edot}[n]:
        for it in sec[1]:
            used.update(it[1] if isinstance(it[1], list) else [it[1]])
    skipped = [i for i in range(len(src)) if i not in used]
    print(n, "skipped segments:", [(i, clean(src[i])[:30]) for i in skipped])
(ROOT / "Sources/texts.json").write_text(json.dumps(data, ensure_ascii=False, indent=1), encoding="utf-8", newline="\n")
for n, d in data.items():
    print(n, sum(len(s["blocks"]) for s in d["sections"]), "blocks")
