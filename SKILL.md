---
name: paper-workflow
description: "Academic paper workflow: Zotero citations + Overleaf (olcli) + GitHub sync. Citation-safe: never guess keys, always verify via Zotero API."
---

# Paper Workflow

End-to-end academic paper management: Zotero → BibTeX → LaTeX → Overleaf → GitHub.

## Activation

Use when the user mentions paper writing, citations, Overleaf, Zotero bibliography, or any `*.lobster` project.

## Core Principle: Citation Integrity

**NEVER guess citation keys.** Every `\cite{key}` must resolve to a real `.bib` entry sourced from Zotero.

Workflow:
1. Find paper → verify DOI/arXiv ID at source URL
2. Add to Zotero group via API (create group first if needed)
3. Export BibTeX from Zotero
4. Run `verify` to cross-check bib ↔ tex
5. Fix any undefined or uncited entries before push

## Setup (per project)

### 1. Create infrastructure

```
# Zotero group
curl -s -X POST "https://api.zotero.org/groups" \
  -H "Zotero-API-Key: $ZOTERO_API_KEY" \
  -H "Content-Type: application/json" \
  -d '{"name":"<project-name>","type":"Private"}'

# GitHub repo
gh repo create <your-org>/<project-name> --private

# Overleaf project (via browser automation)
# POST https://www.overleaf.com/project/new with csrf token
```

### 2. Init local workspace

```bash
# From paper-template.lobster
bash paper-template.lobster --init <project-name>
# Edit paper-config.sh with IDs from step 1
```

### 3. Record in TOOLS.md

Add project entry with: Zotero group ID, Overleaf project ID, GitHub URL, work dir.

## Citation Workflow

### Adding a reference

1. **Verify** the paper exists:
   - arXiv: `https://arxiv.org/abs/{ID}`
   - DOI: `https://doi.org/{DOI}`
   - Semantic Scholar: `https://api.semanticscholar.org/graph/v1/paper/{ID}`
2. **Add to Zotero group** via API:
   ```
   POST https://api.zotero.org/groups/{GROUP_ID}/items
   Header: Zotero-API-Key: {KEY}
   Body: [{ "itemType": "journalArticle", "title": "...", "creators": [...], ... }]
   ```
   - `itemType` must be `journalArticle` (NOT `article`)
   - `creators` needs both `firstName` and `lastName`
   - For conference papers: use `conferencePaper` with `proceedingsTitle`
3. **Export BibTeX** from Zotero:
   ```
   curl -H "Zotero-API-Key: {KEY}" \
     "https://api.zotero.org/groups/{GROUP_ID}/items?format=bibtex&limit=100" \
     > references.bib
   ```
4. **Verify** with lobster `verify` action

### Citation key format

`authorkeyword_year` (e.g., `maharana_locomo_2024`)

### Forbidden

- ❌ Guessing arXiv IDs from search snippets
- ❌ Adding `\cite{key}` without verifying key exists in `.bib`
- ❌ Copying citation text from web search as-is (may contain wrong IDs)
- ❌ Using `article` as Zotero itemType (must be `journalArticle`)

## Commands

### Compile (local)

```bash
cd {WORK_DIR}
tectonic main.tex       # English
tectonic main-ko.tex    # Korean (xeCJK + Apple SD Gothic Neo)
```

### Overleaf sync

```bash
olcli push . --project {OVERLEAF_ID}
olcli pull . --project {OVERLEAF_ID}
# olcli compile {project-name}
# ⚠️ olcli pdf / olcli output = 404 BUG (do not use)
```

### GitHub sync

```bash
cd {WORK_DIR}
git add -A && git commit -m "update" && git push
```

### Citation verify

```bash
bash {project}.lobster --action verify
```

Checks:
- Keys in `\cite{}` that don't exist in `.bib` → ❌ UNDEFINED
- Keys in `.bib` that are never cited → 📌 UNCITED

## Overleaf Encoding Safety

- All `.tex` and `.bib` files must be UTF-8
- Korean content: use `xeCJK` package with XeLaTeX compiler
- Push via `olcli push` (preserves encoding)
- **Never** manually edit files on Overleaf web UI and pull — encoding may break
- Verify after push: `olcli pull` and diff

## Zotero API Reference

| Endpoint | Method | Notes |
|----------|--------|-------|
| `/groups` | POST | Create group |
| `/groups/{id}/items` | GET | List items (`?format=bibtex` for BibTeX) |
| `/groups/{id}/items` | POST | Create items (array of 1-50) |
| `/groups/{id}/items/{key}` | DELETE | Needs `If-Unmodified-Since-Version` header |
| `/groups/{id}/items/top` | GET | Top-level items only |
| `/groups/{id}/collections` | GET/POST | Manage collections |

### API credentials

Stored in `paper-config.sh` per project. Global:
- User ID: set in `paper-config.sh` per project
- API keys are per-project (check `paper-config.sh`)

## Paper Loop (review cycle)

1. Spawn reviewer subagents (R1, R2, R3, Advisor)
2. Each reviews: methodology, experiments, readability, integration
3. Aggregate feedback → revise → verify citations → push

Track in `paper-config.sh`:
```
PAPER_LOOP_ROUND=1
PAPER_LOOP_STATUS="revision"
```

## Gotchas (Lessons Learned)

1. **TikZ `domain` conflict**: Never use `domain` as a style name
2. **xeCJK**: XeLaTeX only; tectonic supports it with system CJK fonts
3. **olcli pdf**: 404 bug — use `tectonic` for local PDF or Overleaf UI
4. **BibTeX key regex**: Keys can contain hyphens — use `[^,]+` not `\w+`
5. **Zotero itemType**: `article` → `journalArticle`; `conferencePaper` → `proceedingsTitle`
6. **Zotero creators**: Both `firstName` and `lastName` required
7. **macOS grep**: No `-P` flag — use `sed`/`awk` for regex extraction
8. **Overleaf project creation**: Use browser `evaluate_script` with csrf token
9. **olcli path**: `~/.npm-global/bin/olcli`

## Project Checklist

New project setup:
- [ ] Zotero group created + API key
- [ ] GitHub repo created
- [ ] Overleaf project created
- [ ] Local work dir initialized
- [ ] `paper-config.sh` filled out
- [ ] Project lobster copied from template
- [ ] TOOLS.md updated
- [ ] First `verify` passes (empty bib = no errors)
