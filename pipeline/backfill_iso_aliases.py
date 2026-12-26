"""Standalone backfill: writes docs/data/iso_aliases.json, the table the API uses to accept every
ISO 639 code (639-1, 639-2/B and /T, retired 639-3 codes, macrolanguages) and not just the
ISO 639-3 code each profile carries. See iso_language_codes.build_code_aliases.

Needs only SIL's three small code tables (downloaded into data/sources/raw/ if missing) and the
existing docs/data/index.json: no Wikidata, no profile rebuild. run_pipeline writes the same file
at the end of a full build. Run it again after any build or backfill that adds languages."""

from __future__ import annotations

import json
from pathlib import Path

from pipeline.fetch_vocabulary_sources import ISO_CODE_TABLES, fetch_all
from pipeline.iso_language_codes import write_code_aliases

_REPO_ROOT = Path(__file__).resolve().parent.parent
_RAW_DIR = _REPO_ROOT / "data" / "sources" / "raw"
_DATA_DIR = _REPO_ROOT / "docs" / "data"


def main() -> None:
    fetch_all(only=ISO_CODE_TABLES)
    out = write_code_aliases(_RAW_DIR, _DATA_DIR)
    result = json.loads(out.read_text())
    print(f"{len(result['aliases'])} aliases, {len(result['ambiguous'])} ambiguous -> {out}")


if __name__ == "__main__":
    main()
