"""
chunker.py — Header-Aware Technical Manual Chunker

Design goals:
  - Split on semantic section headers (Engine, Brakes, Suspension, etc.)
  - Respect CHUNK_SIZE to keep embeddings dense and relevant
  - Preserve page references for citation in answers
  - Overlap consecutive chunks so specs near boundaries are never lost
"""

from __future__ import annotations

import re
import os
from dataclasses import dataclass

# ─── Patterns that signal a new technical section ─────────────────────────────
# These match ALL-CAPS or Title Case headers common in OEM service manuals.
HEADER_PATTERNS: list[re.Pattern] = [
    re.compile(r"^\s*(SECTION\s+\d+[\.\-]?\d*)", re.MULTILINE),
    re.compile(r"^\s*(\d+[\.\-]\d+[\.\-]?\d*\s+[A-Z][A-Z\s]{3,})", re.MULTILINE),
    re.compile(
        r"^\s*("
        r"ENGINE|MOTOR|TRANSMISSION|GEARBOX|CLUTCH|BRAKES?|BRAKE SYSTEM|"
        r"SUSPENSION|STEERING|ELECTRICAL|WIRING|FUEL SYSTEM|COOLING SYSTEM|"
        r"EXHAUST|INTAKE|LUBRICATION|OIL|TORQUE|SPECIFICATIONS?|SPEC|"
        r"FRONT AXLE|REAR AXLE|DIFFERENTIAL|DRIVE SHAFT|WHEEL|TIRE|"
        r"BODY|CHASSIS|FRAME|HVAC|AIR CONDITIONING|HYDRAULIC"
        r")\b",
        re.MULTILINE | re.IGNORECASE,
    ),
]


@dataclass
class TextChunk:
    text: str
    page: int
    chunk_index: int        # Global index within a manual
    section_header: str     # Nearest section header (for citation)


def chunk_pages(
    pages: list[tuple[int, str]],
    chunk_size: int = 800,
    overlap: int = 120,
) -> list[TextChunk]:
    """
    Convert a list of (page_num, text) tuples into overlapping TextChunks.

    Algorithm:
      1. Concatenate all pages into a stream, tracking page boundaries.
      2. Split on detected headers first; then hard-split oversized segments.
      3. Apply overlap by re-appending the tail of the previous chunk.
    """
    # Read env overrides (set in .env)
    chunk_size = int(os.getenv("CHUNK_SIZE", chunk_size))
    overlap = int(os.getenv("CHUNK_OVERLAP", overlap))

    # Flatten pages into a stream of (char_offset, page_num, text)
    full_text = ""
    page_map: list[tuple[int, int]] = []  # (start_char, page_num)
    for page_num, text in pages:
        page_map.append((len(full_text), page_num))
        full_text += text + "\n\n"

    # Identify all header split points
    split_points: list[int] = [0]
    for pattern in HEADER_PATTERNS:
        for m in pattern.finditer(full_text):
            split_points.append(m.start())
    split_points = sorted(set(split_points))
    split_points.append(len(full_text))

    # Build raw segments from split points
    raw_segments: list[tuple[int, str]] = []  # (start_char, text)
    for i in range(len(split_points) - 1):
        seg_text = full_text[split_points[i] : split_points[i + 1]].strip()
        if seg_text:
            raw_segments.append((split_points[i], seg_text))

    # Hard-split oversized segments and apply overlap
    chunks: list[TextChunk] = []
    idx = 0
    prev_tail = ""

    for start_char, seg_text in raw_segments:
        page_num = _char_to_page(start_char, page_map)
        header = _detect_section_header(seg_text)

        # Prepend overlap from previous chunk
        working_text = (prev_tail + " " + seg_text).strip() if prev_tail else seg_text

        # Split into fixed-size sub-chunks if segment is too large
        pos = 0
        while pos < len(working_text):
            sub = working_text[pos : pos + chunk_size]
            sub = sub.strip()
            if sub:
                chunks.append(
                    TextChunk(
                        text=sub,
                        page=page_num,
                        chunk_index=idx,
                        section_header=header,
                    )
                )
                idx += 1
            pos += chunk_size

        # Save overlap tail
        prev_tail = working_text[-overlap:] if len(working_text) > overlap else working_text

    return chunks


# ─── Helpers ──────────────────────────────────────────────────────────────────

def _char_to_page(char_offset: int, page_map: list[tuple[int, int]]) -> int:
    """Return the page number for a given character offset."""
    page_num = 1
    for start, num in page_map:
        if start <= char_offset:
            page_num = num
        else:
            break
    return page_num


def _detect_section_header(text: str) -> str:
    """Return the first line if it looks like a section header, else empty string."""
    first_line = text.split("\n")[0].strip()
    if len(first_line) < 80 and first_line.upper() == first_line:
        return first_line
    return ""
