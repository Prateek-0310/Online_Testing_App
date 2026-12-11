part of 'main.dart';

class ResultsScreen extends StatefulWidget {
  const ResultsScreen({
    required this.api,
    required this.token,
    required this.onDashboard,
    required this.onGeneratePractice,
    super.key,
  });

  final Api api;
  final String token;
  final VoidCallback onDashboard;
  final Future<void> Function() onGeneratePractice;

  @override
  State<ResultsScreen> createState() => _ResultsScreenState();
}

class _ResultsScreenState extends State<ResultsScreen> {
  List<Map<String, dynamic>> _results = [];
  List<String> _subjects = [];
  String _subject = 'All';
  String _sort = 'latest';
  DateTime? _dateFilter;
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
      final query = <String, String>{'sort': _sort};
      if (_subject != 'All') query['subject'] = _subject;
      _results = _maps(
        await widget.api.get(
          '/api/attempts/history/all',
          token: widget.token,
          query: query,
        ),
      );
      if (_subjects.isEmpty) {
        _subjects =
            _results
                .map((result) => result['subject']?.toString() ?? '')
                .where((subject) => subject.isNotEmpty)
                .toSet()
                .toList()
              ..sort();
      }
    } on ApiException catch (error) {
      _error = error.message;
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final visibleResults = _results.where((result) {
      if (_dateFilter == null) return true;
      final date = DateTime.tryParse(
        result['attemptDate']?.toString() ?? '',
      )?.toLocal();
      return date != null &&
          date.year == _dateFilter!.year &&
          date.month == _dateFilter!.month &&
          date.day == _dateFilter!.day;
    }).toList();
    return _PageScroll(
      children: [
        const _PageHeading(
          eyebrow: 'YOUR PERSONAL SCOREBOARD',
          title: 'My results',
          subtitle: 'Every attempt is a step towards your next breakthrough.',
        ),
        const SizedBox(height: 22),
        Wrap(
          spacing: 12,
          runSpacing: 10,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            DropdownButton<String>(
              value: _subject,
              items: [
                const DropdownMenuItem(
                  value: 'All',
                  child: Text('All subjects'),
                ),
                ..._subjects.map(
                  (subject) =>
                      DropdownMenuItem(value: subject, child: Text(subject)),
                ),
              ],
              onChanged: (value) {
                if (value == null) return;
                setState(() => _subject = value);
                _load();
              },
            ),
            DropdownButton<String>(
              value: _sort,
              items: const [
                DropdownMenuItem(
                  value: 'latest',
                  child: Text('Latest attempt'),
                ),
                DropdownMenuItem(
                  value: 'highest',
                  child: Text('Highest score'),
                ),
              ],
              onChanged: (value) {
                if (value == null) return;
                setState(() => _sort = value);
                _load();
              },
            ),
            OutlinedButton.icon(
              onPressed: () async {
                final selected = await showDatePicker(
                  context: context,
                  initialDate: _dateFilter ?? DateTime.now(),
                  firstDate: DateTime(2000),
                  lastDate: DateTime.now(),
                );
                if (selected != null) {
                  setState(() => _dateFilter = selected);
                }
              },
              icon: const Icon(Icons.calendar_today_outlined, size: 17),
              label: Text(
                _dateFilter == null
                    ? 'Filter by date'
                    : _shortDate(_dateFilter),
              ),
            ),
            if (_dateFilter != null)
              TextButton(
                onPressed: () => setState(() => _dateFilter = null),
                child: const Text('Clear date'),
              ),
          ],
        ),
        const SizedBox(height: 18),
        if (_loading)
          const _LoadingView()
        else if (_error != null)
          _PageError(message: _error!, onRetry: _load)
        else if (visibleResults.isEmpty)
          const _EmptyCard(
            icon: Icons.insights_outlined,
            title: 'Your story starts here',
            message:
                'No results match these filters. Complete a test or adjust your filters.',
          )
        else
          ...visibleResults.map(
            (result) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _ResultCard(
                result: result,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => ResultScreen(
                      api: widget.api,
                      token: widget.token,
                      attemptId: result['attemptId'].toString(),
                      onDashboard: widget.onDashboard,
                      onGeneratePractice: widget.onGeneratePractice,
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _ResultCard extends StatelessWidget {
  const _ResultCard({required this.result, required this.onTap});

  final Map<String, dynamic> result;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final percentage = (result['percentage'] as num?)?.toDouble() ?? 0;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(17),
      child: Container(
        padding: const EdgeInsets.all(17),
        decoration: _cardDecoration(),
        child: Row(
          children: [
            SizedBox(
              width: 52,
              height: 52,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  CircularProgressIndicator(
                    value: (percentage / 100).clamp(0, 1),
                    strokeWidth: 4,
                    backgroundColor: _line,
                    color: _teal,
                  ),
                  Center(
                    child: Text(
                      '${percentage.toStringAsFixed(0)}%',
                      style: const TextStyle(
                        color: _ink,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 15),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    result['testName']?.toString() ?? 'Test result',
                    style: const TextStyle(
                      color: _ink,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    '${result['subject'] ?? 'General'}  ·  ${_shortDate(result['attemptDate'])}',
                    style: const TextStyle(color: _muted, fontSize: 11),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    '${result['score'] ?? 0} / ${result['totalMarks'] ?? 0} marks',
                    style: const TextStyle(
                      color: _teal,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (result['isPractice'] == true) ...[
                    const SizedBox(height: 5),
                    const Text(
                      'Self-practice',
                      style: TextStyle(
                        color: _teal,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: _muted),
          ],
        ),
      ),
    );
  }
}
