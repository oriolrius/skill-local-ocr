#!/usr/bin/env bash
# Turn one page of a born-digital PDF into a realistic bad scan + its true text,
# so you can measure OCR accuracy on your own kind of documents without private scans.
#   bash scripts/make_test_scan.sh DOC.pdf PAGE OUTDIR [DPI]
# Writes OUTDIR/<doc>-p<PAGE>.jpg (grey, 0.8 deg skew, noise, blur, JPEG q45)
# and OUTDIR/<doc>-p<PAGE>.txt (pdftotext ground truth).
# Needs poppler-utils (pdftoppm, pdftotext) and ImageMagick (convert or magick).
set -euo pipefail

pdf=${1:?usage: make_test_scan.sh DOC.pdf PAGE OUTDIR [DPI]}
page=${2:?page number}
outdir=${3:?output folder}
dpi=${4:-200}
im=$(command -v magick || command -v convert || true)
[ -n "$im" ] || { echo "ImageMagick not found" >&2; exit 1; }

mkdir -p "$outdir"
name="$(basename "${pdf%.*}" | tr -c 'A-Za-z0-9_.\n-' '_')-p$page"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

pdftoppm -f "$page" -l "$page" -r "$dpi" -png "$pdf" "$tmp/clean"
pdftotext -f "$page" -l "$page" -layout "$pdf" "$outdir/$name.txt"
"$im" "$tmp"/clean*.png -colorspace Gray -rotate 0.8 -attenuate 0.4 +noise Gaussian \
  -blur 0x0.6 -quality 45 "$outdir/$name.jpg"
echo "$outdir/$name.jpg  (truth: $outdir/$name.txt)"
