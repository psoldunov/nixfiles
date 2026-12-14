"""Summarise a saved Markup thread dump and mark each pin on its screenshot.

Usage:
    python3 summarize.py <threads.json> <out-dir>

`threads.json` is what `browser_evaluate` saved from `window.__markupThreads`
(it may be JSON-encoded twice; both forms load). Writes `summary.txt`,
`shots/<N>.png` (the reviewer's screenshot), `shots/a<N>.png` (with a red ring
on the pin) and `grid-<N>.png` contact sheets of four. Drawing needs
ImageMagick's `magick` on PATH; without it the summary and raw shots are still
written.
"""

import json
import shutil
import subprocess
import sys
import urllib.request
from pathlib import Path
from urllib.parse import urlparse

GRID_SIZE = 4
"""Screenshots per contact sheet: a 2x2 grid stays legible when downscaled."""

USER_AGENT = "Mozilla/5.0"
"""media.markup.io answers 403 to Python's default user agent."""


def load_threads(path: Path) -> list[dict]:
    """Load the thread dump, unwrapping a second JSON encoding if present.

    Args:
        path: The saved dump.

    Returns:
        The threads sorted by number.
    """
    data = json.loads(path.read_text())
    if isinstance(data, str):
        data = json.loads(data)
    if isinstance(data, dict):
        data = data.get("data", data).get("threads", data)
    return sorted(data, key=lambda t: t["number"])


def message_links(message: dict) -> list[str]:
    """Collect the link targets a message's rich text carries.

    Args:
        message: One entry of a thread's `messages`.

    Returns:
        The full URLs, which the plain `message` text may show truncated.
    """
    ops = (message.get("messageJson") or {}).get("ops") or []
    return [
        op["attributes"]["link"]
        for op in ops
        if isinstance(op, dict) and (op.get("attributes") or {}).get("link")
    ]


def pin_position(thread: dict) -> tuple[int, int, int, int]:
    """Locate the pin in the thread's screenshot.

    Args:
        thread: One thread from the dump.

    Returns:
        The pin's x and y in pixels, then the screenshot's width and height.
    """
    shot = thread.get("screenshot") or {}
    width = shot.get("width") or 1147
    height = shot.get("height") or 710
    return (
        round(thread["viewportXPercentage"] * width),
        round(thread["viewportYPercentage"] * height),
        width,
        height,
    )


def summary_lines(thread: dict) -> list[str]:
    """Describe one thread: where it is pinned and everything said in it.

    Args:
        thread: One thread from the dump.

    Returns:
        A header line, then one indented line per message.
    """
    x, y, _, _ = pin_position(thread)
    path = urlparse(thread["originalUrl"]).path
    element = (thread.get("elements") or [{}])[0].get("path", "")
    lines = [f"#{thread['number']} {path} pin=({x},{y}) el={element}"]
    for message in thread["messages"]:
        text = message["message"].strip().replace("\n", " / ")
        links = message_links(message)
        attachments = [a.get("url") for a in message.get("attachments") or []]
        extra = (f" LINKS={links}" if links else "") + (f" ATT={attachments}" if attachments else "")
        lines.append(f"   - {message['user']['name']}: {text}{extra}")
    return lines


def save_shot(thread: dict, shots: Path) -> Path | None:
    """Download the reviewer's screenshot for a thread.

    Args:
        thread: One thread from the dump.
        shots: Folder for the images.

    Returns:
        The saved file, or None when the thread has no screenshot or the
        download failed (the failure is printed to stderr).
    """
    url = (thread.get("screenshot") or {}).get("url")
    if not url:
        return None
    target = shots / f"{thread['number']}.png"
    if target.exists():
        return target
    request = urllib.request.Request(url, headers={"User-Agent": USER_AGENT})
    try:
        with urllib.request.urlopen(request, timeout=30) as response:
            target.write_bytes(response.read())
    except OSError as error:
        print(f"#{thread['number']}: screenshot download failed: {error}", file=sys.stderr)
        return None
    return target


def label_font() -> str | None:
    """Find a font file for the thread-number stamp.

    ImageMagick often has no default font configured and then draws text as
    nothing, so the stamp names a file that fontconfig resolves.

    Returns:
        A font path, or None when fontconfig is missing.
    """
    if not shutil.which("fc-match"):
        return None
    result = subprocess.run(
        ["fc-match", "-f", "%{file}", "sans"], capture_output=True, text=True, check=False
    )
    return result.stdout.strip() or None


def mark_pin(thread: dict, raw: Path, shots: Path, font: str | None) -> Path:
    """Draw a red ring and dot on the pin and stamp the thread number.

    Args:
        thread: One thread from the dump.
        raw: The downloaded screenshot.
        shots: Folder for the images.
        font: Font file for the number stamp; None skips the stamp.

    Returns:
        The annotated copy, `a<N>.png`.
    """
    x, y, _, _ = pin_position(thread)
    marked = shots / f"a{thread['number']}.png"
    stamp = (
        ["-font", font, "-gravity", "NorthWest", "-fill", "white", "-undercolor", "red",
         "-pointsize", "40", "-annotate", "+8+8", f" #{thread['number']} "]
        if font
        else []
    )
    subprocess.run(
        [
            "magick", str(raw),
            "-fill", "none", "-stroke", "red", "-strokewidth", "5",
            "-draw", f"circle {x},{y} {x + 22},{y}",
            "-fill", "red", "-stroke", "none",
            "-draw", f"circle {x},{y} {x + 6},{y}",
            *stamp,
            str(marked),
        ],
        check=True,
    )
    return marked


def write_grids(marked: list[tuple[int, Path]], out: Path) -> None:
    """Tile the annotated screenshots into labelled 2x2 contact sheets.

    Args:
        marked: Pairs of thread number and annotated image, in order.
        out: Folder for `grid-<first number>.png`.
    """
    for start in range(0, len(marked), GRID_SIZE):
        group = marked[start : start + GRID_SIZE]
        subprocess.run(
            ["magick", "montage", *[str(image) for _, image in group],
             "-tile", "2x2", "-geometry", "+4+4", str(out / f"grid-{group[0][0]}.png")],
            check=True,
        )


def main() -> None:
    """Write the summary, screenshots and grids for a saved dump.

    Raises:
        SystemExit: When the arguments are missing.
    """
    if len(sys.argv) != 3:
        raise SystemExit(__doc__)
    threads = load_threads(Path(sys.argv[1]))
    out = Path(sys.argv[2])
    shots = out / "shots"
    shots.mkdir(parents=True, exist_ok=True)
    (out / "summary.txt").write_text(
        "\n".join(line for t in threads for line in summary_lines(t)) + "\n"
    )
    can_draw = shutil.which("magick") is not None
    font = label_font() if can_draw else None
    marked = []
    for thread in threads:
        raw = save_shot(thread, shots)
        if raw and can_draw:
            marked.append((thread["number"], mark_pin(thread, raw, shots, font)))
    if marked:
        write_grids(marked, out)
    print(
        f"{len(threads)} threads -> {out / 'summary.txt'}; "
        f"{len(marked)} marked shots; grids={'yes' if marked else 'no (magick missing)'}"
    )


if __name__ == "__main__":
    main()
