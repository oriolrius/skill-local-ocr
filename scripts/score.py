#!/usr/bin/env python3
"""Score OCR output against the true text.

    uv run --with rapidfuzz python scripts/score.py TRUTH.txt OCR1.md [OCR2.md ...]

Prints, per OCR file:
  word recall  = % of true words found (order-free, case-insensitive) - the best single number
  word prec.   = % of OCR words that are in the truth (extra words lower it; labels inside
                 figures count as "extra" because a text layer does not contain them)
  CER          = character error rate after whitespace normalisation; it is order-sensitive,
                 so different table / column reading orders raise it even when every word is right
"""

from __future__ import annotations

import collections
import re
import sys
from pathlib import Path

try:
    from rapidfuzz.distance import Levenshtein
except ImportError:  # pragma: no cover
    sys.exit("needs rapidfuzz: uv run --with rapidfuzz python scripts/score.py ...")


def words(text: str) -> collections.Counter[str]:
    return collections.Counter(re.findall(r"\w+", text.lower()))


def norm(text: str) -> str:
    text = re.sub(r"[#*|`>_-]{1,}", " ", text)  # drop Markdown markup
    return re.sub(r"\s+", " ", text).strip()


def main(argv: list[str]) -> int:
    if len(argv) < 2:
        print(__doc__)
        return 1
    truth = Path(argv[0]).read_text(encoding="utf-8", errors="replace")
    tw = words(truth)
    print(f"{'file':40} {'recall%':>8} {'prec%':>7} {'CER%':>6}")
    for path in argv[1:]:
        out = Path(path).read_text(encoding="utf-8", errors="replace")
        ow = words(out)
        hit = sum((tw & ow).values())
        recall = 100 * hit / max(1, sum(tw.values()))
        prec = 100 * hit / max(1, sum(ow.values()))
        cer = 100 * Levenshtein.normalized_distance(norm(truth), norm(out))
        print(f"{Path(path).name[:40]:40} {recall:8.1f} {prec:7.1f} {cer:6.1f}")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
