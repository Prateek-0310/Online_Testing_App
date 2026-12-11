part of 'main.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({
    required this.api,
    required this.token,
    required this.user,
    required this.onSignOut,
    required this.onUserUpdated,
    super.key,
  });

  final Api api;
  final String token;
  final Map<String, dynamic> user;
  final Future<void> Function() onSignOut;
  final ValueChanged<Map<String, dynamic>> onUserUpdated;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late Map<String, dynamic> _profile;
  late final TextEditingController _nameController;
  bool _editing = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _profile = Map<String, dynamic>.from(widget.user);
    _nameController = TextEditingController(
      text: _profile['name']?.toString() ?? '',
    );
    _loadProfile();
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _loadProfile() async {
    try {
      final profile = _map(
        await widget.api.get('/api/auth/profile', token: widget.token),
      );
      if (!mounted) return;
      setState(() => _profile = profile);
      _nameController.text = profile['name']?.toString() ?? '';
    } on ApiException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.message)));
      }
    }
  }

  Future<void> _saveProfile() async {
    final name = _nameController.text.trim();
    if (name.isEmpty) return;
    setState(() => _saving = true);
    try {
      final updated = _map(
        await widget.api.patch(
          '/api/auth/profile',
          token: widget.token,
          body: {'name': name},
        ),
      );
      if (!mounted) return;
      setState(() {
        _profile = updated;
        _editing = false;
      });
      widget.onUserUpdated(updated);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Profile updated.')));
    } on ApiException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.message)));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _setNotifications(bool enabled) async {
    setState(() => _profile['notificationsEnabled'] = enabled);
    try {
      final updated = _map(
        await widget.api.patch(
          '/api/auth/profile',
          token: widget.token,
          body: {'notificationsEnabled': enabled},
        ),
      );
      if (mounted) setState(() => _profile = updated);
      if (mounted) widget.onUserUpdated(updated);
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() => _profile['notificationsEnabled'] = !enabled);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.message)));
    }
  }

  Future<void> _changePassword() async {
    final currentPassword = TextEditingController();
    final newPassword = TextEditingController();
    final formKey = GlobalKey<FormState>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Change password'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: currentPassword,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Current password',
                ),
                validator: (value) => value == null || value.isEmpty
                    ? 'Enter your current password.'
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: newPassword,
                obscureText: true,
                decoration: const InputDecoration(labelText: 'New password'),
                validator: (value) => value == null || value.length < 6
                    ? 'Use at least 6 characters.'
                    : null,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (formKey.currentState!.validate()) {
                Navigator.pop(context, true);
              }
            },
            child: const Text('Update password'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      try {
        await widget.api.patch(
          '/api/auth/change-password',
          token: widget.token,
          body: {
            'currentPassword': currentPassword.text,
            'newPassword': newPassword.text,
          },
        );
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Password updated successfully.')),
          );
        }
      } on ApiException catch (error) {
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(error.message)));
        }
      }
    }
    currentPassword.dispose();
    newPassword.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final name = _profile['name']?.toString() ?? 'Student';
    return _PageScroll(
      children: [
        _PageHeading(
          eyebrow: 'YOUR ACCOUNT',
          title: 'Profile & settings',
          subtitle: 'Manage your student profile and account preferences.',
          trailing: IconButton(
            tooltip: 'Refresh profile',
            onPressed: _loadProfile,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ),
        const SizedBox(height: 22),
        Container(
          padding: const EdgeInsets.all(21),
          decoration: _cardDecoration(),
          child: Row(
            children: [
              CircleAvatar(
                radius: 31,
                backgroundColor: _surfaceRaised,
                child: Text(
                  _initials(name),
                  style: const TextStyle(
                    color: _teal,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 15),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name, style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 4),
                    Text(
                      _profile['email']?.toString() ?? '',
                      style: const TextStyle(color: _muted, fontSize: 12),
                    ),
                  ],
                ),
              ),
              TextButton.icon(
                onPressed: () => setState(() {
                  _editing = !_editing;
                  _nameController.text = name;
                }),
                icon: Icon(_editing ? Icons.close : Icons.edit_outlined),
                label: Text(_editing ? 'Cancel' : 'Edit'),
              ),
            ],
          ),
        ),
        if (_editing) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: _cardDecoration(),
            child: Column(
              children: [
                TextField(
                  controller: _nameController,
                  decoration: const InputDecoration(labelText: 'Student name'),
                ),
                const SizedBox(height: 12),
                Align(
                  alignment: Alignment.centerRight,
                  child: FilledButton(
                    onPressed: _saving ? null : _saveProfile,
                    child: Text(_saving ? 'Saving…' : 'Save changes'),
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: _cardDecoration(),
          child: Column(
            children: [
              _ProfileInfoRow(
                icon: Icons.badge_outlined,
                label: 'Student ID',
                value: _profile['studentId']?.toString() ?? 'Not provided',
              ),
              const Divider(height: 24),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: _profile['notificationsEnabled'] != false,
                onChanged: _setNotifications,
                title: const Text('Notifications'),
                subtitle: const Text('Receive test and study reminders.'),
                secondary: const Icon(Icons.notifications_none_rounded),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
          decoration: _cardDecoration(),
          child: Column(
            children: [
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.lock_outline_rounded, color: _teal),
                title: const Text('Change password'),
                trailing: const Icon(Icons.chevron_right, color: _muted),
                onTap: _changePassword,
              ),
              const Divider(height: 1),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.help_outline_rounded, color: _teal),
                title: const Text('Help and support'),
                trailing: const Icon(Icons.chevron_right, color: _muted),
                onTap: () => showDialog<void>(
                  context: context,
                  builder: (context) => AlertDialog(
                    title: const Text('Help and support'),
                    content: const Text(
                      'For account or test assistance, contact your institution’s testing administrator.',
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('Close'),
                      ),
                    ],
                  ),
                ),
              ),
              const Divider(height: 1),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.logout_rounded, color: Colors.red),
                title: const Text('Sign out'),
                onTap: widget.onSignOut,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ProfileInfoRow extends StatelessWidget {
  const _ProfileInfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: _teal),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: const TextStyle(color: _muted, fontSize: 11)),
              const SizedBox(height: 3),
              Text(value, style: const TextStyle(color: _ink, fontSize: 13)),
            ],
          ),
        ),
      ],
    );
  }
}
