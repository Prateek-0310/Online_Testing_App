part of 'main.dart';

enum _InstructionAction { start, dashboard }

class TestInstructionsScreen extends StatefulWidget {
  const TestInstructionsScreen({required this.test, super.key});

  final Map<String, dynamic> test;

  @override
  State<TestInstructionsScreen> createState() => _TestInstructionsScreenState();
}

class _TestInstructionsScreenState extends State<TestInstructionsScreen> {
  bool _confirmed = false;

  @override
  Widget build(BuildContext context) {
    final test = widget.test;
    return Scaffold(
      backgroundColor: _canvas,
      appBar: AppBar(
        backgroundColor: _surface,
        title: const Text('Test instructions'),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: _PageScroll(
            children: [
              _PageHeading(
                eyebrow: 'BEFORE YOU BEGIN',
                title: test['title']?.toString() ?? 'Test instructions',
                subtitle:
                    test['subject']?.toString() ?? 'Review the details below.',
              ),
              const SizedBox(height: 22),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: _cardDecoration(),
                child: Wrap(
                  spacing: 24,
                  runSpacing: 14,
                  children: [
                    _InstructionRow(
                      icon: Icons.help_outline,
                      text: '${test['questionCount'] ?? 0} questions',
                    ),
                    _InstructionRow(
                      icon: Icons.schedule_outlined,
                      text: '${test['durationMinutes'] ?? 0} minutes',
                    ),
                    _InstructionRow(
                      icon: Icons.stars_outlined,
                      text: '${test['totalMarks'] ?? 0} total marks',
                    ),
                    _InstructionRow(
                      icon: Icons.remove_circle_outline,
                      text:
                          '${test['negativeMarks'] ?? 0} marks deducted per incorrect answer',
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 17),
              if ((test['description']?.toString() ?? '').isNotEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(18),
                  decoration: _cardDecoration(),
                  child: Text(
                    test['description'].toString(),
                    style: const TextStyle(color: _muted, height: 1.6),
                  ),
                ),
              const SizedBox(height: 17),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: _cardDecoration(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Instructions and rules',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 12),
                    const _InstructionBullet(
                      text:
                          'Read each question and select one appropriate answer.',
                    ),
                    const _InstructionBullet(
                      text:
                          'Use the question navigator to review unanswered or marked questions.',
                    ),
                    const _InstructionBullet(
                      text: 'Your answers are saved as you go.',
                    ),
                    const _InstructionBullet(
                      text:
                          'Submit before the timer expires; the test submits automatically when time runs out.',
                    ),
                    const SizedBox(height: 12),
                    Text(
                      '${test['marksPerQuestion'] ?? 1} marks per question. '
                      'Incorrect answers deduct ${test['negativeMarks'] ?? 0} marks.',
                      style: const TextStyle(color: _muted, fontSize: 12),
                    ),
                    if (test['startTime'] != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        'Starts: ${_shortDate(test['startTime'])}',
                        style: const TextStyle(color: _muted, fontSize: 12),
                      ),
                    ],
                    if (test['endTime'] != null) ...[
                      const SizedBox(height: 5),
                      Text(
                        'Ends: ${_shortDate(test['endTime'])}',
                        style: const TextStyle(color: _muted, fontSize: 12),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 12),
              CheckboxListTile(
                value: _confirmed,
                onChanged: (value) =>
                    setState(() => _confirmed = value ?? false),
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                title: const Text(
                  'I have read and understood the instructions.',
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 12,
                runSpacing: 10,
                children: [
                  OutlinedButton.icon(
                    onPressed: () =>
                        Navigator.pop(context, _InstructionAction.dashboard),
                    icon: const Icon(Icons.home_outlined),
                    label: const Text('Back to dashboard'),
                  ),
                  FilledButton.icon(
                    onPressed: _confirmed
                        ? () => Navigator.pop(context, _InstructionAction.start)
                        : null,
                    icon: const Icon(Icons.play_arrow_rounded),
                    label: const Text('Start test'),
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

class _InstructionBullet extends StatelessWidget {
  const _InstructionBullet({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.check_circle_outline, size: 17, color: _teal),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(color: _ink, fontSize: 13, height: 1.5),
            ),
          ),
        ],
      ),
    );
  }
}

class _InstructionRow extends StatelessWidget {
  const _InstructionRow({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 17, color: _teal),
        const SizedBox(width: 10),
        Expanded(
          child: Text(text, style: const TextStyle(color: _ink, fontSize: 13)),
        ),
      ],
    );
  }
}
