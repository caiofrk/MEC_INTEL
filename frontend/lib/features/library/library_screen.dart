// library_screen.dart — Manual Library with Upload Flow

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:percent_indicator/linear_percent_indicator.dart';
import 'package:provider/provider.dart';
import '../../app/app_theme.dart';
import '../../models/models.dart';
import '../../providers/providers.dart';
import '../query/query_screen.dart';

class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key});

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<LibraryProvider>().refresh();
    });
  }

  Future<void> _pickAndUpload() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf'],
      allowMultiple: false,
    );
    if (result == null || result.files.isEmpty) return;

    final file = result.files.first;
    if (file.path == null) return;

    if (!mounted) return;
    await context.read<IngestProvider>().uploadFile(file.path!, file.name);

    if (!mounted) return;
    final ingest = context.read<IngestProvider>();
    if (ingest.state == IngestState.done) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '✓ Indexed ${ingest.result?.chunksCreated} chunks',
            style: const TextStyle(color: AppTheme.onPrimary),
          ),
          backgroundColor: AppTheme.success,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      );
      ingest.reset();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer2<LibraryProvider, IngestProvider>(
      builder: (context, library, ingest, _) {
        return Scaffold(
          backgroundColor: AppTheme.surface,
          appBar: AppBar(
            title: Row(
              children: [
                const Icon(
                  Icons.menu_book_rounded,
                  color: AppTheme.primary,
                  size: 22,
                ),
                const SizedBox(width: 10),
                const Text('Manual Library'),
                if (library.stats != null) ...[
                  const SizedBox(width: 12),
                  _StatsBadge(stats: library.stats!),
                ],
              ],
            ),
            actions: [
              IconButton(
                icon: const Icon(Icons.refresh_rounded),
                onPressed: library.refresh,
                tooltip: 'Refresh library',
              ),
            ],
          ),
          body: Column(
            children: [
              // ── Upload Progress Bar ─────────────────────────────────────────
              if (ingest.state == IngestState.uploading)
                _UploadProgressBanner(
                  progress: ingest.progress,
                ).animate().fadeIn(duration: 300.ms),

              // ── Body ──────────────────────────────────────────────────────
              Expanded(
                child:
                    library.state == LibraryState.loading &&
                        library.manuals.isEmpty
                    ? const _LoadingView()
                    : library.state == LibraryState.error
                    ? _ErrorView(
                        message: library.error ?? 'Unknown error',
                        onRetry: library.refresh,
                      )
                    : library.manuals.isEmpty
                    ? _BlankSlateView(onUpload: _pickAndUpload)
                    : _ManualList(
                        manuals: library.manuals,
                        onUpload: _pickAndUpload,
                      ),
              ),
            ],
          ),
          floatingActionButton: library.manuals.isNotEmpty
              ? FloatingActionButton.extended(
                  onPressed: ingest.state == IngestState.uploading
                      ? null
                      : _pickAndUpload,
                  backgroundColor: AppTheme.primary,
                  foregroundColor: AppTheme.onPrimary,
                  icon: const Icon(Icons.add_rounded),
                  label: const Text(
                    'Add Manual',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ).animate().slideY(
                  begin: 1,
                  end: 0,
                  duration: 400.ms,
                  curve: Curves.easeOut,
                )
              : null,
        );
      },
    );
  }
}

// ── Sub-widgets ────────────────────────────────────────────────────────────────

class _StatsBadge extends StatelessWidget {
  final LibraryStats stats;
  const _StatsBadge({required this.stats});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: AppTheme.accentDim,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.accent.withAlpha(80)),
      ),
      child: Text(
        '${stats.totalManuals} manuals · ${stats.totalChunks} chunks',
        style: const TextStyle(
          fontSize: 11,
          color: AppTheme.accent,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _UploadProgressBanner extends StatelessWidget {
  final double progress;
  const _UploadProgressBanner({required this.progress});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppTheme.surfaceVariant,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const SizedBox(
                width: 14,
                height: 14,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: AppTheme.primary,
                ),
              ),
              const SizedBox(width: 10),
              Text(
                progress < 1.0
                    ? 'Uploading… ${(progress * 100).toStringAsFixed(0)}%'
                    : 'Indexing chunks (embedding + storing)…',
                style: const TextStyle(
                  color: AppTheme.textSecondary,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          LinearPercentIndicator(
            lineHeight: 4,
            percent: progress.clamp(0.0, 1.0),
            backgroundColor: AppTheme.border,
            progressColor: AppTheme.primary,
            barRadius: const Radius.circular(2),
            padding: EdgeInsets.zero,
          ),
        ],
      ),
    );
  }
}

