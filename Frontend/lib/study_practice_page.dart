part of 'main.dart';

class StudyScreen extends StatefulWidget {
  const StudyScreen({
    required this.api,
    required this.token,
    required this.onGeneratePractice,
    super.key,
  });

  final Api api;
  final String token;
  final Future<void> Function(List<Map<String, dynamic>> materials)
  onGeneratePractice;

  @override
  State<StudyScreen> createState() => _StudyScreenState();
}

class _StudyScreenState extends State<StudyScreen> {
  final _searchController = TextEditingController();
  List<Map<String, dynamic>> _materials = [];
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
    _searchController.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final query = _searchController.text.trim();
      _materials = _maps(
        await widget.api.get(
          '/api/tests/study-materials',
          token: widget.token,
          query: query.isEmpty ? null : {'search': query},
        ),
      );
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
          eyebrow: 'A LITTLE KNOWLEDGE, OFTEN',
          title: 'Study library',
          subtitle: 'Review key ideas from your test subjects.',
        ),
        const SizedBox(height: 22),
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: _loading || _error != null
                ? null
                : () => widget.onGeneratePractice(_materials),
            icon: const Icon(Icons.auto_awesome_outlined),
            label: const Text('Generate a practice test'),
          ),
        ),
        const SizedBox(height: 20),
        TextField(
          controller: _searchController,
          onChanged: (_) {
            _debounce?.cancel();
            _debounce = Timer(const Duration(milliseconds: 350), _load);
          },
          onSubmitted: (_) => _load(),
          decoration: const InputDecoration(
            hintText: 'Search subjects, chapters, or topics',
            prefixIcon: Icon(Icons.search_rounded),
          ),
        ),
        const SizedBox(height: 20),
        if (_loading)
          const _LoadingView()
        else if (_error != null)
          _PageError(message: _error!, onRetry: _load)
        else if (_materials.isEmpty)
          const _EmptyCard(
            icon: Icons.menu_book_outlined,
            title: 'Your library is taking a breather',
            message: 'Study summaries will appear here when available.',
          )
        else
          ..._materials.map(
            (material) => Padding(
              padding: const EdgeInsets.only(bottom: 13),
              child: _StudyCard(material: material),
            ),
          ),
      ],
    );
  }
}

class PracticeSetupScreen extends StatefulWidget {
  const PracticeSetupScreen({
    required this.api,
    required this.token,
    required this.materials,
    super.key,
  });

  final Api api;
  final String token;
  final List<Map<String, dynamic>> materials;

  @override
  State<PracticeSetupScreen> createState() => _PracticeSetupScreenState();
}

class _PracticeSetupScreenState extends State<PracticeSetupScreen> {
  String _subject = '';
  String _chapter = '';
  final Set<String> _topics = {};
  int _questionCount = 10;
  int _duration = 15;
  bool _generating = false;
  String? _error;

  List<String> get _subjects =>
      widget.materials
          .map((material) => material['subject']?.toString() ?? '')
          .where((subject) => subject.isNotEmpty)
          .toSet()
          .toList()
        ..sort();

  List<Map<String, dynamic>> get _subjectMaterials => widget.materials
      .where(
        (material) =>
            _subject.isEmpty || material['subject']?.toString() == _subject,
      )
      .toList();

  List<String> get _chapters =>
      _subjectMaterials
          .map((material) => material['chapter']?.toString() ?? '')
          .where((chapter) => chapter.isNotEmpty)
          .toSet()
          .toList()
        ..sort();

  List<String> get _availableTopics =>
      _subjectMaterials
          .where(
            (material) =>
                _chapter.isEmpty || material['chapter']?.toString() == _chapter,
          )
          .map((material) => material['topic']?.toString() ?? '')
          .where((topic) => topic.isNotEmpty)
          .toSet()
          .toList()
        ..sort();

