import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../sync/remote_api.dart';

/// Redeems a share link or a typed code. Joining needs a connection: the
/// track is not on this device until the server confirms access.
class JoinScreen extends ConsumerStatefulWidget {
  const JoinScreen({super.key, this.code});

  final String? code;

  @override
  ConsumerState<JoinScreen> createState() => _JoinScreenState();
}

class _JoinScreenState extends ConsumerState<JoinScreen> {
  late final TextEditingController _code;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _code = TextEditingController(text: widget.code ?? '');
    if (widget.code != null && widget.code!.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _join());
    }
  }

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  /// Accepts a bare code or a full link.
  static String _extract(String input) {
    final trimmed = input.trim();
    final uri = Uri.tryParse(trimmed);
    if (uri != null &&
        uri.pathSegments.length >= 2 &&
        uri.pathSegments.contains('join')) {
      return uri.pathSegments[uri.pathSegments.indexOf('join') + 1];
    }
    return trimmed;
  }

  Future<void> _join() async {
    final code = _extract(_code.text);
    if (code.isEmpty) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final trackId = await ref.read(remoteApiProvider).redeemInvitation(code);
      await ref.read(syncEngineProvider).sync();
      if (mounted) context.pushReplacement('/track/$trackId');
    } on RemoteException catch (e) {
      setState(() {
        _error = e.offline
            ? 'You are offline. Joining a track needs a connection.'
            : e.permanent
            ? 'This link is invalid or has expired. Ask for a new one.'
            : e.message;
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Join a track')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            'Paste the link or code someone shared with you.',
            style: theme.textTheme.bodyLarge,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _code,
            autofocus: widget.code == null,
            textInputAction: TextInputAction.go,
            decoration: InputDecoration(
              hintText: 'Invite code or link',
              errorText: _error,
            ),
            onSubmitted: (_) => _join(),
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: _busy ? null : _join,
            child: _busy
                ? const SizedBox.square(
                    dimension: 22,
                    child: CircularProgressIndicator(),
                  )
                : const Text('Join'),
          ),
        ],
      ),
    );
  }
}
