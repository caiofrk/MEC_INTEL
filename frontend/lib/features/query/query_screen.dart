// query_screen.dart — High-contrast Query & Answer Screen
// Designed for mechanics with dirty hands:
//  - Large answer text
//  - Monospace spec values in amber
//  - Clear source citations with page numbers
//  - Red banner when spec is not found (hallucination guard)

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import '../../app/app_theme.dart';
import '../../models/models.dart';
import '../../providers/providers.dart';

class QueryScreen extends StatefulWidget {
  const QueryScreen({super.key});

  @override
  State<QueryScreen> createState() => _QueryScreenState();
}

class _QueryScreenState extends State<QueryScreen> {
  final _controller = TextEditingController();
  final _scrollController = ScrollController();
  final _focusNode = FocusNode();

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  Future<void> _ask() async {
    final q = _controller.text.trim();
    if (q.isEmpty) return;
    _focusNode.unfocus();
    await context.read<QueryProvider>().ask(q);
    // Scroll to answer
    await Future.delayed(const Duration(milliseconds: 200));
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 600),
        curve: Curves.easeOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<QueryProvider>(
      builder: (context, query, _) {
        return Scaffold(
          backgroundColor: AppTheme.surface,
          appBar: AppBar(
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Ask the Librarian'),
                if (query.scopedManualTitle != null)
                  Text(
                    '📗 ${query.scopedManualTitle}',
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppTheme.accent,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
              ],
            ),
            actions: [
              if (query.scopedManualId != null)
                TextButton.icon(
                  icon: const Icon(
                    Icons.clear_rounded,
                    size: 14,
                    color: AppTheme.textSecondary,
                  ),
                  label: const Text(
                    'All Manuals',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                  onPressed: () => query.setScopeManual(null, null),
                ),
              if (query.response != null)
                IconButton(
                  icon: const Icon(
                    Icons.refresh_rounded,
                    color: AppTheme.textSecondary,
                  ),
                  onPressed: query.clear,
                  tooltip: 'New question',
                ),
            ],
          ),
          body: Column(
            children: [
              // ── Answer Area ────────────────────────────────────────────────
              Expanded(
                child: SingleChildScrollView(
                  controller: _scrollController,
                  padding: const EdgeInsets.all(16),
                  child: _buildContent(query),
                ),
              ),

              // ── Input Bar ──────────────────────────────────────────────────
              _InputBar(
                controller: _controller,
                focusNode: _focusNode,
                onSubmit: query.state == QueryState.loading ? null : _ask,
                isLoading: query.state == QueryState.loading,
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildContent(QueryProvider query) {
    switch (query.state) {
      case QueryState.idle:
        return _IdleHints();
      case QueryState.loading:
        return _ThinkingView();
      case QueryState.error:
        return _ErrorView(message: query.error ?? 'Unknown error');
      case QueryState.done:
        if (query.response == null) return const SizedBox.shrink();
        return _AnswerView(response: query.response!);
    }
  }
}

// ── Input Bar ─────────────────────────────────────────────────────────────────

class _InputBar extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode focusNode;
  final VoidCallback? onSubmit;
  final bool isLoading;

  const _InputBar({
    required this.controller,
    required this.focusNode,
    required this.onSubmit,
    required this.isLoading,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppTheme.surfaceVariant,
        border: Border(top: BorderSide(color: AppTheme.border, width: 1)),
      ),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: controller,
              focusNode: focusNode,
              style: const TextStyle(
                color: AppTheme.textPrimary,
                fontSize: 16,
                fontWeight: FontWeight.w400,
              ),
              minLines: 1,
              maxLines: 4,
              textInputAction: TextInputAction.send,
              onSubmitted: (_) => onSubmit?.call(),
              decoration: InputDecoration(
                hintText: 'e.g. "How tight are the head bolts?"',
                suffixIcon: controller.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(
                          Icons.clear_rounded,
                          size: 18,
                          color: AppTheme.textMuted,
                        ),
                        onPressed: controller.clear,
                      )
                    : null,
              ),
            ),
          ),
          const SizedBox(width: 10),
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: onSubmit != null ? AppTheme.primary : AppTheme.border,
              borderRadius: BorderRadius.circular(14),
            ),
            child: IconButton(
              onPressed: onSubmit,
              icon: isLoading
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppTheme.onPrimary,
                      ),
                    )
                  : const Icon(
                      Icons.send_rounded,
                      color: AppTheme.onPrimary,
                      size: 22,
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Answer View ───────────────────────────────────────────────────────────────

class _AnswerView extends StatelessWidget {
  final QueryResponse response;
  const _AnswerView({required this.response});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Refined query indicator
        if (response.refinedQuestion != response.question)
          Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: AppTheme.accentDim,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.auto_fix_high_rounded,
                  size: 13,
                  color: AppTheme.accent,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Refined: ${response.refinedQuestion}',
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppTheme.accent,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ),
              ],
            ),
          ),

        // ── Hallucination Guard Banner ──────────────────────────────────────
        if (!response.foundInLibrary)
          Container(
            width: double.infinity,
            margin: const EdgeInsets.only(bottom: 16),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppTheme.error.withAlpha(25),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppTheme.error.withAlpha(100)),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.warning_amber_rounded,
                  color: AppTheme.error,
                  size: 22,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Spec not found in your library.',
                    style: TextStyle(
                      color: AppTheme.error,
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                    ),
                  ),
                ),
              ],
            ),
          ).animate().fadeIn(duration: 300.ms).shake(duration: 400.ms),

        // ── Main Answer Card ───────────────────────────────────────────────
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      response.foundInLibrary
                          ? Icons.check_circle_rounded
                          : Icons.info_outline_rounded,
                      color: response.foundInLibrary
                          ? AppTheme.success
                          : AppTheme.warning,
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      response.foundInLibrary
                          ? 'Found in Library'
                          : 'Not Found',
                      style: TextStyle(
                        color: response.foundInLibrary
                            ? AppTheme.success
                            : AppTheme.warning,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  response.answer,
                  style: const TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: 16,
                    height: 1.65,
                  ),
                ),
              ],
            ),
          ),
        ).animate().fadeIn(duration: 400.ms).slideY(begin: 0.1, end: 0),

        // ── Sources ────────────────────────────────────────────────────────
        if (response.sources.isNotEmpty) ...[
          const SizedBox(height: 20),
          const Text(
            'SOURCES',
            style: TextStyle(
              color: AppTheme.textMuted,
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.5,
            ),
          ),
          const SizedBox(height: 8),
          ...response.sources.asMap().entries.map(
            (e) => _SourceChunkCard(chunk: e.value, index: e.key + 1)
                .animate()
                .fadeIn(delay: (e.key * 80).ms)
                .slideY(begin: 0.1, end: 0),
          ),
        ],
      ],
    );
  }
}

