"""Find strings in a JSON content dump and print the patch path of each hit.

Usage:
    python3 find-in-json.py <dump.json> '<regex>' [max-chars]

Meant for mapping a Markup pin to a CMS field: dump the pages (for Sanity,
`sanity documents query '*[_type in ["page","settings"]]' > dump.json`), then
search for the pinned copy. Paths use `_key` selectors where array items have
one, so they paste straight into a Sanity `patch().set()`.
"""

import json
import re
import sys
from collections.abc import Iterator
from typing import Any


def walk(node: Any, path: str, pattern: re.Pattern[str]) -> Iterator[tuple[str, str]]:
    """Yield every string under `node` that matches, with its path.

    Args:
        node: Part of the parsed dump.
        path: The path to `node` so far.
        pattern: The compiled search.

    Yields:
        Pairs of path and matching string.
    """
    if isinstance(node, dict):
        for key, value in node.items():
            yield from walk(value, f"{path}.{key}" if path else key, pattern)
    elif isinstance(node, list):
        for index, value in enumerate(node):
            key = value.get("_key") if isinstance(value, dict) else None
            step = f'[_key=="{key}"]' if key else f"[{index}]"
            yield from walk(value, path + step, pattern)
    elif isinstance(node, str) and pattern.search(node):
        yield path, node


def main() -> None:
    """Print `document path => value` for each hit, skipping asset references.

    Raises:
        SystemExit: When the arguments are missing.
    """
    if len(sys.argv) < 3:
        raise SystemExit(__doc__)
    documents = json.load(open(sys.argv[1]))
    pattern = re.compile(sys.argv[2], re.IGNORECASE)
    width = int(sys.argv[3]) if len(sys.argv) > 3 else 200
    for document in documents if isinstance(documents, list) else [documents]:
        for path, value in walk(document, "", pattern):
            if path.endswith("._ref") or path.endswith("._key"):
                continue
            text = value.replace("\n", "\\n")[:width]
            print(f"{document.get('_id', '?')} {path} => {text}")


if __name__ == "__main__":
    main()
