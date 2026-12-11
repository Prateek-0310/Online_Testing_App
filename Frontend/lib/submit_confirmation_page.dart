part of 'main.dart';

class SubmitConfirmationScreen extends StatelessWidget {
  const SubmitConfirmationScreen({
    required this.totalQuestions,
    required this.answeredQuestions,
    required this.unansweredQuestions,
    required this.markedForReviewQuestions,
    super.key,
  });

  final int totalQuestions;
  final int answeredQuestions;
  final int unansweredQuestions;
  final int markedForReviewQuestions;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _canvas,
      appBar: AppBar(
        backgroundColor: _surface,
        title: const Text('Submit test'),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 620),
          child: _PageScroll(
            children: [
              const _PageHeading(
                eyebrow: 'FINAL REVIEW',
                title: 'Ready to submit?',
                subtitle: 'Check your answers before final submission.',
              ),
              const SizedBox(height: 22),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: _cardDecoration(),
                child: Column(
                  children: [
                    _SummaryRow(
                      label: 'Total questions',
                      value: totalQuestions,
                    ),
                    _SummaryRow(label: 'Answered', value: answeredQuestions),
                    _SummaryRow(
                      label: 'Unanswered',
                      value: unansweredQuestions,
                    ),
                    _SummaryRow(
                      label: 'Marked for review',
                      value: markedForReviewQuestions,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              const _InlineMessage(
                message:
                    'After submission, your answers cannot be changed. You can go back to review them before submitting.',
              ),
              const SizedBox(height: 22),
              Wrap(
                spacing: 12,
                runSpacing: 10,
                children: [
                  OutlinedButton.icon(
                    onPressed: () => Navigator.pop(context, false),
                    icon: const Icon(Icons.arrow_back),
                    label: const Text('Go back to test'),
                  ),
                  FilledButton.icon(
                    onPressed: () => Navigator.pop(context, true),
                    icon: const Icon(Icons.send_rounded),
                    label: const Text('Submit test'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({required this.label, required this.value});

  final String label;
  final int value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Row(
        children: [
          Expanded(
            child: Text(label, style: const TextStyle(color: _muted)),
          ),
          Text(
            '$value',
            style: const TextStyle(color: _ink, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}
