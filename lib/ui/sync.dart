import 'package:flutter/material.dart';

import '../sync/sync_backend.dart';
import '../sync/sync_controller.dart';

/// Provides the [SyncController] to the app, when sync is set up.
class SyncScope extends InheritedNotifier<SyncController> {
  const SyncScope({
    super.key,
    required SyncController super.notifier,
    required super.child,
  });

  /// The app's sync controller, or `null` if this build has no sync server.
  /// With [listen], the caller rebuilds when sync status changes.
  static SyncController? maybeOf(BuildContext context, {bool listen = true}) {
    final scope = listen
        ? context.dependOnInheritedWidgetOfExactType<SyncScope>()
        : context.getInheritedWidgetOfExactType<SyncScope>();
    return scope?.notifier;
  }
}

/// An app bar button showing sync status that opens sign-in and sync
/// options. Shows nothing if sync isn't set up.
class SyncButton extends StatelessWidget {
  const SyncButton({super.key});

  @override
  Widget build(BuildContext context) {
    final sync = SyncScope.maybeOf(context);
    if (sync == null) return const SizedBox.shrink();
    final (icon, tooltip) = switch (sync) {
      SyncController(isSignedIn: false) => (
        Icons.cloud_outlined,
        'Sync across devices',
      ),
      SyncController(isSyncing: true) => (Icons.cloud_sync_outlined, 'Syncing'),
      SyncController(error: _?) => (Icons.cloud_off_outlined, 'Sync failed'),
      _ => (Icons.cloud_done_outlined, 'Synced'),
    };
    return IconButton(
      key: const ValueKey('sync-button'),
      tooltip: tooltip,
      icon: Icon(icon),
      onPressed: () => showDialog<void>(
        context: context,
        builder: (context) => SyncDialog(controller: sync),
      ),
    );
  }
}

/// Signs in with an emailed code, or shows sync status once signed in.
class SyncDialog extends StatefulWidget {
  const SyncDialog({super.key, required this.controller});

  final SyncController controller;

  @override
  State<SyncDialog> createState() => _SyncDialogState();
}

class _SyncDialogState extends State<SyncDialog> {
  final _emailController = TextEditingController();
  final _codeController = TextEditingController();

  /// The email a code was sent to, once one has been.
  String? _codeSentTo;
  bool _isBusy = false;
  String? _error;

  SyncController get _sync => widget.controller;

  @override
  void dispose() {
    _emailController.dispose();
    _codeController.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() action) async {
    setState(() {
      _isBusy = true;
      _error = null;
    });
    try {
      await action();
    } on SyncException catch (e) {
      _error = e.message;
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  void _sendCode() {
    final email = _emailController.text.trim();
    if (!email.contains('@') || !email.contains('.')) {
      setState(() => _error = 'Enter a valid email address.');
      return;
    }
    _run(() async {
      await _sync.sendCode(email);
      _codeSentTo = email;
    });
  }

  void _verifyCode() {
    final code = _codeController.text.trim();
    if (code.isEmpty) {
      setState(() => _error = 'Enter the code from the email.');
      return;
    }
    _run(() async {
      await _sync.verifyCode(_codeSentTo!, code);
      _codeSentTo = null;
      _codeController.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _sync,
      builder: (context, _) {
        if (_sync.isSignedIn) return _buildSignedIn(context);
        if (_codeSentTo == null) return _buildEmailStep(context);
        return _buildCodeStep(context);
      },
    );
  }

  Widget _buildEmailStep(BuildContext context) {
    return AlertDialog(
      title: const Text('Sync across devices'),
      content: _Content(
        isBusy: _isBusy,
        error: _error,
        children: [
          const Text(
            'Sign in with your email to keep your game and best times in sync '
            'on all your devices. We will send you a code; no password needed.',
          ),
          const SizedBox(height: 16),
          TextField(
            key: const ValueKey('sync-email'),
            controller: _emailController,
            enabled: !_isBusy,
            autofocus: true,
            keyboardType: TextInputType.emailAddress,
            autofillHints: const [AutofillHints.email],
            textInputAction: TextInputAction.send,
            decoration: const InputDecoration(labelText: 'Email'),
            onSubmitted: (_) => _sendCode(),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _isBusy ? null : _sendCode,
          child: const Text('Send code'),
        ),
      ],
    );
  }

  Widget _buildCodeStep(BuildContext context) {
    return AlertDialog(
      title: const Text('Enter your code'),
      content: _Content(
        isBusy: _isBusy,
        error: _error,
        children: [
          Text('We sent a sign-in code to $_codeSentTo.'),
          const SizedBox(height: 16),
          TextField(
            key: const ValueKey('sync-code'),
            controller: _codeController,
            enabled: !_isBusy,
            autofocus: true,
            keyboardType: TextInputType.number,
            autofillHints: const [AutofillHints.oneTimeCode],
            textInputAction: TextInputAction.done,
            decoration: const InputDecoration(labelText: 'Code'),
            onSubmitted: (_) => _verifyCode(),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: _isBusy
              ? null
              : () => setState(() {
                  _codeSentTo = null;
                  _error = null;
                  _codeController.clear();
                }),
          child: const Text('Use a different email'),
        ),
        FilledButton(
          onPressed: _isBusy ? null : _verifyCode,
          child: const Text('Verify'),
        ),
      ],
    );
  }

  Widget _buildSignedIn(BuildContext context) {
    final lastSyncedAt = _sync.lastSyncedAt;
    final status = switch (_sync) {
      SyncController(isSyncing: true) => 'Syncing…',
      SyncController(:final error?) => error,
      _ when lastSyncedAt != null =>
        'Last synced at '
            '${TimeOfDay.fromDateTime(lastSyncedAt).format(context)}',
      _ => 'Not synced yet',
    };
    return AlertDialog(
      title: const Text('Sync'),
      content: _Content(
        isBusy: _isBusy,
        error: _error,
        children: [
          Text('Signed in as ${_sync.email}'),
          const SizedBox(height: 8),
          Text(
            status,
            key: const ValueKey('sync-status'),
            style: TextStyle(
              color: _sync.error == null
                  ? null
                  : Theme.of(context).colorScheme.error,
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: _isBusy ? null : () => _run(_sync.signOut),
          child: const Text('Sign out'),
        ),
        TextButton(
          onPressed: _isBusy || _sync.isSyncing ? null : _sync.sync,
          child: const Text('Sync now'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Done'),
        ),
      ],
    );
  }
}

/// Dialog content with a progress bar while busy and an error below.
class _Content extends StatelessWidget {
  const _Content({
    required this.isBusy,
    required this.error,
    required this.children,
  });

  final bool isBusy;
  final String? error;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final error = this.error;
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 360),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ...children,
          if (error != null) ...[
            const SizedBox(height: 12),
            Text(
              error,
              key: const ValueKey('sync-error'),
              style: TextStyle(color: theme.colorScheme.error),
            ),
          ],
          const SizedBox(height: 12),
          SizedBox(
            height: 4,
            child: isBusy ? const LinearProgressIndicator() : null,
          ),
        ],
      ),
    );
  }
}
