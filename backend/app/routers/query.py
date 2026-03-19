"""
query.py — RAG Query Router

POST /query
  - Refines the raw question
  - Embeds the refined query
  - Searches FAISS for top-k context chunks
  - Passes context + question to the LLM
  - Returns structured QueryResponse with sources + hallucination guard
"""

from __future__ import annotations

import logging

from fastapi import APIRouter, HTTPException

from app.models import QueryRequest, QueryResponse, SourceChunk
from app.services import embedder, llm, vectorstore

log = logging.getLogger(__name__)

router = APIRouter(prefix="/query", tags=["Query"])


@router.post("", response_model=QueryResponse)
def query_library(req: QueryRequest):
    """
    Ask a mechanical question against the user's local library.

    The pipeline:
      1. Rule-based query refinement (casual → technical)
      2. Embed the refined query (all-MiniLM-L6-v2)
      3. FAISS similarity search (scoped to manual if manual_id set)
      4. LLM answer generation with Fact-First contract
      5. Source citations included in response
    """
    # 1. Refine query
    refined = llm.refine_query(req.question)
    log.info("Query: '%s' → refined: '%s'", req.question, refined)

    # 2. Embed
    q_emb = embedder.embed_query(refined)

    # 3. Search
    raw_chunks = vectorstore.search(
        query_embedding=q_emb,
        top_k=req.top_k,
        manual_id=req.manual_id,
    )

    if not raw_chunks:
        return QueryResponse(
            question=req.question,
            refined_question=refined,
            answer="⚠️ Spec not found in the current library. Your library appears empty — please upload a service manual first.",
            sources=[],
            found_in_library=False,
        )

    # 4. Generate answer
    answer, found = llm.generate_answer(
        question=req.question,
        context_chunks=raw_chunks,
    )

    # 5. Build source list
    sources = [
        SourceChunk(
            text=c["text"][:300],   # Truncate for Flutter display
            manual_title=c["manual_title"],
            page=c["page"],
            chunk_index=c["chunk_index"],
            score=round(c["score"], 4),
        )
        for c in raw_chunks
    ]

    return QueryResponse(
        question=req.question,
        refined_question=refined,
        answer=answer,
        sources=sources,
        found_in_library=found,
    )
