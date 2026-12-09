part of 'main.dart';

class TestsScreen extends StatefulWidget {
  const TestsScreen({
    required this.api,
    required this.token,
    required this.onOpenTest,
    required this.onOpenResult,
    super.key,
  });

  final Api api;
  final String token;
  final ValueChanged<Map<String, dynamic>> onOpenTest;
  final ValueChanged<String> onOpenResult;

  @override
  State<TestsScreen> createState() => _TestsScreenState();
}

class _TestsScreenState extends State<TestsScreen> {
  final _searchController = TextEditingController();
  List<Map<String, dynamic>> _tests = [];
  List<String> _subjects = [];
  String _subject = 'All';
  String _sort = 'date';
  String _status = 'All';
  bool _loading = true;
  String? _error;
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final query = <String, String>{};
      if (_status != 'All') query['status'] = _status;
      if (_subject != 'All') query['subject'] = _subject;
      query['sort'] = _sort;
      if (_searchController.text.trim().isNotEmpty) {
        query['search'] = _searchController.text.trim();
      }
      _tests = _maps(
        await widget.api.get('/api/tests', token: widget.token, query: query),
      );
      if (_subjects.isEmpty) {
        _subjects =
            _tests
                .map((test) => test['subject']?.toString() ?? '')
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
    return _PageScroll(
      children: [
        const _PageHeading(
          eyebrow: 'YOUR NEXT CHALLENGE',
          title: 'Explore tests',
          subtitle: 'Find an assessment that fits your study plan.',
        ),
        const SizedBox(height: 22),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _searchController,
                onChanged: (_) {
                  _debounce?.cancel();
                  _debounce = Timer(const Duration(milliseconds: 350), _load);
                },
                onSubmitted: (_) => _load(),
                decoration: InputDecoration(
                  hintText: 'Search tests or subjects',
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: _searchController.text.isEmpty
                      ? null
                      : IconButton(
                          onPressed: () {
                            _searchController.clear();
                            _load();
                          },
                          icon: const Icon(Icons.close),
                        ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Wrap(
          spacing: 12,
          runSpacing: 10,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            DropdownButton<String>(
              value: _subject,
              hint: const Text('Subject'),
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
                DropdownMenuItem(value: 'date', child: Text('Sort by date')),
                DropdownMenuItem(
                  value: 'duration',
                  child: Text('Sort by duration'),
                ),
              ],
              onChanged: (value) {
                if (value == null) return;
                setState(() => _sort = value);
                _load();
              },
            ),
            ...['All', 'active', 'upcoming', 'completed'].map(
              (status) => ChoiceChip(
                label: Text(status == 'All' ? 'All tests' : _titleCase(status)),
                selected: _status == status,
                onSelected: (_) {
                  setState(() => _status = status);
                  _load();
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        if (_loading)
          const _LoadingView()
        else if (_error != null)
          _PageError(message: _error!, onRetry: _load)
        else if (_tests.isEmpty)
          const _EmptyCard(
            icon: Icons.search_off_rounded,
            title: 'No tests found',
            message: 'Try a different search or check back later.',
          )
        else
          ..._tests.map(
            (test) => Padding(
              padding: const EdgeInsets.only(bottom: 13),
              child: _TestCard(
                test: test,
                onOpen: test['status'] == 'active'
                    ? () => widget.onOpenTest(test)
                    : null,
                onViewResult: widget.onOpenResult,
                resultAttemptId: test['completedAttemptId']?.toString(),
              ),
            ),
          ),
      ],
    );
  }
}

class _TestCard extends StatelessWidget {
  const _TestCard({
    required this.test,
    required this.onOpen,
    this.onViewResult,
    this.resultAttemptId,
  });

  final Map<String, dynamic> test;
  final VoidCallback? onOpen;
  final ValueChanged<String>? onViewResult;
  final String? resultAttemptId;

  @override
  Widget build(BuildContext context) {
    final subject = test['subject']?.toString() ?? 'General';
    final status = test['status']?.toString() ?? 'active';
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _SubjectIcon(subject: subject),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      test['title']?.toString() ?? 'Assessment',
                      style: const TextStyle(
                        color: _ink,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '$subject  ·  ${test['questionCount'] ?? 0} questions',
                      style: const TextStyle(color: _muted, fontSize: 12),
                    ),
                  ],
                ),
              ),
              _StatusBadge(status: status),
            ],
          ),
          if ((test['description']?.toString() ?? '').isNotEmpty) ...[
            const SizedBox(height: 13),
            Text(
              test['description'].toString(),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: _muted, fontSize: 12, height: 1.5),
            ),
          ],
          const SizedBox(height: 15),
          Wrap(
            spacing: 18,
            runSpacing: 8,
            children: [
              _MetaItem(
                icon: Icons.schedule_rounded,
                text: '${test['durationMinutes'] ?? 0} min',
              ),
              _MetaItem(
                icon: Icons.stars_outlined,
                text: '${test['totalMarks'] ?? 0} marks',
              ),
              if (status == 'upcoming')
                _MetaItem(
                  icon: Icons.calendar_today_outlined,
                  text: _shortDate(test['startTime']),
                ),
            ],
          ),
          if (resultAttemptId != null && onViewResult != null) ...[
            const SizedBox(height: 15),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () => onViewResult!(resultAttemptId!),
                icon: const Icon(Icons.visibility_outlined, size: 18),
                label: const Text('View result'),
              ),
            ),
          ] else if (onOpen != null) ...[
            const SizedBox(height: 15),
            SizedBox(
              width: double.infinity,
              child: FilledButton.tonalIcon(
                onPressed: onOpen,
                icon: const Icon(Icons.play_arrow_rounded, size: 19),
                label: const Text('View instructions & start'),
                style: FilledButton.styleFrom(
                  alignment: Alignment.center,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(11),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _SubjectIcon extends StatelessWidget {
  const _SubjectIcon({required this.subject});

  final String subject;

  @override
  Widget build(BuildContext context) {
    final computer = subject.toLowerCase().contains('computer');
    final color = computer ? const Color(0xFF5C7CC5) : const Color(0xFFB1793D);
    return Container(
      width: 42,
      height: 42,
      decoration: BoxDecoration(
        color: _surfaceRaised,
        borderRadius: BorderRadius.circular(13),
      ),
      child: Icon(
        computer ? Icons.code_rounded : Icons.functions_rounded,
        color: color,
        size: 21,
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final active = status == 'active';
    final color = active ? const Color(0xFF8FD3AC) : const Color(0xFFFFC078);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: active ? const Color(0xFF26352D) : const Color(0xFF383128),
        borderRadius: BorderRadius.circular(30),
      ),
      child: Text(
        _titleCase(status),
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

String _titleCase(String text) =>
    text.isEmpty ? text : '${text[0].toUpperCase()}${text.substring(1)}';

class _MetaItem extends StatelessWidget {
  const _MetaItem({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 15, color: _muted),
        const SizedBox(width: 5),
        Text(text, style: const TextStyle(color: _muted, fontSize: 11)),
      ],
    );
  }
}
