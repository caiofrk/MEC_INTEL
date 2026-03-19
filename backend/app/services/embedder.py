"""
embedder.py — Sentence-Transformer Embedding Service

Uses: sentence-transformers/all-MiniLM-L6-v2
  - 384-dimensional vectors
  - ~80 MB on disk
  - ~22 ms per batch on Raspberry Pi 5 (CPU)
  - No GPU required
"""

from __future__ import annotations

import logging
import os
from typing import Optional

import numpy as np
from sentence_transformers import SentenceTransformer

log = logging.getLogger(__name__)

EMBED_MODEL_NAME = os.getenv("EMBED_MODEL", "sentence-transformers/all-MiniLM-L6-v2")

# ─── Singleton model loader ───────────────────────────────────────────────────
_model: Optional[SentenceTransformer] = None


def get_model() -> SentenceTransformer:
    """Load the embedding model once and reuse across requests."""
    global _model
    if _model is None:
        log.info("Loading embedding model: %s", EMBED_MODEL_NAME)
        _model = SentenceTransformer(EMBED_MODEL_NAME)
        log.info("Embedding model ready.")
    return _model


# ─── Public API ───────────────────────────────────────────────────────────────

def embed_texts(texts: list[str], batch_size: int = 32) -> np.ndarray:
    """
    Embed a list of strings.

    Args:
        texts:      List of text strings to embed.
        batch_size: Tune lower (8–16) if RAM is tight on ARM.

    Returns:
        float32 ndarray of shape (len(texts), 384)
    """
    model = get_model()
    embeddings = model.encode(
        texts,
        batch_size=batch_size,
        show_progress_bar=len(texts) > 50,
        normalize_embeddings=True,   # Normalize → dot product == cosine similarity
        convert_to_numpy=True,
    )
    return embeddings.astype(np.float32)


def embed_query(query: str) -> np.ndarray:
    """
    Embed a single query string.

    Returns:
        float32 ndarray of shape (1, 384)
    """
    return embed_texts([query])
