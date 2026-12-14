# Benchmarks (measured 2026-12-14)

Machine: x86-64, 24 cores, Linux (WSL2). LiteParse 2.23.4, OCRia-nano 1.5.0,
Tesseract 4.1.1 (with the right language pack for each page). No GPU.

Metric: **word recall** = share of the true words found in the OCR output (order-free,
case-insensitive). Character error rate is not shown: tables and columns read in a
different order inflate it even when every word is right.

## 1. Synthetic bad scans (true text known)

Born-digital pages rendered at 200 dpi, then degraded: grey, 0.8° skew, Gaussian noise,
blur, JPEG quality 45 (`scripts/make_test_scan.sh`). Truth = `pdftotext` of the page.

| Page | Language | OCRia-nano | Tesseract |
|---|---|---|---|
| Analytical report p2 | Catalan | **99.6 %** | 93.5 % |
| Analytical report p5 | Catalan | **99.1 %** | 85.0 % |
| Analytical report p9 | Catalan | **100 %** | 92.7 % |
| Car owner's manual p60 (figure labels) | Spanish | **100 %** | 79.0 % |
| Car owner's manual p88 | Spanish | **97.9 %** | 92.3 % |
| Car owner's manual p97 | Spanish | **98.7 %** | 97.8 % |
| Car owner's manual p120 | Spanish | **100 %** | 96.8 % |

Accents and Catalan characters (à, è, ç, l·l) were correct. OCRia's "extra" words were
real labels inside figures, which a PDF text layer does not hold.

## 2. Real scans (no true text; checked by eye against the image)

| Document | OCRia-nano | Tesseract |
|---|---|---|
| Vendor sample: scanned 1-page report with a 5-row table | perfect Markdown, table exact, 1.3 s | table broken, wrong reading order, "2.1" read as "21" |
| 12-page office scan, 400 dpi grey (cover letter + government tax form) | letter exact; form becomes an HTML table with correct field values; large title type lost a digit ("1120" → "120") | letter good with small noise; form text has errors ("retum", "Lielnonife") |
| 1-page medical bill, **page rotated 90°**, 9-row money table | rotation detected; table rebuilt with all rows and amounts; date/state columns moved below the table; one total off by one digit; the content repeated once as plain text | **total failure**: rotation not detected, output is noise |

## 3. Speed and memory

| Job | Time | Peak RAM |
|---|---|---|
| 1-page scan (image) | 1.3-2.6 s | 0.4-0.7 GB |
| 12-page 400-dpi scan, `--num-workers 1` | 16.9 s | 0.9 GB |
| same, `--num-workers 2` | 11.4 s | 1.2 GB |
| same, `--num-workers 4` | **7.5 s** | **1.6 GB** |
| same, `--num-workers 8` | 7.3 s | 2.8 GB |
| same, default workers (all cores) | 7.9 s | 3.9 GB |
| same, Tesseract backend | 8.4 s | 0.6 GB |
| 20-page synthetic scan PDF, default workers | 13.8 s (Tesseract 15.7 s) | 5.4 GB (Tesseract 0.8 GB) |
| 218-page born-digital manual (text layer + images) | 37.8 s | 9.5 GB |

Conclusion: `--num-workers 4` is the sweet spot. Default worker count costs RAM for no gain.

## 4. Vendor numbers (from the LlamaIndex announcement, 2026-12-10)

OCRia-nano-1.5 vs 1.0: +5 to 8 points on text (ParseBench-2, OmniParseBench), +6 on
ParseBench-2 tables, +6 on olmOCR-bench long_tiny_text. 32M parameters, 55 MB; 26 pages/s
on a 16-core container. Weak spots: `old_scans` (28.1) and `old_scans_math` (0.0).
GPU VLM parsers 18-31x larger still lead on tables and math.
