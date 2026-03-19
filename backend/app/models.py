"""
MEC_INTEL Backend — Pydantic Data Models
All schemas shared across routes and services.
"""

from __future__ import annotations

from enum import Enum
from typing import Optional
from pydantic import BaseModel, Field


# ─── Ingestion ────────────────────────────────────────────────────────────────

class IngestStatus(str, Enum):
    PENDING = "pending"
    PROCESSING = "processing"
    DONE = "done"
    ERROR = "error"


class ManualMeta(BaseModel):
    """Metadata stored per uploaded manual."""
    id: str                          # UUID derived from filename+hash
    filename: str
    title: str                       # Extracted from PDF metadata or filename
    pages: int
    chunks: int
    size_bytes: int
    status: IngestStatus
    created_at: str                  # ISO-8601 timestamp


class IngestResponse(BaseModel):
    manual_id: str
    status: IngestStatus
    message: str
    chunks_created: int = 0


# ─── Query ────────────────────────────────────────────────────────────────────

class QueryRequest(BaseModel):
    question: str = Field(..., min_length=3, max_length=512,
                          description="Raw mechanic question in natural language")
    manual_id: Optional[str] = Field(None,
                          description="Scope search to one manual; omit for whole library")
    top_k: int = Field(5, ge=1, le=20,
                       description="Number of context chunks to retrieve")


class SourceChunk(BaseModel):
    """A retrieved chunk used as LLM context."""
    text: str
    manual_title: str
    page: int
    chunk_index: int
    score: float                     # Cosine similarity (0–1)


class QueryResponse(BaseModel):
    question: str
    refined_question: str            # Post-preprocessing technical query
    answer: str
    sources: list[SourceChunk]
    found_in_library: bool           # False → triggers "Spec not found" guard


# ─── Library ──────────────────────────────────────────────────────────────────

class LibraryStats(BaseModel):
    total_manuals: int
    total_chunks: int
    total_size_bytes: int
    vector_store_type: str

class DeleteResponse(BaseModel):
    manual_id: str
    deleted: bool
    message: str
