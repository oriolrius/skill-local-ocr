#!/usr/bin/env bash
# OCR / parse a file or a folder with LiteParse + OCRia-nano, with sane defaults.
#
#   bash scripts/ocr.sh FILE [-o OUT] [--format markdown|text|json] [--pages 1-3] [lit flags...]
#   bash scripts/ocr.sh DIR --out-dir OUTDIR [--format ...] [lit batch-parse flags...]
#
# Defaults: --format markdown, --num-workers 4 (same speed as all cores, about half the RAM), -q.
# Env: LOCAL_OCR_WORKERS overrides the worker count.
set -euo pipefail

usage() { sed -n '2,8p' "$0" | sed 's/^# \{0,1\}//'; exit "${1:-0}"; }
[ $# -ge 1 ] || usage 1
case "$1" in -h|--help) usage 0 ;; esac

if ! command -v lit >/dev/null 2>&1; then
  echo "lit not found. Run: bash $(dirname "$0")/doctor.sh --install" >&2
  exit 1
fi
if ! lit models list 2>/dev/null | grep -q '^ocria-nano@'; then
  echo "warning: ocria-nano model not pulled; lit uses Tesseract. Run: lit models pull ocria-nano" >&2
fi

src=$1; shift
format=markdown out="" outdir="" pages="" workers="${LOCAL_OCR_WORKERS:-4}"
extra=()
while [ $# -gt 0 ]; do
  case "$1" in
    -o|--output) out=$2; shift 2 ;;
    --out-dir) outdir=$2; shift 2 ;;
    --format) format=$2; shift 2 ;;
    --pages) pages=$2; shift 2 ;;
    --num-workers) workers=$2; shift 2 ;;
    *) extra+=("$1"); shift ;;
  esac
done

if [ -d "$src" ]; then
  [ -n "$outdir" ] || { echo "a folder needs --out-dir OUTDIR" >&2; exit 1; }
  mkdir -p "$outdir"
  exec lit batch-parse "$src" "$outdir" --format "$format" -q "${extra[@]}"
fi

[ -f "$src" ] || { echo "no such file: $src" >&2; exit 1; }
args=(parse "$src" --format "$format" --num-workers "$workers" -q)
[ -n "$pages" ] && args+=(--target-pages "$pages")
[ -n "$out" ] && args+=(-o "$out")
exec lit "${args[@]}" "${extra[@]}"
