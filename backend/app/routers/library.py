"""
library.py — Library Management Router

GET  /library           — List all indexed manuals
GET  /library/stats     — Aggregate stats (chunks, size, etc.)
DELETE /library/{id}    — Remove a manual and its index entries
"""

from __future__ import annotations

from fastapi import APIRouter, HTTPException

from app.models import DeleteResponse, LibraryStats, ManualMeta
from app.services import vectorstore
import os

router = APIRouter(prefix="/library", tags=["Library"])


@router.get("", response_model=list[ManualMeta])
def list_manuals():
    """Return all indexed manuals sorted by creation date (newest first)."""
    manuals = vectorstore.get_all_manuals()
    return sorted(manuals, key=lambda m: m.get("created_at", ""), reverse=True)


@router.get("/stats", response_model=LibraryStats)
def get_stats():
    """Return aggregate library statistics."""
    raw = vectorstore.get_stats()
    manuals = vectorstore.get_all_manuals()
    total_bytes = sum(m.get("size_bytes", 0) for m in manuals)
    return LibraryStats(
        total_manuals=raw["total_manuals"],
        total_chunks=raw["total_chunks"],
        total_size_bytes=total_bytes,
        vector_store_type=os.getenv("VECTOR_STORE", "faiss"),
    )


@router.delete("/{manual_id}", response_model=DeleteResponse)
def delete_manual(manual_id: str):
    """Remove a manual and all its indexed chunks."""
    meta = vectorstore.get_manual(manual_id)
    if not meta:
        raise HTTPException(status_code=404, detail="Manual not found.")

    removed = vectorstore.delete_manual(manual_id)

    # Also remove the PDF file from disk
    from pathlib import Path
    import os
    upload_dir = Path(os.getenv("UPLOAD_DIR", "./data/uploads"))
    pdf_file = upload_dir / f"{manual_id}.pdf"
    pdf_file.unlink(missing_ok=True)

    return DeleteResponse(
        manual_id=manual_id,
        deleted=True,
        message=f"Removed '{meta['title']}' and {removed} index chunks.",
    )
