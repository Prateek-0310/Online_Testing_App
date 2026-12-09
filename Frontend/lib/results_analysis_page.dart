part of 'main.dart';

class ResultScreen extends StatefulWidget {
  const ResultScreen({
    required this.api,
    required this.token,
    required this.attemptId,
    required this.onDashboard,
    required this.onGeneratePractice,
    super.key,
  });

  final Api api;
  final String token;
  final String attemptId;
  final VoidCallback onDashboard;
  final Future<void> Function() onGeneratePractice;

  @override
  State<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends State<ResultScreen> {
  Map<String, dynamic> _result = {};
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      _result = _map(
        await widget.api.get(
          '/api/attempts/${widget.attemptId}/result',
          token: widget.token,
        ),
      );
    } on ApiException catch (error) {
      _error = error.message;
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _retake() async {
    try {
      final attempt = _map(
        await widget.api.post(
          '/api/attempts/start/${_result['testId']}',
          token: widget.token,
        ),
      );
      if (!mounted) return;
      await Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => ExamScreen(
            api: widget.api,
            token: widget.token,
            attempt: attempt,
            onDashboard: widget.onDashboard,
            onGeneratePractice: widget.onGeneratePractice,
          ),
        ),
      );
    } on ApiException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.message)));
      }
    }
  }

  void _backToDashboard() {
    Navigator.of(context).popUntil((route) => route.isFirst);
    widget.onDashboard();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: _LoadingView());
    }
    if (_error != null) {
      return Scaffold(
        appBar: AppBar(),
        body: _PageError(message: _error!, onRetry: _load),
      );
    }
    final percentage = (_result['percentage'] as num?)?.toDouble() ?? 0;
    final reviews = _maps(_result['questionReview']);
    return Scaffold(
      backgroundColor: _canvas,
      appBar: AppBar(
        backgroundColor: _surface,
        title: const Text('Test results'),
        leading: IconButton(
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(Icons.arrow_back),
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 900),
          child: ListView(
            padding: const EdgeInsets.all(22),
            children: [
              Container(
                padding: const EdgeInsets.all(27),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(21),
                  gradient: const LinearGradient(
                    colors: [Color(0xFF302E2D), Color(0xFF222120)],
                  ),
                ),
                child: Column(
                  children: [
                    const Icon(
                      Icons.celebration_outlined,
                      color: _teal,
                      size: 35,
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'TEST COMPLETED',
                      style: TextStyle(
                        color: _muted,
                        fontSize: 10,
                        letterSpacing: 1.3,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _result['testTitle']?.toString() ?? 'Your result',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 21,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      _result['studentName']?.toString() ?? 'Student',
                      style: const TextStyle(color: _muted, fontSize: 12),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      '${percentage.toStringAsFixed(1)}%',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 52,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -2,
                      ),
                    ),
                    Text(
                      '${_result['score'] ?? 0} out of ${_result['totalMarks'] ?? 0} marks',
                      style: const TextStyle(color: _muted, fontSize: 13),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 17),
              Row(
                children: [
                  Expanded(
                    child: _ResultStat(
                      label: 'Correct',
                      value: '${_result['correctCount'] ?? 0}',
                      color: const Color(0xFF8FD3AC),
                      background: _surfaceRaised,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _ResultStat(
                      label: 'Incorrect',
                      value: '${_result['incorrectCount'] ?? 0}',
                      color: const Color(0xFFFFA59A),
                      background: _surfaceRaised,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _ResultStat(
                      label: 'Skipped',
                      value: '${_result['unansweredCount'] ?? 0}',
                      color: _muted,
                      background: _surfaceRaised,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _ResultStat(
                      label: 'Accuracy',
                      value: '${_result['accuracy'] ?? 0}%',
                      color: const Color(0xFFC2A5FF),
                      background: _surfaceRaised,
                    ),
                  ),
                ],
              ),
              if ((_result['weakTopics'] as List?)?.isNotEmpty == true) ...[
                const SizedBox(height: 19),
                Container(
                  padding: const EdgeInsets.all(17),
                  decoration: _cardDecoration(),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Topics to revisit',
                        style: TextStyle(
                          color: _ink,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 7,
                        children: (_result['weakTopics'] as List)
                            .map(
                              (topic) => Chip(
                                label: Text(topic.toString()),
                                visualDensity: VisualDensity.compact,
                              ),
                            )
                            .toList(),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 24),
              Text(
                'Question review',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 13),
              ...reviews.asMap().entries.map(
                (entry) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _ReviewCard(index: entry.key, review: entry.value),
                ),
              ),
              const SizedBox(height: 20),
              Wrap(
                spacing: 12,
                runSpacing: 10,
                children: [
                  OutlinedButton.icon(
                    onPressed: _retake,
                    icon: const Icon(Icons.replay_rounded),
                    label: const Text('Retake test'),
                  ),
                  if (_result['isPractice'] == true)
                    OutlinedButton.icon(
                      onPressed: widget.onGeneratePractice,
                      icon: const Icon(Icons.auto_awesome_outlined),
                      label: const Text('Generate new practice test'),
                    ),
                  FilledButton.icon(
                    onPressed: _backToDashboard,
                    icon: const Icon(Icons.home_outlined),
                    label: const Text('Back to dashboard'),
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

class _ResultStat extends StatelessWidget {
  const _ResultStat({
    required this.label,
    required this.value,
    required this.color,
    required this.background,
  });

  final String label;
  final String value;
  final Color color;
  final Color background;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 15, horizontal: 9),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              color: color,
              fontSize: 19,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(color: _muted, fontSize: 10),
          ),
        ],
      ),
    );
  }
}

class _ReviewCard extends StatelessWidget {
  const _ReviewCard({required this.index, required this.review});

  final int index;
  final Map<String, dynamic> review;

  @override
  Widget build(BuildContext context) {
    final options = (review['options'] as List?) ?? const [];
    final correct = (review['correctIndex'] as num?)?.toInt();
    final selected = (review['selectedIndex'] as num?)?.toInt();
    return Container(
      padding: const EdgeInsets.all(17),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'QUESTION ${index + 1}',
                style: const TextStyle(
                  color: _muted,
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  letterSpacing: .8,
                ),
              ),
              const Spacer(),
              Icon(
                review['isCorrect'] == true ? Icons.check_circle : Icons.cancel,
                color: review['isCorrect'] == true
                    ? const Color(0xFF8FD3AC)
                    : const Color(0xFFFFA59A),
                size: 17,
              ),
              const SizedBox(width: 5),
              Text(
                review['isCorrect'] == true ? 'Correct' : 'Review',
                style: TextStyle(
                  color: review['isCorrect'] == true
                      ? const Color(0xFF8FD3AC)
                      : const Color(0xFFFFA59A),
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            review['questionText']?.toString() ?? '',
            style: const TextStyle(
              color: _ink,
              fontWeight: FontWeight.w600,
              fontSize: 13,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 12),
          ...List.generate(options.length, (optionIndex) {
            final isCorrect = correct == optionIndex;
            final wasSelected = selected == optionIndex;
            final color = isCorrect
                ? const Color(0xFF8FD3AC)
                : wasSelected
                ? const Color(0xFFFFA59A)
                : _muted;
            final label = isCorrect
                ? 'Correct answer'
                : wasSelected
                ? 'Your answer'
                : null;
            return Padding(
              padding: const EdgeInsets.only(bottom: 7),
              child: Row(
                children: [
                  Icon(
                    isCorrect
                        ? Icons.check_circle_outline
                        : wasSelected
                        ? Icons.radio_button_checked
                        : Icons.radio_button_unchecked,
                    size: 16,
                    color: color,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      options[optionIndex].toString(),
                      style: TextStyle(
                        color: color,
                        fontSize: 12,
                        fontWeight: isCorrect || wasSelected
                            ? FontWeight.w600
                            : FontWeight.w400,
                      ),
                    ),
                  ),
                  if (label != null)
                    Text(label, style: TextStyle(color: color, fontSize: 10)),
                ],
              ),
            );
          }),
          if ((review['explanation']?.toString() ?? '').isNotEmpty) ...[
            const Divider(height: 22),
            Text(
              review['explanation'].toString(),
              style: const TextStyle(color: _muted, fontSize: 12, height: 1.55),
            ),
          ],
        ],
      ),
    );
  }
}
