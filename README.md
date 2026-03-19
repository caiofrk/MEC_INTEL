# MEC_INTEL — Lightweight Manual Crawler

> **Zero-Resource / Zero-LLM / Offline-Only Mechanical Librarian.**  
> Built for mechanics who need specs instantly without draining 32GB of RAM on local LLMs.

---

## The "Crawler" Approach

Instead of a heavy 2GB Large Language Model, MEC_INTEL now uses a high-speed **Manual Crawler**. 
- **RAM Usage**: < 100 MB (vs 32 GB for LLMs)
- **Speed**: Scans a 500-page manual in ~2 seconds.
- **Accuracy**: Pure extraction, zero hallucinations.
- **Privacy**: No external data, no models, no telemetry.

---

## Quick Start

### 1. Requirements
You only need `PyMuPDF` (fitz) for high-speed parsing:
```bash
pip install pymupdf
```

### 2. Run the Crawler
Navigate to the backend folder and point it at any service manual PDF:
```bash
cd backend
python crawler.py "path/to/your_manual.pdf" [optional_search_term]
```

**Examples:**
- `python crawler.py civic_2024.pdf torque` → Finds all tightening torque specs.
- `python crawler.py engine_manual.pdf gap` → Finds all clearances and gaps.
- `python crawler.py manual.pdf` → Full crawl for all specs (Brakes, Engine, etc).

---

## Why this is better than the LLM approach:
1. **No 2GB Model**: Your disk and RAM are now free.
2. **Instant Search**: No "Thinking..." states or slow inference.
3. **No Hallucinations**: You get exactly what's on the page, with page numbers.
4. **Simple Stack**: Just one Python script, no Docker required.

---

## Advanced Usage (In-Progress)
I'm currently refactoring the Flutter UI to talk to this crawler. For now, the command-line crawler provides the fastest way to get your torque specs.


---

## API Endpoints

| Method | Path | Description |
|--------|------|-------------|
| `GET` | `/health` | Server status + blank_slate flag |
| `POST` | `/ingest/upload` | Upload PDF (multipart/form-data) |
| `GET` | `/library` | List all indexed manuals |
| `GET` | `/library/stats` | Chunk/size/manual counts |
| `DELETE` | `/library/{id}` | Remove manual and its index |
| `POST` | `/query` | RAG question answering |

---

## Project Structure

```
MEC_INTEL/
├── backend/
│   ├── app/
│   │   ├── main.py              # FastAPI app + lifespan
│   │   ├── models.py            # Pydantic schemas
│   │   ├── routers/
│   │   │   ├── ingest.py        # Upload & index pipeline
│   │   │   ├── query.py         # RAG query pipeline
│   │   │   └── library.py       # CRUD for manuals
│   │   └── services/
│   │       ├── extractor.py     # PyMuPDF + EasyOCR
│   │       ├── chunker.py       # Header-aware chunking
│   │       ├── embedder.py      # Sentence-transformers
│   │       ├── vectorstore.py   # FAISS manager
│   │       └── llm.py           # Llama.cpp bridge
│   ├── data/                    # FAISS index + PDFs (gitignored)
│   ├── models/                  # GGUF model (gitignored)
│   ├── Dockerfile
│   └── requirements.txt
├── frontend/
│   └── lib/
│       ├── main.dart
│       ├── app/app_theme.dart   # High-contrast dark design system
│       ├── models/models.dart
│       ├── services/api_service.dart
│       ├── providers/providers.dart
│       └── features/
│           ├── library/         # Manual list + upload
│           ├── query/           # Question answering UI
│           └── settings/        # Backend URL config
└── docker-compose.yml
```
