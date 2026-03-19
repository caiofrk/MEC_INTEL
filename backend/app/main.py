# ───── MEC_INTEL LITE API (Manual Crawler) ─────
# Zero-Resource, Zero-LLM, No Models required.
# Uses PyMuPDF for high-speed searching.

import os
import uuid
import shutil
import hashlib
from pathlib import Path
from typing import List, Optional
from datetime import datetime, timezone

from fastapi import FastAPI, File, UploadFile, HTTPException
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel

# Import the crawler logic (re-implemented here for a clean single-file API)
import fitz
import re

# ── Models ──────────────────────────────────────────────────────────────────

class ManualMeta(BaseModel):
    id: str
    filename: str
    title: str
    pages: int
    size_bytes: int
    status: str = "done"
    created_at: str

class SourceChunk(BaseModel):
    text: str
    manual_title: str
    page: int
    score: float = 1.0

class QueryResponse(BaseModel):
    question: str
    refined_question: str
    answer: str
    sources: List[SourceChunk]
    found_in_library: bool

# ── State ───────────────────────────────────────────────────────────────────

app = FastAPI(title="MEC_INTEL Lite")
app.add_middleware(CORSMiddleware, allow_origins=["*"], allow_methods=["*"], allow_headers=["*"])

DATA_DIR = Path("./data/uploads")
DATA_DIR.mkdir(parents=True, exist_ok=True)

# In-memory registry for this session (simulating persistence)
LIBRARY: List[ManualMeta] = []

# ── Endpoints ───────────────────────────────────────────────────────────────

@app.get("/health")
def health():
    return {"status": "ok", "mode": "lite-crawler", "manuals": len(LIBRARY)}

@app.post("/ingest/upload")
async def upload(file: UploadFile = File(...)):
    temp_path = DATA_DIR / f"_tmp_{uuid.uuid4().hex}.pdf"
    content = await file.read()
    temp_path.write_bytes(content)
    
    manual_id = hashlib.sha256(content).hexdigest()[:16]
    pdf_path = DATA_DIR / f"{manual_id}.pdf"
    shutil.move(str(temp_path), str(pdf_path))
    
    doc = fitz.open(str(pdf_path))
    meta = ManualMeta(
        id=manual_id,
        filename=file.filename,
        title=doc.metadata.get("title") or file.filename.replace(".pdf", ""),
        pages=len(doc),
        size_bytes=len(content),
        created_at=datetime.now(timezone.utc).isoformat()
    )
    doc.close()
    
    LIBRARY.append(meta)
    return {"manual_id": manual_id, "status": "done", "chunks_created": meta.pages}

@app.get("/library")
def list_library():
    return LIBRARY

@app.get("/library/stats")
def get_stats():
    total_bytes = sum(m.size_bytes for m in LIBRARY)
    return {
        "total_manuals": len(LIBRARY),
        "total_chunks": sum(m.pages for m in LIBRARY),
        "total_size_bytes": total_bytes,
        "vector_store_type": "lite-crawler"
    }

@app.post("/query")
def query_manual(req: dict):
    question = req.get("question", "").lower()
    manual_id = req.get("manual_id")
    
    # ── Heavyweight Search Logic Replacement (The Crawler) ─────────────────────
    sources = []
    found_any = False
    
    target_manuals = [m for m in LIBRARY if not manual_id or m.id == manual_id]
    
    # Keywords to search for in spec-crawl mode
    SPEC_KEYWORDS = [r"torque", r"n·m", r"ft-lb", r"clearance", r"gap", r"viscosity", r"capacity"]
    is_spec_search = any(kw in question for kw in ["torque", "gap", "clearance", "how much", "tight", "oil"])
    
    for meta in target_manuals:
        doc = fitz.open(str(DATA_DIR / f"{meta.id}.pdf"))
        for page_num in range(len(doc)):
            page = doc[page_num]
            text = page.get_text("text")
            
            # Simple keyword search
            if question in text.lower():
                # Extract surrounding lines
                lines = text.split("\n")
                match_indices = [i for i, line in enumerate(lines) if question in line.lower()]
                for idx in match_indices:
                    ctx = "\n".join(lines[max(0, idx-2):min(len(lines), idx+3)])
                    sources.append(SourceChunk(
                        text=ctx.strip(),
                        manual_title=meta.title,
                        page=page_num + 1
                    ))
                    found_any = True
                    if len(sources) >= 10: break
            if len(sources) >= 10: break
        doc.close()

    answer = "Crawled manual for keywords. See citations below." if found_any else "Spec not found in the current library."
    
    return QueryResponse(
        question=question,
        refined_question=question,
        answer=answer,
        sources=sources,
        found_in_library=found_any
    )

if __name__ == "__main__":
    import uvicorn
    uvicorn.run(app, host="0.0.0.0", port=8000)
