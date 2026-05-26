# paper-workflow

Academic paper workflow skill for OpenClaw: Zotero citations + Overleaf (olcli) + GitHub sync.

## Features

- 🔒 **Citation-safe**: Never guess keys — every `\cite{}` verified against Zotero-sourced BibTeX
- 📚 **Zotero integration**: Add papers via DOI/arXiv → auto-fetch metadata → export BibTeX
- 📝 **Overleaf sync**: Push/pull via `olcli`, encoding-safe for CJK content
- 🔍 **Citation verifier**: Cross-checks `.bib` ↔ `.tex` for undefined and uncited keys
- 🔄 **GitHub backup**: Local git + remote sync

## Installation

```bash
# Copy to your OpenClaw skills directory
cp -r paper-workflow ~/.agents/skills/
```

## Quick Start

### 1. Add a reference to Zotero

```bash
# By DOI
bash scripts/zotero-add.sh <group_id> <api_key> 10.1234/example.2024 references.bib

# By arXiv ID
bash scripts/zotero-add.sh <group_id> <api_key> 2401.12345 references.bib
```

### 2. Verify citations

```bash
bash scripts/verify-citations.sh /path/to/project references.bib main.tex
```

### 3. In OpenClaw agent

Read the skill's `SKILL.md` and follow the workflow for citation-safe paper writing.

## Architecture

```
paper-workflow/
├── SKILL.md              # Skill definition & workflow guide
├── scripts/
│   ├── zotero-add.sh     # DOI/arXiv → Zotero → BibTeX export
│   └── verify-citations.sh  # Cross-check .bib ↔ .tex
├── LICENSE
└── .gitignore
```

## Requirements

- `curl`, `python3` — for Zotero API and metadata parsing
- `olcli` — Overleaf CLI (`npm i -g olcli`)
- `tectonic` — Local LaTeX compilation (optional)
- `gh` — GitHub CLI (optional)
- Zotero account with API key

## Citation Safety Rules

1. **Never guess arXiv IDs** from search snippets
2. **Never add `\cite{key}`** without verifying the key exists in `.bib`
3. **Always use Zotero as source of truth** for bibliography
4. **Run `verify-citations.sh`** before every push to Overleaf/GitHub
5. **Zotero itemType**: use `journalArticle` (not `article`)

## License

MIT
