"""
extractor.py — PDF Text & OCR Extraction Service

Strategy (hardware-aware):
  1. Use PyMuPDF to extract the native text layer per page (fast, zero RAM spike).
  2. If a page has < MIN_TEXT_CHARS chars, fall back to EasyOCR (slow, CPU-only).
  3. Return a list of (page_number, raw_text) tuples for the chunker.
"""

from __future__ import annotations

import logging
from pathlib import Path
from typing import Optional

import fitz  # PyMuPDF

log = logging.getLogger(__name__)

# Pages with fewer than this many characters are treated as image-only
MIN_TEXT_CHARS = 50


def extract_text_from_pdf(pdf_path: Path) -> list[tuple[int, str]]:
    """
    Extract text from every page of a PDF.

    Returns:
        List of (1-indexed page number, extracted text) tuples.
        Pages that fail both methods are logged and skipped.
    """
    results: list[tuple[int, str]] = []
    doc = fitz.open(str(pdf_path))

    for page_num in range(len(doc)):
        page = doc[page_num]
        text = page.get_text("text").strip()

        if len(text) >= MIN_TEXT_CHARS:
            results.append((page_num + 1, text))
            log.debug("Page %d: text-layer OK (%d chars)", page_num + 1, len(text))
        else:
            log.info("Page %d: sparse text (%d chars), running OCR…", page_num + 1, len(text))
            ocr_text = _run_ocr_on_page(page)
            if ocr_text:
                results.append((page_num + 1, ocr_text))
            else:
                log.warning("Page %d: no extractable text — skipping.", page_num + 1)

    doc.close()
    return results


def _run_ocr_on_page(page: fitz.Page, dpi: int = 150) -> Optional[str]:
    """
    Render a PDF page to a PIL Image and run EasyOCR on it.
    DPI=150 is a deliberate trade-off: good enough for printed specs, fast on ARM.
    """
    try:
        import easyocr
        import numpy as np

        # Render page to RGB pixmap
        mat = fitz.Matrix(dpi / 72, dpi / 72)
        pix = page.get_pixmap(matrix=mat, colorspace=fitz.csRGB)
        img_array = np.frombuffer(pix.samples, dtype=np.uint8).reshape(
            pix.height, pix.width, 3
        )

        # EasyOCR — CPU only, English + Spanish (common for car manuals)
        reader = _get_ocr_reader()
        result = reader.readtext(img_array, detail=0, paragraph=True)
        return "\n".join(result).strip()

    except Exception as exc:
        log.error("OCR failed on page: %s", exc)
        return None


_ocr_reader_cache: Optional[object] = None


def _get_ocr_reader():
    """Singleton EasyOCR reader — loading takes ~5 s, cache it."""
    global _ocr_reader_cache
    if _ocr_reader_cache is None:
        import easyocr
        log.info("Loading EasyOCR model (first time — may take a moment)…")
        _ocr_reader_cache = easyocr.Reader(["en", "es"], gpu=False)
    return _ocr_reader_cache
