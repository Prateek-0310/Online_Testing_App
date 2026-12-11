part of 'main.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({
    required this.api,
    required this.token,
    required this.user,
    required this.onExplore,
    required this.onOpenResults,
    required this.onOpenStudy,
    required this.onOpenTest,
    super.key,
  });

  final Api api;
  final String token;
  final Map<String, dynamic> user;
  final VoidCallback onExplore;
  final VoidCallback onOpenResults;
  final VoidCallback onOpenStudy;
  final ValueChanged<Map<String, dynamic>> onOpenTest;

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  Map<String, dynamic> _dashboard = {};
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
      _dashboard = _map(
        await widget.api.get('/api/tests/dashboard', token: widget.token),
      );
    } on ApiException catch (error) {
      _error = error.message;
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const _LoadingView();
    if (_error != null) {
      return _PageError(message: _error!, onRetry: _load);
    }
    final overview = _map(_dashboard['overview']);
    final active = _maps(_dashboard['activeTests']);
    final upcoming = _maps(_dashboard['upcomingTests']);
    final name = widget.user['name']?.toString() ?? 'Student';
    return _PageScroll(
      children: [
        _PageHeading(
          eyebrow: '${_todayLabel()}, LET’S MAKE IT COUNT',
          title: 'Good to see you, ${_firstName(name)}',
          subtitle: 'A little progress today goes a long way.',
          trailing: OutlinedButton.icon(
            onPressed: widget.onExplore,
            icon: const Icon(Icons.arrow_forward, size: 17),
            label: const Text('Explore tests'),
          ),
        ),
        const SizedBox(height: 25),
        _WelcomeBanner(
          name: _firstName(name),
          completed: overview['testsCompleted'] ?? 0,
          total: overview['totalTestsAvailable'] ?? 0,
          onExplore: widget.onExplore,
        ),
        const SizedBox(height: 27),
        const _SectionHeading(
          title: 'Stats overview',
          subtitle: 'Your progress at a glance',
        ),
        const SizedBox(height: 14),
        LayoutBuilder(
          builder: (context, constraints) {
            final columns = constraints.maxWidth > 870
                ? 4
                : constraints.maxWidth >= 340
                ? 2
                : 1;
            final metrics = [
              _Metric(
                label: 'Tests available',
                value: '${overview['totalTestsAvailable'] ?? 0}',
                icon: Icons.assignment_outlined,
                tint: _surfaceRaised,
                iconColor: const Color(0xFF9BB7FF),
              ),
              _Metric(
                label: 'Tests attempted',
                value: '${overview['testsAttempted'] ?? 0}',
                icon: Icons.edit_note_rounded,
                tint: _surfaceRaised,
                iconColor: const Color(0xFFFFC078),
              ),
              _Metric(
                label: 'Tests completed',
                value: '${overview['testsCompleted'] ?? 0}',
                icon: Icons.task_alt_rounded,
                tint: _surfaceRaised,
                iconColor: const Color(0xFF8FD3AC),
              ),
              _Metric(
                label: 'Average score',
                value: '${overview['averageScore'] ?? 0}%',
                icon: Icons.trending_up_rounded,
                tint: _surfaceRaised,
                iconColor: const Color(0xFFC2A5FF),
              ),
            ];
            return GridView.count(
              crossAxisCount: columns,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisSpacing: 14,
              mainAxisSpacing: 14,
              childAspectRatio: columns == 1
                  ? 3.2
                  : columns == 2
                  ? 1.4
                  : 1.8,
              children: metrics,
            );
          },
        ),
        const SizedBox(height: 31),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            OutlinedButton.icon(
              onPressed: widget.onExplore,
              icon: const Icon(Icons.assignment_outlined, size: 18),
              label: const Text('Available tests'),
            ),
            OutlinedButton.icon(
              onPressed: widget.onOpenResults,
              icon: const Icon(Icons.insights_outlined, size: 18),
              label: const Text('Previous results'),
            ),
            OutlinedButton.icon(
              onPressed: widget.onOpenStudy,
              icon: const Icon(Icons.menu_book_outlined, size: 18),
              label: const Text('Study & practice'),
            ),
          ],
        ),
        const SizedBox(height: 27),
        _SectionHeading(
          title: 'Ready when you are',
          subtitle: 'Active assessments you can start now',
          onAction: widget.onExplore,
          actionText: 'See all tests',
        ),
        const SizedBox(height: 14),
        if (active.isEmpty)
          const _EmptyCard(
            icon: Icons.event_available_outlined,
            title: 'No active tests right now',
            message:
                'Explore your study library while you wait for the next one.',
          )
        else
          ...active
              .take(3)
              .map(
                (test) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _TestCard(
                    test: test,
                    onOpen: () => widget.onOpenTest(test),
                  ),
                ),
              ),
        if (upcoming.isNotEmpty) ...[
          const SizedBox(height: 20),
          _SectionHeading(
            title: 'Coming up',
            subtitle: 'A quick look at what’s next',
            onAction: widget.onExplore,
            actionText: 'View schedule',
          ),
          const SizedBox(height: 14),
          ...upcoming
              .take(2)
              .map(
                (test) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _TestCard(test: test, onOpen: null),
                ),
              ),
        ],
      ],
    );
  }
}

class _WelcomeBanner extends StatelessWidget {
  const _WelcomeBanner({
    required this.name,
    required this.completed,
    required this.total,
    required this.onExplore,
  });

  final String name;
  final dynamic completed;
  final dynamic total;
  final VoidCallback onExplore;

  @override
  Widget build(BuildContext context) {
    final completedCount = int.tryParse(completed.toString()) ?? 0;
    final totalCount = int.tryParse(total.toString()) ?? 0;
    final progress = totalCount > 0
        ? (completedCount / totalCount).clamp(0.0, 1.0).toDouble()
        : 0.0;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: _teal.withValues(alpha: .12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(Icons.bolt_rounded, color: _teal, size: 24),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'TODAY’S CHALLENGE',
                      style: Theme.of(
                        context,
                      ).textTheme.titleMedium?.copyWith(letterSpacing: .5),
                    ),
                    Text(
                      'Welcome back, $name',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              Text(
                '$completedCount / $totalCount',
                style: const TextStyle(
                  color: _teal,
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
          const SizedBox(height: 19),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'TESTS COMPLETED',
                style: TextStyle(
                  color: _muted,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: .7,
                ),
              ),
              Text(
                '${(progress * 100).round()}%',
                style: const TextStyle(
                  color: _ink,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 9),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 8,
              backgroundColor: _surfaceRaised,
              color: _teal,
            ),
          ),
          const SizedBox(height: 18),
          FilledButton.icon(
            onPressed: onExplore,
            icon: const Icon(Icons.arrow_forward_rounded, size: 18),
            label: const Text('FIND YOUR NEXT TEST'),
          ),
        ],
      ),
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric({
    required this.label,
    required this.value,
    required this.icon,
    required this.tint,
    required this.iconColor,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color tint;
  final Color iconColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(17),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  label.toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: _muted,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    letterSpacing: .4,
                  ),
                ),
              ),
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: tint,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(icon, size: 18, color: iconColor),
              ),
            ],
          ),
          Text(
            value,
            style: const TextStyle(
              color: _ink,
              fontSize: 25,
              fontWeight: FontWeight.w800,
              letterSpacing: -.8,
            ),
          ),
        ],
      ),
    );
  }
}
