#!/usr/bin/env bash
# Check (and optionally install) LiteParse + the OCRia-nano model.
#   bash scripts/doctor.sh            report only, exit 1 if something is missing
#   bash scripts/doctor.sh --install  install what is missing (uv tool + model pull)
set -euo pipefail

install=0
[ "${1:-}" = "--install" ] && install=1
ok() { printf '  \033[32mok\033[0m   %s\n' "$1"; }
bad() { printf '  \033[31mmiss\033[0m %s\n' "$1"; }
missing=0

echo "local-ocr doctor"

if command -v lit >/dev/null 2>&1; then
  ok "lit $(lit --version | awk '{print $2}') ($(command -v lit))"
else
  bad "lit (LiteParse CLI) not found"
  if [ $install = 1 ]; then
    if command -v uv >/dev/null 2>&1; then
      uv tool install liteparse
    else
      echo "  uv not found: install uv (https://docs.astral.sh/uv/) or run: pip install -U liteparse" >&2
      exit 1
    fi
    ok "lit $(lit --version | awk '{print $2}') installed"
  else
    missing=1
  fi
fi

if command -v lit >/dev/null 2>&1; then
  models=$(lit models list 2>/dev/null || true)
  if grep -q '^ocria-nano@' <<<"$models"; then
    ok "model $(grep '^ocria-nano@' <<<"$models" | awk '{print $1, $2, $3}')"
  else
    bad "model ocria-nano not pulled (lit would fall back to Tesseract)"
    if [ $install = 1 ]; then
      lit models pull ocria-nano
      ok "model ocria-nano pulled"
    else
      missing=1
    fi
  fi
fi

if command -v tesseract >/dev/null 2>&1; then
  ok "tesseract $(tesseract --version 2>&1 | head -1 | awk '{print $2}') (optional, for compare.sh)"
else
  printf '  --   tesseract not installed (optional, only for compare.sh)\n'
fi

if [ $missing = 1 ]; then
  echo "Run: bash scripts/doctor.sh --install"
  exit 1
fi
echo "Ready: lit parse <file> uses OCRia-nano."
