# ─── MEC_INTEL Backend — Dockerfile ──────────────────────────────────────────
# Multi-stage build optimized for ARM64 (Raspberry Pi 5 / Mobile SoC)
# Base: python:3.11-slim — ~150 MB vs full python:3.11 at ~900 MB

FROM python:3.11-slim AS base

# ── System dependencies ────────────────────────────────────────────────────
RUN apt-get update && apt-get install -y --no-install-recommends \
    # PyMuPDF / libmupdf
    libmupdf-dev \
    # EasyOCR / OpenCV
    libglib2.0-0 libsm6 libxext6 libxrender-dev libgomp1 \
    # Build tools for llama-cpp-python compilation
    build-essential cmake \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /app

# ── Python dependencies ────────────────────────────────────────────────────
COPY requirements.txt .
RUN pip install --no-cache-dir --upgrade pip && \
    pip install --no-cache-dir -r requirements.txt

# ── Application code ───────────────────────────────────────────────────────
COPY . .

# Create data directories
RUN mkdir -p data/uploads models

# ── Runtime ────────────────────────────────────────────────────────────────
EXPOSE 8000

# Single worker — intentional: llama-cpp and FAISS are not fork-safe
CMD ["uvicorn", "app.main:app", \
     "--host", "0.0.0.0", \
     "--port", "8000", \
     "--workers", "1", \
     "--log-level", "info"]