class _SourceChunkCard extends StatelessWidget {
  final SourceChunk chunk;
  final int index;
  const _SourceChunkCard({required this.chunk, required this.index});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: AppTheme.surfaceElevated,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppTheme.border),
      ),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
          leading: Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: AppTheme.accentDim,
              borderRadius: BorderRadius.circular(6),
            ),
            alignment: Alignment.center,
            child: Text(
              '$index',
              style: const TextStyle(
                color: AppTheme.accent,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          title: Text(
            chunk.manualTitle,
            style: const TextStyle(
              color: AppTheme.textPrimary,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
          subtitle: Text(
            'Page ${chunk.page}  ·  match ${(chunk.score * 100).toStringAsFixed(0)}%',
            style: AppTheme.pageRefStyle,
          ),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
              child: Text(
                chunk.text,
                style: const TextStyle(
                  color: AppTheme.textSecondary,
                  fontSize: 12,
                  height: 1.6,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Supporting views ──────────────────────────────────────────────────────────

class _IdleHints extends StatelessWidget {
  final List<String> _examples = const [
    'Head bolt torque and sequence?',
    'Valve clearance intake and exhaust?',
    'Spark plug gap specification?',
    'Engine oil capacity and viscosity?',
    'Front wheel bearing preload?',
    'Coolant change interval?',
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 8),
        Text(
          'Ask anything in the manual. Try:',
          style: const TextStyle(
            color: AppTheme.textSecondary,
            fontSize: 12,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: _examples
              .asMap()
              .entries
              .map(
                (e) => _SuggestionChip(
                  label: e.value,
                  onTap: () {
                    // Tap to fill the text field — access via context would require
                    // a different architecture; for now show example as snack.
                  },
                ).animate().fadeIn(delay: (e.key * 50).ms),
              )
              .toList(),
        ),
      ],
    );
  }
}

class _SuggestionChip extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  const _SuggestionChip({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: AppTheme.surfaceVariant,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppTheme.border),
        ),
        child: Text(
          label,
          style: const TextStyle(
            color: AppTheme.textSecondary,
            fontSize: 12,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );
  }
}

class _ThinkingView extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const SizedBox(height: 60),
        const CircularProgressIndicator(color: AppTheme.primary, strokeWidth: 3)
            .animate(onPlay: (c) => c.repeat())
            .scaleXY(
              begin: 0.9,
              end: 1.0,
              duration: 800.ms,
              curve: Curves.easeInOut,
            ),
        const SizedBox(height: 24),
        Text(
              'Searching library…',
              style: const TextStyle(
                color: AppTheme.textSecondary,
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            )
            .animate(onPlay: (c) => c.repeat(reverse: true))
            .tint(color: AppTheme.primary, duration: 1500.ms),
        const SizedBox(height: 8),
        const Text(
          'Running LLM inference on-device',
          style: TextStyle(color: AppTheme.textMuted, fontSize: 12),
        ),
      ],
    );
  }
}

class _ErrorView extends StatelessWidget {
  final String message;
  const _ErrorView({required this.message});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          children: [
            const Icon(
              Icons.error_outline_rounded,
              color: AppTheme.error,
              size: 48,
            ),
            const SizedBox(height: 16),
            Text(
              'Query Failed',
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
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
