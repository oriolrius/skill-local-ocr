# LiteParse quick reference (lit 2.23.x)

## Commands

| Command | Use |
|---|---|
| `lit parse FILE` | Parse one file (PDF, DOCX, XLSX, PPTX, images ...) |
| `lit batch-parse IN_DIR OUT_DIR` | Parse a folder (`--recursive`, `--extension .pdf`) |
| `lit is-complex FILE` | JSON signals: does this file need OCR / advanced parsing? |
| `lit screenshot FILE` | Render pages to images |
| `lit models pull\|list\|rm ocria-nano` | Manage the optional OCR model |

## Useful `lit parse` flags

| Flag | Meaning |
|---|---|
| `--format text\|markdown\|json` | Output format (default `text`; layout-preserving text) |
| `-o FILE` | Write to a file instead of stdout |
| `--target-pages 1-3,7` | Only these pages |
| `--max-pages N` | Stop after N pages (default 1000) |
| `--num-workers N` | Parallel pages. 4 is the sweet spot (see benchmarks) |
| `--dpi N` | Render DPI for OCR (default 250 with OCRia-nano, else 150) |
| `--ocr-backend ocria-nano\|tesseract` | Choose the engine (default OCRia once pulled) |
| `--ocr-language eng\|spa\|cat ...` | Tesseract only; OCRia-nano detects the script itself |
| `--no-ocr` | Text layer only, never OCR |
| `--ocr-server-url URL` | Send OCR to a remote OCR server instead |
| `--password PW` | Encrypted PDFs |
| `--keep-headers-footers` | Keep running headers/footers (stripped by default in Markdown) |
| `--extract-blocks` | JSON: layout blocks (headings, paragraphs, tables with cell boxes) |
| `--extract-form-fields` | AcroForm fields and values |
| `--extract-images --image-output-dir DIR` | Save embedded images |
| `--image-mode off\|placeholder\|embed` | Images in Markdown |
| `--continue-on-page-error` | Do not stop on a bad page |
| `-q` | Quiet |

## Python API (`uv add liteparse`)

```python
from liteparse import LiteParse

parser = LiteParse(output_format="markdown", num_workers=4, quiet=True)
result = parser.parse("scan.pdf")          # path, Path or bytes; also: aparse() async
for n in range(1, result.num_pages + 1):   # pages are 1-based
    page = result.get_page(n)
    print(page.markdown)                   # also: page.text, page.blocks, page.text_items
parser.close()
```

Constructor options mirror the CLI flags (`ocr_backend`, `dpi`, `target_pages`,
`extract_blocks`, `password`, `parse_timeout`, ...). Node and WASM packages also exist
(`node-v*`, `wasm-v*` releases); the WASM build runs in a browser.

Docs: https://developers.llamaindex.ai/liteparse/guides/ocria-nano/