class _BlankSlateView extends StatelessWidget {
  final VoidCallback onUpload;
  const _BlankSlateView({required this.onUpload});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
                  width: 96,
                  height: 96,
                  decoration: BoxDecoration(
                    color: AppTheme.primaryDim.withAlpha(60),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: AppTheme.primary.withAlpha(80),
                      width: 2,
                    ),
                  ),
                  child: const Icon(
                    Icons.library_books_rounded,
                    size: 48,
                    color: AppTheme.primary,
                  ),
                )
                .animate(onPlay: (c) => c.repeat(reverse: true))
                .scaleXY(
                  begin: 1.0,
                  end: 1.04,
                  duration: 2.seconds,
                  curve: Curves.easeInOut,
                ),
            const SizedBox(height: 28),
            Text(
              'Library is Empty',
              style: Theme.of(
                context,
              ).textTheme.displaySmall?.copyWith(color: AppTheme.textPrimary),
            ),
            const SizedBox(height: 12),
            Text(
              'Upload your first service manual to activate the AI librarian.\nThe engine knows only what you give it.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: AppTheme.textSecondary,
                height: 1.6,
              ),
            ),
            const SizedBox(height: 36),
            ElevatedButton.icon(
              onPressed: onUpload,
              icon: const Icon(Icons.upload_file_rounded, size: 20),
              label: const Text('Upload Service Manual (PDF)'),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: 28,
                  vertical: 18,
                ),
              ),
            ).animate().fadeIn(delay: 200.ms).slideY(begin: 0.3, end: 0),
            const SizedBox(height: 16),
            Text(
              'Supported: OEM PDFs with text layer (fast)\nor scanned pages (OCR fallback, slower)',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 12,
                color: AppTheme.textMuted,
                fontStyle: FontStyle.italic,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ManualList extends StatelessWidget {
  final List<ManualMeta> manuals;
  final VoidCallback onUpload;
  const _ManualList({required this.manuals, required this.onUpload});

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
      itemCount: manuals.length,
      separatorBuilder: (context, index) => const SizedBox(height: 10),
      itemBuilder: (context, i) => _ManualCard(
        manual: manuals[i],
      ).animate().fadeIn(delay: (i * 60).ms).slideX(begin: -0.05, end: 0),
    );
  }
}

class _ManualCard extends StatelessWidget {
  final ManualMeta manual;
  const _ManualCard({required this.manual});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () {
          context.read<QueryProvider>().setScopeManual(manual.id, manual.title);
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const QueryScreen()),
          );
        },
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              // ── Icon ────────────────────────────────────────────────────────
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: AppTheme.primaryDim.withAlpha(60),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.picture_as_pdf_rounded,
                  color: AppTheme.primary,
                  size: 26,
                ),
              ),
              const SizedBox(width: 14),

              // ── Info ────────────────────────────────────────────────────────
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      manual.title,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                        color: AppTheme.textPrimary,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        _MetaChip(
                          icon: Icons.description_rounded,
                          label: '${manual.pages}p',
                        ),
                        const SizedBox(width: 8),
                        _MetaChip(
                          icon: Icons.layers_rounded,
                          label: '${manual.chunks} chunks',
                        ),
                        const SizedBox(width: 8),
                        _MetaChip(
                          icon: Icons.storage_rounded,
                          label: manual.sizeFormatted,
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // ── Actions ──────────────────────────────────────────────────────
              Column(
                children: [
                  IconButton(
                    icon: const Icon(
                      Icons.search_rounded,
                      color: AppTheme.accent,
                      size: 22,
                    ),
                    onPressed: () {
                      context.read<QueryProvider>().setScopeManual(
                        manual.id,
                        manual.title,
                      );
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const QueryScreen()),
                      );
                    },
                    tooltip: 'Search this manual',
                  ),
                  IconButton(
                    icon: const Icon(
                      Icons.delete_outline_rounded,
                      color: AppTheme.error,
                      size: 20,
                    ),
                    onPressed: () => _confirmDelete(context),
                    tooltip: 'Remove from library',
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _confirmDelete(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surfaceVariant,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AppTheme.border),
        ),
        title: const Text(
          'Remove Manual?',
          style: TextStyle(color: AppTheme.textPrimary),
        ),
        content: Text(
          '"${manual.title}" and all its indexed data will be permanently removed.',
          style: const TextStyle(color: AppTheme.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text(
              'Cancel',
              style: TextStyle(color: AppTheme.textSecondary),
            ),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(ctx);
              await context.read<LibraryProvider>().deleteManual(manual.id);
            },
            child: const Text(
              'Remove',
              style: TextStyle(color: AppTheme.error),
            ),
          ),
        ],
      ),
    );
  }
}

class _MetaChip extends StatelessWidget {
  final IconData icon;
  final String label;
  const _MetaChip({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 11, color: AppTheme.textMuted),
        const SizedBox(width: 3),
        Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            color: AppTheme.textMuted,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}

class _LoadingView extends StatelessWidget {
  const _LoadingView();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: CircularProgressIndicator(color: AppTheme.primary),
    );
  }
}

class _ErrorView extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const _ErrorView({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.cloud_off_rounded,
              color: AppTheme.error,
              size: 48,
            ),
            const SizedBox(height: 16),
            Text(
              'Connection Error',
              style: Theme.of(
                context,
              ).textTheme.headlineMedium?.copyWith(color: AppTheme.error),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppTheme.textSecondary,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }
}
