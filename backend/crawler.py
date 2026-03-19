# ───── MEC_INTEL Lightweight Manual Crawler ─────
# Just the crawling, no LLM, no 2GB models.
# High-speed PDF text parsing + keyword-based spec search.

import sys
import os
import re
from pathlib import Path
from typing import List, Dict, Tuple
import fitz # PyMuPDF
from dataclasses import dataclass

@dataclass
class SpecMatch:
    keyword: str
    page_num: int
    context: str
    section: str = "Unknown"

# ── Patterns common in automotive service manuals ─────────────────────────────
SPEC_KEYWORDS = [
    r"torque", r"n·m", r"ft-lb", r"kgf-m",
    r"clearance", r"gap", r"tolerance",
    r"viscosity", r"capacity", r"dot-3", r"dot-4",
    r"limit", r"specification", r"service data"
]

SECTION_HEADERS = [
    r"SECTION\s+\d+", 
    r"ENGINE\b", r"TRANSMISSION\b", r"BRAKES?\b", 
    r"SUSPENSION\b", r"STEERING\b", r"ELECTRICAL\b"
]

class ManualCrawler:
    def __init__(self, pdf_path: str):
        self.pdf_path = Path(pdf_path)
        if not self.pdf_path.exists():
            raise FileNotFoundError(f"Manual not found: {pdf_path}")
        self.doc = fitz.open(str(self.pdf_path))
        self.title = self.doc.metadata.get("title") or self.pdf_path.name
        self.current_section = "Introduction"

    def crawl_for_specs(self, query: str = None) -> List[SpecMatch]:
        """Iterates through every page and extracts potential spec blocks."""
        matches = []
        for page_num in range(len(self.doc)):
            page = self.doc[page_num]
            text = page.get_text("text").strip()
            lines = text.split("\n")

            # Check for section headers on this page
            for line in lines[:10]: # Usually at top of page
                for h_pat in SECTION_HEADERS:
                    if re.search(h_pat, line, re.IGNORECASE):
                        self.current_section = line.strip()

            # Look for spec keywords or query
            search_list = [query] if query else SPEC_KEYWORDS
            for kw in search_list:
                if not kw: continue
                # Search using regex for better boundary control
                pattern = re.compile(rf"\b{kw}\b", re.IGNORECASE)
                match_indices = [i for i, line in enumerate(lines) if pattern.search(line)]
                
                for idx in match_indices:
                    # Capture 2 lines before/after for context
                    start = max(0, idx - 2)
                    end = min(len(lines), idx + 3)
                    context = "\n".join(lines[start:end])
                    
                    matches.append(SpecMatch(
                        keyword=kw,
                        page_num=page_num + 1,
                        context=context,
                        section=self.current_section
                    ))
        return matches

    def run_report(self, query: str = None):
        print(f"══ MEC_INTEL CRAWLER ══════════════════════════════════════")
        print(f"Manual: {self.title}")
        print(f"Target: {'Specifications' if not query else f'Term: {query}'}")
        print(f"═══════════════════════════════════════════════════════════\n")
        
        matches = self.crawl_for_specs(query)
        if not matches:
            print(f"No specifications found for query: {query}")
            return

        # De-duplicate matches that share the same context on the same page
        seen = set()
        unique_matches = []
        for m in matches:
            fingerprint = (m.page_num, m.context[:50])
            if fingerprint not in seen:
                unique_matches.append(m)
                seen.add(fingerprint)

        for i, m in enumerate(unique_matches):
            print(f"[{i+1}] Section: {m.section}")
            print(f"    Page: {m.page_num}")
            print(f"    Context:")
            # Highlight the line containing the spec
            for line in m.context.split("\n"):
                indent = "      > " if any(re.search(f"\\b{kw}\\b", line, re.IGNORECASE) for kw in (([query] if query else SPEC_KEYWORDS))) else "        "
                print(f"{indent}{line}")
            print("-" * 50)

if __name__ == "__main__":
    if len(sys.argv) < 2:
        print("Usage: python crawler.py <path_to_pdf> [search_term]")
        print("Example: python crawler.py workshop_manual.pdf torque")
        sys.exit(1)
    
    manual_path = sys.argv[1]
    search_term = sys.argv[2] if len(sys.argv) > 2 else None
    
    try:
        crawler = ManualCrawler(manual_path)
        crawler.run_report(search_term)
    except Exception as e:
        print(f"Error: {e}")
