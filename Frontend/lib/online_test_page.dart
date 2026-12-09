part of 'main.dart';

class ExamScreen extends StatefulWidget {
  const ExamScreen({
    required this.api,
    required this.token,
    required this.attempt,
    required this.onDashboard,
    required this.onGeneratePractice,
    super.key,
  });

  final Api api;
  final String token;
  final Map<String, dynamic> attempt;
  final VoidCallback onDashboard;
  final Future<void> Function() onGeneratePractice;

  @override
  State<ExamScreen> createState() => _ExamScreenState();
}

class _ExamScreenState extends State<ExamScreen> {
  late final List<Map<String, dynamic>> _questions;
  late final List<Map<String, dynamic>> _answers;
  late int _remainingSeconds;
  int _currentIndex = 0;
  Timer? _timer;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _questions = _maps(widget.attempt['questions']);
    _answers = _maps(widget.attempt['answers']);
    _remainingSeconds =
        (widget.attempt['remainingSeconds'] as num?)?.toInt() ?? 0;
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || _submitting) return;
      if (_remainingSeconds <= 1) {
        setState(() => _remainingSeconds = 0);
        _submit();
      } else {
        setState(() => _remainingSeconds--);
      }
    });
    if (_questions.isNotEmpty) _markVisited(0);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Map<String, dynamic> _answerAt(int index) {
    final id = _questions[index]['_id'];
    return _answers.firstWhere(
      (answer) => answer['questionId'].toString() == id.toString(),
      orElse: () => <String, dynamic>{
        'questionId': id,
        'selectedIndex': null,
        'status': 'not_visited',
      },
    );
  }

  Future<void> _saveAnswer(
    int index, {
    int? selectedIndex,
    String? status,
    bool clearAnswer = false,
  }) async {
    final answer = _answerAt(index);
    if (selectedIndex != null || status != null || clearAnswer) {
      answer['selectedIndex'] = clearAnswer
          ? null
          : selectedIndex ?? answer['selectedIndex'];
      answer['status'] =
          status ??
          (answer['selectedIndex'] == null ? 'unanswered' : 'answered');
      final existing = _answers.indexWhere(
        (item) =>
            item['questionId'].toString() == answer['questionId'].toString(),
      );
      if (existing < 0) {
        _answers.add(answer);
      } else {
        _answers[existing] = answer;
      }
    }
    try {
      await widget.api.patch(
        '/api/attempts/${widget.attempt['attemptId']}/answer',
        token: widget.token,
        body: {
          'questionId': answer['questionId'],
          'selectedIndex': answer['selectedIndex'],
          'status': answer['status'],
        },
      );
    } on ApiException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Could not save your answer: ${error.message}'),
          ),
        );
      }
    }
    if (mounted) setState(() {});
  }

  void _markVisited(int index) {
    final answer = _answerAt(index);
    if (answer['status'] == 'not_visited') {
      _saveAnswer(index, status: 'unanswered');
    }
  }

  Future<void> _submit() async {
    if (_submitting) return;
    setState(() => _submitting = true);
    _timer?.cancel();
    try {
      await widget.api.post(
        '/api/attempts/${widget.attempt['attemptId']}/submit',
        token: widget.token,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Test submitted successfully.')),
      );
      await Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => ResultScreen(
            api: widget.api,
            token: widget.token,
            attemptId: widget.attempt['attemptId'].toString(),
            onDashboard: widget.onDashboard,
            onGeneratePractice: widget.onGeneratePractice,
          ),
        ),
      );
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() => _submitting = false);
      _timer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted || _remainingSeconds <= 0) return;
        setState(() => _remainingSeconds--);
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not submit the test: ${error.message}')),
      );
    }
  }

  Future<void> _confirmSubmit() async {
    final answers = List.generate(
      _questions.length,
      (index) => _answerAt(index),
    );
    final answered = answers
        .where((answer) => answer['selectedIndex'] != null)
        .length;
    final markedForReview = answers
        .where((answer) => answer['status'] == 'marked_for_review')
        .length;
    final confirmed = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => SubmitConfirmationScreen(
          totalQuestions: _questions.length,
          answeredQuestions: answered,
          unansweredQuestions: _questions.length - answered,
          markedForReviewQuestions: markedForReview,
        ),
      ),
    );
    if (confirmed == true) await _submit();
  }

  String get _timeLabel {
    final minutes = (_remainingSeconds ~/ 60).toString().padLeft(2, '0');
    final seconds = (_remainingSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    if (_questions.isEmpty) {
      return const Scaffold(
        body: Center(child: Text('This test does not contain any questions.')),
      );
    }
    final question = _questions[_currentIndex];
    final answer = _answerAt(_currentIndex);
    final selected = (answer['selectedIndex'] as num?)?.toInt();
    return Scaffold(
      backgroundColor: _canvas,
      appBar: AppBar(
        backgroundColor: _surface,
        titleSpacing: 18,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.attempt['testTitle']?.toString() ?? 'Assessment',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: _ink,
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
            ),
            Text(
              widget.attempt['subject']?.toString() ?? '',
              style: const TextStyle(color: _muted, fontSize: 11),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: _submitting ? null : _confirmSubmit,
            child: const Text('Submit test'),
          ),
          Container(
            margin: const EdgeInsets.only(right: 15),
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
            decoration: BoxDecoration(
              color: _remainingSeconds < 300
                  ? const Color(0xFF3B2423)
                  : _surfaceRaised,
              borderRadius: BorderRadius.circular(11),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.timer_outlined,
                  size: 17,
                  color: _remainingSeconds < 300
                      ? const Color(0xFFC44C3D)
                      : _teal,
                ),
                const SizedBox(width: 6),
                Text(
                  _timeLabel,
                  style: TextStyle(
                    color: _remainingSeconds < 300
                        ? const Color(0xFFC44C3D)
                        : _teal,
                    fontWeight: FontWeight.w800,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            LinearProgressIndicator(
              value: (_currentIndex + 1) / _questions.length,
              minHeight: 3,
              backgroundColor: _line,
              color: _teal,
            ),
            Expanded(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 850),
                  child: ListView(
                    padding: const EdgeInsets.all(22),
                    children: [
                      Row(
                        children: [
                          Text(
                            'QUESTION ${_currentIndex + 1} OF ${_questions.length}',
                            style: const TextStyle(
                              color: _muted,
                              fontSize: 11,
                              letterSpacing: 1,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const Spacer(),
                          TextButton.icon(
                            onPressed: () => _saveAnswer(
                              _currentIndex,
                              status: answer['status'] == 'marked_for_review'
                                  ? (selected == null
                                        ? 'unanswered'
                                        : 'answered')
                                  : 'marked_for_review',
                            ),
                            icon: Icon(
                              answer['status'] == 'marked_for_review'
                                  ? Icons.bookmark
                                  : Icons.bookmark_border,
                              size: 18,
                            ),
                            label: Text(
                              answer['status'] == 'marked_for_review'
                                  ? 'Marked'
                                  : 'Mark for review',
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.all(23),
                        decoration: _cardDecoration(),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if ((question['topic']?.toString() ?? '')
                                .isNotEmpty)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: _surfaceRaised,
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  question['topic'].toString(),
                                  style: const TextStyle(
                                    color: _teal,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            const SizedBox(height: 18),
                            Text(
                              question['questionText']?.toString() ?? '',
                              style: const TextStyle(
                                color: _ink,
                                fontSize: 19,
                                height: 1.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 21),
                            ...List.generate(
                              (question['options'] as List?)?.length ?? 0,
                              (optionIndex) {
                                final options = question['options'] as List;
                                final isSelected = selected == optionIndex;
                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 10),
                                  child: InkWell(
                                    borderRadius: BorderRadius.circular(13),
                                    onTap: () => _saveAnswer(
                                      _currentIndex,
                                      selectedIndex: optionIndex,
                                      status: 'answered',
                                    ),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 14,
                                        vertical: 14,
                                      ),
                                      decoration: BoxDecoration(
                                        color: isSelected
                                            ? const Color(0xFF38352C)
                                            : _surfaceRaised,
                                        borderRadius: BorderRadius.circular(13),
                                        border: Border.all(
                                          color: isSelected ? _teal : _line,
                                          width: isSelected ? 1.5 : 1,
                                        ),
                                      ),
                                      child: Row(
                                        children: [
                                          Container(
                                            width: 27,
                                            height: 27,
                                            alignment: Alignment.center,
                                            decoration: BoxDecoration(
                                              shape: BoxShape.circle,
                                              color: isSelected
                                                  ? _teal
                                                  : _surface,
                                              border: Border.all(
                                                color: isSelected
                                                    ? _teal
                                                    : const Color(0xFFDCE3E9),
                                              ),
                                            ),
                                            child: Text(
                                              String.fromCharCode(
                                                65 + optionIndex,
                                              ),
                                              style: TextStyle(
                                                color: isSelected
                                                    ? _canvas
                                                    : _muted,
                                                fontWeight: FontWeight.w700,
                                                fontSize: 11,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 12),
                                          Expanded(
                                            child: Text(
                                              options[optionIndex].toString(),
                                              style: TextStyle(
                                                color: _ink,
                                                fontSize: 13,
                                                fontWeight: isSelected
                                                    ? FontWeight.w600
                                                    : FontWeight.w500,
                                              ),
                                            ),
                                          ),
                                          if (isSelected)
                                            const Icon(
                                              Icons.check_circle,
                                              color: _teal,
                                              size: 19,
                                            ),
                                        ],
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                            if (selected != null)
                              Align(
                                alignment: Alignment.centerRight,
                                child: TextButton(
                                  onPressed: () => _saveAnswer(
                                    _currentIndex,
                                    status: 'unanswered',
                                    clearAnswer: true,
                                  ),
                                  child: const Text('Clear answer'),
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                      _QuestionNavigator(
                        questions: _questions,
                        answers: _answers,
                        currentIndex: _currentIndex,
                        onSelect: (index) {
                          setState(() => _currentIndex = index);
                          _markVisited(index);
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
              decoration: const BoxDecoration(
                color: _surface,
                border: Border(top: BorderSide(color: _line)),
              ),
              child: Row(
                children: [
                  OutlinedButton.icon(
                    onPressed: _currentIndex == 0
                        ? null
                        : () {
                            setState(() => _currentIndex--);
                            _markVisited(_currentIndex);
                          },
                    icon: const Icon(Icons.arrow_back, size: 17),
                    label: const Text('Previous'),
                  ),
                  const Spacer(),
                  if (_currentIndex < _questions.length - 1)
                    FilledButton.icon(
                      onPressed: () {
                        setState(() => _currentIndex++);
                        _markVisited(_currentIndex);
                      },
                      icon: const Icon(Icons.arrow_forward, size: 17),
                      label: const Text('Next question'),
                      iconAlignment: IconAlignment.end,
                    )
                  else
                    FilledButton(
                      onPressed: _submitting ? null : _confirmSubmit,
                      child: Text(_submitting ? 'Submitting…' : 'Finish test'),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuestionNavigator extends StatelessWidget {
  const _QuestionNavigator({
    required this.questions,
    required this.answers,
    required this.currentIndex,
    required this.onSelect,
  });

  final List<Map<String, dynamic>> questions;
  final List<Map<String, dynamic>> answers;
  final int currentIndex;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    Map<String, dynamic> answerFor(int index) {
      return answers.firstWhere(
        (answer) =>
            answer['questionId'].toString() ==
            questions[index]['_id'].toString(),
        orElse: () => <String, dynamic>{},
      );
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'QUESTION MAP',
            style: TextStyle(
              color: _muted,
              fontSize: 10,
              letterSpacing: 1,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: List.generate(questions.length, (index) {
              final answer = answerFor(index);
              final answered = answer['selectedIndex'] != null;
              final marked = answer['status'] == 'marked_for_review';
              final selected = index == currentIndex;
              final background = selected
                  ? _teal
                  : marked
                  ? const Color(0xFF383128)
                  : answered
                  ? const Color(0xFF26352D)
                  : _surfaceRaised;
              final foreground = selected
                  ? _canvas
                  : marked
                  ? const Color(0xFFFFC078)
                  : answered
                  ? const Color(0xFF8FD3AC)
                  : _muted;
              return InkWell(
                onTap: () => onSelect(index),
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  width: 39,
                  height: 37,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: background,
                    borderRadius: BorderRadius.circular(10),
                    border: selected
                        ? null
                        : Border.all(color: Colors.transparent),
                  ),
                  child: Text(
                    '${index + 1}',
                    style: TextStyle(
                      color: foreground,
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: 12),
          const Wrap(
            spacing: 13,
            runSpacing: 6,
            children: [
              _Legend(color: Color(0xFF8DC9A4), label: 'Answered'),
              _Legend(color: Color(0xFFE4B76E), label: 'Review'),
              _Legend(color: Color(0xFFA6A19D), label: 'Not answered'),
            ],
          ),
        ],
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text(label, style: const TextStyle(color: _muted, fontSize: 10)),
      ],
    );
  }
}
