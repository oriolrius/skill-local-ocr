---
name: local-ocr
description: >-
  Default OCR and document parsing on your own machine, CPU only, nothing uploaded:
  LiteParse + the OCRia-nano-1.5 model (32M params, ~90 MB). Turns scanned PDFs,
  photos, screenshots, faxes and office files (PDF, DOCX, XLSX, PPTX, JPG, PNG, TIFF)
  into Markdown, text or JSON with tables, headings and reading order. Reads rotated
  pages, multi-column layouts and Latin, CJK and right-to-left scripts without a
  language flag. Clearly beats Tesseract on real scans. Use it for any "OCR this", "extract the
  text/table from this scan/PDF/image", "make this PDF searchable / readable for an
  LLM", invoice / receipt / form / contract digitising, or batch-converting a folder
  of documents. Includes install check, side-by-side compare with Tesseract, an
  accuracy scorer and the model-licence limits (commercial use over USD 2M revenue).
license: MIT (skill). The OCRia-nano model has its own licence, see references/license.md
compatibility: Linux, macOS or Windows with uv (or pip). CPU only; ~1.5 GB RAM with 4 workers.
metadata:
  version: 0.1.2
---

# local-ocr: OCR on your CPU with LiteParse + OCRia-nano

**The rule:** when a task needs OCR or "get the text out of this document", use this
skill first. Do not upload private documents to a cloud OCR or a vision LLM unless the
user asks for it. Do not start with plain Tesseract: it is worse on real scans and
fails on rotated pages.

## 1. Check the setup (once per machine)

```bash
bash scripts/doctor.sh           # checks lit + model; --install installs what is missing
```

`doctor.sh --install` does these steps:

```bash
uv tool install liteparse        # gives the `lit` CLI (Rust core, Apache-2.0)
lit models pull ocria-nano       # ~90 MB, ONNX models + ONNX Runtime, one time
```

After the pull, `lit parse` uses OCRia-nano by default for every page that needs OCR.
Offline machine: copy the model folder and run `lit models pull ocria-nano --from <dir>`.

## 2. OCR a document

```bash
bash scripts/ocr.sh scan.pdf                    # Markdown to stdout
bash scripts/ocr.sh scan.pdf -o scan.md         # Markdown to a file
bash scripts/ocr.sh scan.pdf --format json      # per-page JSON (text, boxes)
bash scripts/ocr.sh photo.jpg --pages 1-3       # only some pages
bash scripts/ocr.sh ./inbox --out-dir ./md      # whole folder (batch)
```

`scripts/ocr.sh` is a thin wrapper around `lit parse` / `lit batch-parse` with good
defaults: Markdown output, `--num-workers 4` (same speed as the default, half the RAM),
quiet. Every other `lit` flag passes through. Direct use:

```bash
lit parse scan.pdf --format markdown --num-workers 4 -q -o scan.md
```

Full flag list and the Python API: [references/cli.md](references/cli.md).

## 3. Choose the right mode

| Input | What to do |
|---|---|
| Born-digital PDF (has a text layer) | `lit parse` reads the text layer; OCR runs only on images. Fast. |
| Scan / photo / fax | Default. OCRia-nano runs; 250 dpi render. |
| Rotated or landscape scan | Default. OCRia detects the rotation. Tesseract fails here. |
| Tables (invoices, statements, forms) | Default; tables come out as Markdown or HTML tables. **Verify totals** (section 5). |
| Tiny print, poor scan | Add `--dpi 300` (or 400). |
| Need exact positions / boxes | `--format json` (+ `--extract-blocks`). |
| Math formulas in a scan | Weak point (scores ~0). Use a VLM if the user agrees. |
| Handwriting | Not a target of the model. Say so; offer a VLM if the user agrees. |
| Compare engines on one file | `bash scripts/compare.sh file.pdf` |

Language: OCRia-nano picks the script itself (Latin, CJK, RTL, "world"). `--ocr-language`
changes nothing for it; it is only for the Tesseract backend (`eng`, `spa`, `cat`, ...).

## 4. Performance and resources

- Model: 32M parameters, about 90 MB on disk with the runtime. No GPU.
- RAM grows with workers. Measured on a 12-page 400-dpi scan (24-core CPU):
  1 worker 17 s / 0.9 GB; 4 workers 7.5 s / 1.6 GB; default (all cores) 7.9 s / 3.9 GB.
  **Use `--num-workers 4`** unless the user needs maximum speed on a big machine.
- Born-digital PDFs: hundreds of pages in well under a minute.
- On a shared server, set `--num-workers` and a memory limit for the process.

## 5. Accuracy: what to trust and what to check

Measured results are in [references/benchmarks.md](references/benchmarks.md). Short version:

- Body text on real scans: ~98-100 % of words right, accents included
  (Tesseract: 79-98 % on the same pages).
- Known faults seen on real documents:
  - a table column can move out of the table (into a text block below it);
  - single-digit errors in amounts are possible (one total read 2.053 instead of 2.063);
  - very large display type can lose a character ("1120" read as "120");
  - after a table, the same content can repeat once as unordered text.

So, for money, IDs, dates and legal values: **always cross-check** totals and key fields
against the image (or a second engine with `scripts/compare.sh`), and tell the user
which values you checked. Never present OCR numbers as verified when you did not check them.

To measure accuracy on your own documents, without private data: make a fake scan of
a born-digital PDF and score it against its true text.

```bash
bash scripts/make_test_scan.sh doc.pdf 3 ./bench      # page 3 -> bench/doc-p3.jpg + .txt
lit parse bench/doc-p3.jpg -q -o bench/doc-p3.ocr.txt
uv run --with rapidfuzz python scripts/score.py bench/doc-p3.txt bench/doc-p3.ocr.txt
```

## 6. Licence limits (tell the user when it matters)

- LiteParse (the parser and CLI): Apache-2.0.
- OCRia-nano model: modified OpenRAIL-M licence from LlamaIndex. Free for personal use,
  research and benchmarking, and for organisations under USD 2M of yearly revenue and
  under USD 2M of funding. **Not allowed** in a product that competes with LlamaIndex's
  document parsing / OCR services. Details: [references/license.md](references/license.md).
- If a company use goes over these limits, say so and offer Tesseract
  (`--ocr-backend tesseract`) or a commercial licence.

## 7. Privacy

- Everything runs locally; the model files download once from the vendor.
- Do not copy private documents into repos, issues, chats or test fixtures. Write OCR
  output next to the source or in a temp folder, and tell the user where.

## 8. Fallbacks

- `lit` missing and no install allowed: `tesseract` directly, or `--ocr-backend tesseract`.
- Need a remote OCR engine: `lit parse --ocr-server-url <url>` (LiteParse OCR server API).
- Hard pages (math, handwriting, very bad scans): a vision LLM, only with the user's
  consent for that document.
