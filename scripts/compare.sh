#!/usr/bin/env bash
# Run OCRia-nano and Tesseract on the same file and show time, RAM and output size.
#   bash scripts/compare.sh FILE [TESSERACT_LANG] [OUTDIR]
# TESSERACT_LANG: eng (default), spa, cat, deu, ... (OCRia-nano ignores it).
set -euo pipefail

f=${1:?usage: compare.sh FILE [TESSERACT_LANG] [OUTDIR]}
lang=${2:-eng}
outdir=${3:-$(mktemp -d)}
mkdir -p "$outdir"
base=$(basename "${f%.*}")
timer=()
[ -x /usr/bin/time ] && timer=(/usr/bin/time -f "%e s, %M KB max RSS")

printf '%-11s %s\n' backend "time / memory -> output"
for be in ocria-nano tesseract; do
  out="$outdir/$base.$be.md"
  stat=$({ "${timer[@]}" lit parse "$f" --format markdown --ocr-backend "$be" \
      --ocr-language "$lang" --num-workers 4 -q -o "$out"; } 2>&1 | tail -1)
  printf '%-11s %s -> %s (%s words)\n' "$be" "$stat" "$out" "$(wc -w <"$out")"
done
echo
echo "Diff the two files, or score them: uv run --with rapidfuzz python scripts/score.py TRUTH.txt OUT.md"