  Future<void> _generate() async {
    if (_topics.isEmpty) {
      setState(() => _error = 'Select at least one topic to generate a test.');
      return;
    }
    setState(() {
      _generating = true;
      _error = null;
    });
    try {
      final result = _map(
        await widget.api.post(
          '/api/tests/practice/generate',
          token: widget.token,
          body: {
            if (_subject.isNotEmpty) 'subject': _subject,
            'chapters': _chapter.isEmpty ? <String>[] : [_chapter],
            'topics': _topics.toList(),
            'count': _questionCount,
            'durationMinutes': _duration,
          },
        ),
      );
      if (!mounted) return;
      Navigator.pop<Map<String, dynamic>>(context, {
        '_id': result['testId'],
        'title': result['title'],
        'subject': _subject.isEmpty ? 'Mixed' : _subject,
        'durationMinutes': result['durationMinutes'],
        'questionCount': result['questionCount'],
        'status': 'active',
        'isPractice': true,
      });
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _generating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _canvas,
      appBar: AppBar(
        backgroundColor: _surface,
        title: const Text('Practice test setup'),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: _PageScroll(
            children: [
              const _PageHeading(
                eyebrow: 'LEARN BY DOING',
                title: 'Build a practice test',
                subtitle: 'Choose topics, then generate a custom MCQ set.',
              ),
              const SizedBox(height: 22),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: _cardDecoration(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    DropdownButtonFormField<String>(
                      initialValue: _subject,
                      decoration: const InputDecoration(labelText: 'Subject'),
                      items: [
                        const DropdownMenuItem(
                          value: '',
                          child: Text('Any subject'),
                        ),
                        ..._subjects.map(
                          (subject) => DropdownMenuItem(
                            value: subject,
                            child: Text(subject),
                          ),
                        ),
                      ],
                      onChanged: (value) => setState(() {
                        _subject = value ?? '';
                        _chapter = '';
                        _topics.clear();
                        _error = null;
                      }),
                    ),
                    const SizedBox(height: 14),
                    DropdownButtonFormField<String>(
                      initialValue: _chapter,
                      decoration: const InputDecoration(
                        labelText: 'Chapter (optional)',
                      ),
                      items: [
                        const DropdownMenuItem(
                          value: '',
                          child: Text('All chapters'),
                        ),
                        ..._chapters.map(
                          (chapter) => DropdownMenuItem(
                            value: chapter,
                            child: Text(chapter),
                          ),
                        ),
                      ],
                      onChanged: (value) => setState(() {
                        _chapter = value ?? '';
                        _topics.clear();
                        _error = null;
                      }),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'Topics',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    if (_availableTopics.isEmpty)
                      const _InlineMessage(
                        message: 'No topics are available for this selection.',
                      )
                    else
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        children: _availableTopics.map((topic) {
                          return FilterChip(
                            label: Text(topic),
                            selected: _topics.contains(topic),
                            onSelected: (selected) => setState(() {
                              if (selected) {
                                _topics.add(topic);
                              } else {
                                _topics.remove(topic);
                              }
                              _error = null;
                            }),
                          );
                        }).toList(),
                      ),
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Number of MCQs: $_questionCount',
                            style: const TextStyle(
                              color: _ink,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                    Slider(
                      value: _questionCount.toDouble(),
                      min: 10,
                      max: 15,
                      divisions: 5,
                      label: '$_questionCount',
                      onChanged: (value) =>
                          setState(() => _questionCount = value.round()),
                    ),
                    DropdownButtonFormField<int>(
                      initialValue: _duration,
                      decoration: const InputDecoration(
                        labelText: 'Time limit',
                      ),
                      items: const [10, 15, 20, 30, 45, 60]
                          .map(
                            (minutes) => DropdownMenuItem(
                              value: minutes,
                              child: Text('$minutes minutes'),
                            ),
                          )
                          .toList(),
                      onChanged: (value) {
                        if (value != null) setState(() => _duration = value);
                      },
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: 14),
                      _InlineMessage(message: _error!),
                    ],
                    const SizedBox(height: 18),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: _generating ? null : _generate,
                        icon: _generating
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: _canvas,
                                ),
                              )
                            : const Icon(Icons.auto_awesome_outlined),
                        label: Text(
                          _generating
                              ? 'Generating…'
                              : _error == null
                              ? 'Generate test'
                              : 'Retry generation',
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StudyCard extends StatelessWidget {
  const _StudyCard({required this.material});

  final Map<String, dynamic> material;

  @override
  Widget build(BuildContext context) {
    final subject = material['subject']?.toString() ?? 'Study notes';
    return Container(
      decoration: _cardDecoration(),
      child: ExpansionTile(
        tilePadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 7),
        childrenPadding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
        leading: _SubjectIcon(subject: subject),
        title: Text(
          subject,
          style: const TextStyle(
            color: _ink,
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
        ),
        subtitle: Text(
          [
            material['chapter']?.toString(),
            material['topic']?.toString(),
          ].where((part) => part != null && part.isNotEmpty).join(' · '),
          style: const TextStyle(color: _muted, fontSize: 12),
        ),
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              material['studySummary']?.toString().isNotEmpty == true
                  ? material['studySummary'].toString()
                  : 'No study summary is available yet.',
              style: const TextStyle(color: _ink, fontSize: 13, height: 1.7),
            ),
          ),
        ],
      ),
    );
  }
}
