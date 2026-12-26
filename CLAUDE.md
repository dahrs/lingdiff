# lingdiff

Compares languages linguistically. Three parts:

- `pipeline/`: offline Python pipeline that builds one profile per language (WALS, PHOIBLE, Glottolog,
  Wikidata and others).
- `docs/`: the static site, served by GitHub Pages. Plain HTML/CSS/JS with no build step. `docs/data/` is
  the pipeline's output and is committed.
- `api/`: separate read-only FastAPI service over `docs/data/`, with its own `pyproject.toml` and venv. It
  must not import `pipeline/`.

`README.md` and `api/README.md` hold the design decisions and known data problems. Read the relevant
section before changing how something works, and keep it current.

## Rules that are easy to break

- **The comparison logic exists three times**, with no automated check that the copies agree:
  `docs/compare.js`, `pipeline/scoring.py` (scores only) and `api/app/diff.py`. Change every copy that has
  the logic, then compare results on real pairs.
- **Missing data is not a difference.** A category missing on either side scores `null`, never "maximally
  distant".
- **Never cache a failed lookup as an empty result.** Reruns rely on the cache in `data/sources/raw/`.
- Don't start a full pipeline run without asking: it takes hours and puts load on Wikidata. Use or write a
  targeted `backfill_*.py` script when only some fields change.
- Don't edit `docs/data/` by hand. Change the pipeline or use a backfill script.

## Running

```bash
uv run python -m pipeline.run_pipeline                        # full build, resumable
cd api && uv run uvicorn app.main:app --reload --port 8010    # local API
```

The live API runs from this folder on port 8000 (`systemctl --user status lingdiff-api`), and contxt can
use it. Restart it after changing `api/` or `docs/data/`. Its public address comes from the separate
`lingdiff-api-tunnel` service and changes whenever that restarts, so leave the tunnel alone unless asked.

## Checks

There is no test suite. `ruff` and `mypy` are installed only in `api/`'s environment:

```bash
cd api && uv run ruff check . && uv run mypy app
```

## Code

- Type every signature; start modules with `from __future__ import annotations`. Line length 100.
- LLM calls go through `pipeline/claude_cli_client.py` and must be grounded in fetched sources, never in
  the model's memory.
