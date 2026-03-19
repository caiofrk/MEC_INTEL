// models.dart — Dart data models mirroring the Python Pydantic schemas

class ManualMeta {
  final String id;
  final String filename;
  final String title;
  final int pages;
  final int chunks;
  final int sizeBytes;
  final String status;
  final String createdAt;

  const ManualMeta({
    required this.id,
    required this.filename,
    required this.title,
    required this.pages,
    required this.chunks,
    required this.sizeBytes,
    required this.status,
    required this.createdAt,
  });

  factory ManualMeta.fromJson(Map<String, dynamic> j) => ManualMeta(
    id: j['id'] as String,
    filename: j['filename'] as String,
    title: j['title'] as String,
    pages: j['pages'] as int,
    chunks: j['chunks'] as int,
    sizeBytes: j['size_bytes'] as int,
    status: j['status'] as String,
    createdAt: j['created_at'] as String,
  );

  String get sizeFormatted {
    final kb = sizeBytes / 1024;
    if (kb < 1024) return '${kb.toStringAsFixed(1)} KB';
    return '${(kb / 1024).toStringAsFixed(1)} MB';
  }
}

class IngestResponse {
  final String manualId;
  final String status;
  final String message;
  final int chunksCreated;

  const IngestResponse({
    required this.manualId,
    required this.status,
    required this.message,
    required this.chunksCreated,
  });

  factory IngestResponse.fromJson(Map<String, dynamic> j) => IngestResponse(
    manualId: j['manual_id'] as String,
    status: j['status'] as String,
    message: j['message'] as String,
    chunksCreated: j['chunks_created'] as int,
  );
}

class SourceChunk {
  final String text;
  final String manualTitle;
  final int page;
  final int chunkIndex;
  final double score;

  const SourceChunk({
    required this.text,
    required this.manualTitle,
    required this.page,
    required this.chunkIndex,
    required this.score,
  });

  factory SourceChunk.fromJson(Map<String, dynamic> j) => SourceChunk(
    text: j['text'] as String,
    manualTitle: j['manual_title'] as String,
    page: j['page'] as int,
    chunkIndex: j['chunk_index'] as int,
    score: (j['score'] as num).toDouble(),
  );
}

class QueryResponse {
  final String question;
  final String refinedQuestion;
  final String answer;
  final List<SourceChunk> sources;
  final bool foundInLibrary;

  const QueryResponse({
    required this.question,
    required this.refinedQuestion,
    required this.answer,
    required this.sources,
    required this.foundInLibrary,
  });

  factory QueryResponse.fromJson(Map<String, dynamic> j) => QueryResponse(
    question: j['question'] as String,
    refinedQuestion: j['refined_question'] as String,
    answer: j['answer'] as String,
    sources: (j['sources'] as List)
        .map((s) => SourceChunk.fromJson(s as Map<String, dynamic>))
        .toList(),
    foundInLibrary: j['found_in_library'] as bool,
  );
}

class LibraryStats {
  final int totalManuals;
  final int totalChunks;
  final int totalSizeBytes;
  final String vectorStoreType;

  const LibraryStats({
    required this.totalManuals,
    required this.totalChunks,
    required this.totalSizeBytes,
    required this.vectorStoreType,
  });

  factory LibraryStats.fromJson(Map<String, dynamic> j) => LibraryStats(
    totalManuals: j['total_manuals'] as int,
    totalChunks: j['total_chunks'] as int,
    totalSizeBytes: j['total_size_bytes'] as int,
    vectorStoreType: j['vector_store_type'] as String,
  );

  String get sizeFormatted {
    final mb = totalSizeBytes / (1024 * 1024);
    return '${mb.toStringAsFixed(1)} MB';
  }
}
