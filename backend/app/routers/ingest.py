"""
ingest.py — PDF Upload & Indexing Router

POST /ingest/upload
  - Accepts a single PDF file via multipart/form-data
  - Runs extraction → chunking → embedding → vector store add
  - Returns IngestResponse with chunk count and status

GET /ingest/status/{manual_id}
  - Returns current indexing status
"""

from __future__ import annotations

import hashlib
import logging
import os
import shutil
import uuid
from datetime import datetime, timezone
from pathlib import Path

import fitz
from fastapi import APIRouter, File, HTTPException, UploadFile

from app.models import IngestResponse, IngestStatus, ManualMeta
from app.services import chunker, embedder, extractor, vectorstore

log = logging.getLogger(__name__)

router = APIRouter(prefix="/ingest", tags=["Ingestion"])

UPLOAD_DIR = Path(os.getenv("UPLOAD_DIR", "./data/uploads"))


@router.post("/upload", response_model=IngestResponse)
async def upload_manual(file: UploadFile = File(...)):
    """
    Upload and index a service manual PDF.
    Text-layer extraction is attempted first; OCR fires only on image pages.
    """
    if not file.filename.lower().endswith(".pdf"):
        raise HTTPException(status_code=400, detail="Only PDF files are accepted.")

    UPLOAD_DIR.mkdir(parents=True, exist_ok=True)

    # Save uploaded file
    temp_path = UPLOAD_DIR / f"_tmp_{uuid.uuid4().hex}.pdf"
    try:
        content = await file.read()
        temp_path.write_bytes(content)

        # Derive a stable ID from content hash
        file_hash = hashlib.sha256(content).hexdigest()[:16]
        manual_id = file_hash

        # Check for duplicate
        if vectorstore.get_manual(manual_id):
            temp_path.unlink(missing_ok=True)
            return IngestResponse(
                manual_id=manual_id,
                status=IngestStatus.DONE,
                message="Manual already indexed.",
                chunks_created=0,
            )

        # Move to permanent location
        pdf_path = UPLOAD_DIR / f"{manual_id}.pdf"
        shutil.move(str(temp_path), str(pdf_path))

        # ── Extract ──────────────────────────────────────────────────────────
        log.info("Extracting text from '%s'", file.filename)
        pages = extractor.extract_text_from_pdf(pdf_path)

        if not pages:
            raise HTTPException(
                status_code=422,
                detail="No extractable text found in this PDF. File may be corrupted.",
            )

        # ── Chunk ────────────────────────────────────────────────────────────
        chunks = chunker.chunk_pages(pages)
        log.info("Created %d chunks", len(chunks))

        # ── Embed ────────────────────────────────────────────────────────────
        texts = [c.text for c in chunks]
        embeddings = embedder.embed_texts(texts)

        # ── Store ────────────────────────────────────────────────────────────
        # Pull PDF title from metadata; fall back to filename
        doc = fitz.open(str(pdf_path))
        pdf_title = doc.metadata.get("title") or file.filename.replace(".pdf", "")
        total_pages = len(doc)
        doc.close()

        chunk_dicts = [
            {
                "text": c.text,
                "page": c.page,
                "chunk_index": c.chunk_index,
                "section_header": c.section_header,
            }
            for c in chunks
        ]

        vectorstore.add_chunks(
            manual_id=manual_id,
            manual_title=pdf_title,
            chunks=chunk_dicts,
            embeddings=embeddings,
        )

        meta = ManualMeta(
            id=manual_id,
            filename=file.filename,
            title=pdf_title,
            pages=total_pages,
            chunks=len(chunks),
            size_bytes=len(content),
            status=IngestStatus.DONE,
            created_at=datetime.now(timezone.utc).isoformat(),
        )
        vectorstore.register_manual(manual_id, meta.model_dump())

        return IngestResponse(
            manual_id=manual_id,
            status=IngestStatus.DONE,
            message=f"Indexed {len(chunks)} chunks from {total_pages} pages.",
            chunks_created=len(chunks),
        )

    except HTTPException:
        raise
    except Exception as exc:
        log.exception("Ingestion failed for '%s'", file.filename)
        temp_path.unlink(missing_ok=True)
        raise HTTPException(status_code=500, detail=f"Ingestion error: {exc}") from exc


@router.get("/status/{manual_id}", response_model=ManualMeta)
def get_status(manual_id: str):
    """Check the metadata and status of an indexed manual."""
    meta = vectorstore.get_manual(manual_id)
    if not meta:
        raise HTTPException(status_code=404, detail="Manual not found.")
    return meta
