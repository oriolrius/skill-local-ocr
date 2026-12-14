# local-ocr

**Good OCR on your own computer. CPU only, no upload, ~90 MB of model.**

An [Agent Skill](https://agentskills.io) (Claude Code, Codex and other agents that read
`SKILL.md`) plus a few shell helpers. It makes your agent use
[LiteParse](https://github.com/run-llama/liteparse) with the
[OCRia-nano-1.5](https://huggingface.co/llamaindex/OCRia-nano) model whenever it has to
read a scan, a photo of a document, an invoice, a form or any PDF. The result is
clean Markdown with tables, headings and reading order.

![What runs on your machine](docs/pipeline.svg)

## Why

Most people ask "what is a good OCR?" and get two answers: Tesseract (free, local, weak
on real scans) or a cloud / GPU vision model (good, but your private documents leave your
machine, or you need a GPU). OCRia-nano-1.5 is a third answer: a 32M-parameter
pipeline that runs on any CPU and is close to the big models on text.

What I measured on my own documents (details in
[references/benchmarks.md](references/benchmarks.md)):

| | OCRia-nano-1.5 | Tesseract 4 |
|---|---|---|
| Words right on bad scans (Catalan + Spanish, 7 pages) | **97.9-100 %** | 79-97.8 % |
| Scanned page rotated 90° with a money table | table rebuilt, rows and amounts | noise only |
| 12-page 400-dpi scan, 4 workers | **7.5 s**, 1.6 GB RAM | 8.4 s, 0.6 GB RAM |
| Model size | ~90 MB with runtime | language packs |
| GPU | not needed | not needed |

It is not perfect. On real documents I saw a table column moved out of its table, one
digit wrong in a total, and a lost character in very large title type. The skill tells
the agent to **cross-check money, IDs and dates** and to say what it checked.

## Quick start (no agent)

```bash
uv tool install liteparse        # or: pip install -U liteparse
lit models pull ocria-nano       # one time, ~90 MB from Hugging Face
lit parse scan.pdf --format markdown --num-workers 4 -o scan.md
```

That is all. After the pull, `lit` uses OCRia-nano by default for any page that needs OCR.

## Install the skill

**Claude Code** (personal skill, all projects):

```bash
git clone https://github.com/oriolrius/skill-local-ocr ~/.claude/skills/local-ocr
bash ~/.claude/skills/local-ocr/scripts/doctor.sh --install
```

For one project only, clone into `<project>/.claude/skills/local-ocr` instead.

**Other agents** (Codex and other tools that support the Agent Skills format): clone the
repo into that tool's skills folder; the entry point is `SKILL.md`.

Then just ask: *"OCR this scan"*, *"get the table out of invoice.pdf"*, *"make the PDFs in
./inbox readable as Markdown"*. The agent finds the skill by its description.

## What is inside

| File | What it does |
|---|---|
| [`SKILL.md`](SKILL.md) | The instructions the agent reads: when to use it, which mode, what to verify, licence limits |
| [`scripts/doctor.sh`](scripts/doctor.sh) | Checks `lit` and the model; `--install` installs what is missing |
| [`scripts/ocr.sh`](scripts/ocr.sh) | `lit parse` / `lit batch-parse` with good defaults (Markdown, 4 workers) |
| [`scripts/compare.sh`](scripts/compare.sh) | OCRia-nano vs Tesseract on one file: time, RAM, output |
| [`scripts/make_test_scan.sh`](scripts/make_test_scan.sh) | Makes a realistic bad scan of a born-digital PDF page + its true text |
| [`scripts/score.py`](scripts/score.py) | Word recall / precision / CER of OCR output against the true text |
| [`references/cli.md`](references/cli.md) | `lit` flags and the Python API |
| [`references/benchmarks.md`](references/benchmarks.md) | All my measurements |
| [`references/license.md`](references/license.md) | What the model licence allows |

### Examples

```bash
bash scripts/ocr.sh scan.pdf -o scan.md                 # one file
bash scripts/ocr.sh scan.pdf --format json --pages 1-2  # JSON, two pages
bash scripts/ocr.sh ./inbox --out-dir ./md              # a whole folder
bash scripts/compare.sh scan.pdf spa                    # vs Tesseract (Spanish pack)

# Test accuracy on your kind of documents, without using private scans:
bash scripts/make_test_scan.sh report.pdf 3 ./bench
lit parse bench/report-p3.jpg -q -o bench/report-p3.ocr.txt
uv run --with rapidfuzz python scripts/score.py bench/report-p3.txt bench/report-p3.ocr.txt
```

## Good to know

- **Languages:** OCRia-nano picks the script (Latin, CJK, right-to-left, others) by
  itself. `--ocr-language` only matters for the Tesseract backend.
- **RAM:** the default worker count uses all cores and a lot of memory for no gain.
  `--num-workers 4` gave the same speed with less than half the RAM.
- **Weak spots:** math in scans, handwriting, very old scans. Use a vision model for
  those, if you accept sending the page out.
- **Offline machines:** `lit models pull ocria-nano --from <dir>` installs from a folder.

## Licences, read this part

- This skill: [MIT](LICENSE).
- LiteParse: Apache-2.0.
- **OCRia-nano model: a modified OpenRAIL-M licence by LlamaIndex.** Free for personal
  use and research, and for organisations under USD 2M revenue *and* under USD 2M
  funding. It may not be used inside a product that competes with LlamaIndex's
  parsing / OCR services. Summary and links: [references/license.md](references/license.md).
  The skill does not ship the model; you download it and accept its licence.

## Credits

- [LiteParse](https://github.com/run-llama/liteparse) and
  [OCRia-nano](https://huggingface.co/llamaindex/OCRia-nano) by
  [LlamaIndex](https://www.llamaindex.ai/blog/introducing-ocria-nano-1-5). All the hard
  work is theirs; this repo only packages a tested way to use them with agents.

## Author

Made by [Oriol Rius](https://oriolrius.cat). I write about tools like this on my blog,
[oriolrius.blog](https://oriolrius.blog). Professional site:
[oriolrius.me](https://oriolrius.me). This is a personal project with no commercial
interest: I use it every day and share it because people keep asking me for a good OCR.

Issues and pull requests are welcome.
