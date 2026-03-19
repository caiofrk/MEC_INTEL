"""
llm.py — Llama-CPP Inference Bridge

Model: Llama-3.2-3B-Instruct (Q4_K_M GGUF)
Runtime: llama-cpp-python (CPU, ARM-optimized)

RAM budget:
  - Q4_K_M 3B model ≈ 2.0 GB
  - Context window 2048 tokens ≈ +0.2 GB  
  - Safe total: ~2.4 GB → fits on RPi 5 (4GB) with room for OS + FAISS

Prompt design — Fact-First Response Contract:
  1. Specs (torque, clearance, fluid type) come FIRST
  2. Page / figure references come SECOND  
  3. If spec not in context → mandatory "Spec not found" guard clause
"""

from __future__ import annotations

import logging
import os
from typing import Optional

log = logging.getLogger(__name__)

MODEL_PATH = os.getenv("MODEL_PATH", "./models/llama-3.2-3b-instruct-q4_k_m.gguf")
CONTEXT_LENGTH = int(os.getenv("LLM_CONTEXT_LENGTH", 2048))
LLM_THREADS = int(os.getenv("LLM_THREADS", 4))

# ─── Singleton ────────────────────────────────────────────────────────────────
_llm = None


def get_llm():
    """Load the GGUF model once and cache it."""
    global _llm
    if _llm is None:
        import os
        if not os.path.exists(MODEL_PATH):
            raise FileNotFoundError(
                f"LLM model not found at '{MODEL_PATH}'. "
                "Download the GGUF file and set MODEL_PATH in your .env"
            )
        from llama_cpp import Llama
        log.info("Loading LLM: %s (context=%d, threads=%d)", MODEL_PATH, CONTEXT_LENGTH, LLM_THREADS)
        _llm = Llama(
            model_path=MODEL_PATH,
            n_ctx=CONTEXT_LENGTH,
            n_threads=LLM_THREADS,
            n_gpu_layers=0,          # CPU-only — never use GPU layers
            verbose=False,
        )
        log.info("LLM ready.")
    return _llm


# ─── Prompt Templates ─────────────────────────────────────────────────────────

SYSTEM_PROMPT = """You are the Mechanic's Librarian — a precise, fact-first assistant for automotive service manuals.

RULES:
1. Answer ONLY from the provided manual excerpts. Never use prior knowledge.
2. Format: State the spec value FIRST (e.g., "Torque: 85 N·m / 63 ft-lb"), then cite the source page.
3. If the requested specification is not clearly present in the excerpts, respond with:
   "⚠️ Spec not found in the current library. Check the manual index for [topic]."
4. Be concise. Mechanics read with dirty hands — every word counts.
5. Use standard units: N·m (primary), ft-lb (secondary). Bar / PSI for pressure.
"""

USER_TEMPLATE = """Manual Excerpts:
---
{context}
---

Mechanic's Question: {question}

Answer:"""


# ─── Public API ───────────────────────────────────────────────────────────────

def generate_answer(
    question: str,
    context_chunks: list[dict],
    max_tokens: int = 512,
) -> tuple[str, bool]:
    """
    Generate a grounded answer from the retrieved context chunks.

    Returns:
        (answer_text, found_in_library)
        found_in_library is False when the model signals "Spec not found".
    """
    if not context_chunks:
        return (
            "⚠️ Spec not found in the current library. No relevant sections were retrieved.",
            False,
        )

    context = _format_context(context_chunks)
    user_msg = USER_TEMPLATE.format(context=context, question=question)

    llm = get_llm()

    # Llama-3 chat format
    prompt = (
        "<|begin_of_text|>"
        "<|start_header_id|>system<|end_header_id|>\n"
        f"{SYSTEM_PROMPT}<|eot_id|>"
        "<|start_header_id|>user<|end_header_id|>\n"
        f"{user_msg}<|eot_id|>"
        "<|start_header_id|>assistant<|end_header_id|>\n"
    )

    output = llm(
        prompt,
        max_tokens=max_tokens,
        temperature=0.1,        # Near-zero temp for factual reproducibility
        top_p=0.9,
        stop=["<|eot_id|>", "<|end_of_text|>"],
        echo=False,
    )

    answer = output["choices"][0]["text"].strip()
    found = "spec not found" not in answer.lower()

    return answer, found


def refine_query(raw_question: str) -> str:
    """
    Rewrite a casual mechanic question into a precise technical query
    for better vector search recall.

    This runs WITHOUT the LLM (rule-based) for speed on low-end hardware.
    A lightweight LLM call can replace this when resources allow.
    """
    q = raw_question.lower().strip()

    substitutions = {
        "how tight": "tightening torque specification",
        "how much torque": "torque specification N·m",
        "what oil": "engine oil specification viscosity grade",
        "oil change": "engine oil capacity and specification",
        "gap": "clearance specification tolerance",
        "spark plug gap": "spark plug electrode gap specification",
        "lug nut": "wheel lug nut torque specification",
        "head bolt": "cylinder head bolt torque specification sequence",
        "timing": "valve timing specification ignition timing",
        "coolant": "coolant specification capacity",
        "brake fluid": "brake fluid specification DOT rating",
        "belt tension": "drive belt tension specification",
    }

    for casual, technical in substitutions.items():
        if casual in q:
            q = q.replace(casual, technical)

    return q.strip()


# ─── Helpers ──────────────────────────────────────────────────────────────────

def _format_context(chunks: list[dict]) -> str:
    """Format retrieved chunks into the context block for the prompt."""
    parts = []
    for i, chunk in enumerate(chunks, 1):
        header = f"[{i}] {chunk['manual_title']} — Page {chunk['page']}"
        if chunk.get("section_header"):
            header += f" — {chunk['section_header']}"
        parts.append(f"{header}\n{chunk['text']}")
    return "\n\n".join(parts)
