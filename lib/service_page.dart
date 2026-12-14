import 'package:flutter/material.dart';

import 'hotel_service.dart';
import 'service_repository.dart';

/// Room service. The guest taps a service, says what they need,
/// presses OK, and sees a summary of everything they requested.
class ServicePage extends StatefulWidget {
  const ServicePage({super.key, this.repository});

  /// Where the requests are stored. The app uses Cloud Firestore by default.
  /// Tests pass an in-memory fake.
  final ServiceRepository? repository;

  @override
  State<ServicePage> createState() => _ServicePageState();
}

class _ServicePageState extends State<ServicePage> {
  late final ServiceRepository _repository =
      widget.repository ?? FirestoreServiceRepository();
  late final Stream<List<HotelService>> _requests = _repository.watchAll();

  void _say(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<String?> _askDescription(
    ServiceIconOption option, [
    String initial = '',
  ]) {
    return showDialog<String>(
      context: context,
      builder: (_) =>
          _RequestDialog(option: option, initialDescription: initial),
    );
  }

  /// Create: the guest tapped a service tile.
  Future<void> _request(ServiceIconOption option) async {
    final description = await _askDescription(option);
    if (description == null) return;

    try {
      await _repository.add(
        HotelService(
          title: option.label,
          description: description,
          iconKey: option.key,
        ),
      );
      _say('${option.label} added');
    } on ServiceException catch (e) {
      _say(e.message);
    }
  }

  /// Update: change what the guest asked for.
  Future<void> _edit(HotelService request) async {
    final option = ServiceIconOption(
      request.iconKey,
      request.title,
      request.icon,
    );
    final description = await _askDescription(option, request.description);
    if (description == null) return;

    try {
      await _repository.update(request.copyWith(description: description));
      _say('Request updated');
    } on ServiceException catch (e) {
      _say(e.message);
    }
  }

  /// Delete: remove a request after the guest confirms.
  Future<void> _confirmDelete(HotelService request) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete request?'),
        content: Text('"${request.title}" will be removed.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      await _repository.delete(request.id);
      _say('Request deleted');
    } on ServiceException catch (e) {
      _say(e.message);
    }
  }

  Widget _summary() {
    return StreamBuilder<List<HotelService>>(
      stream: _requests,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                'Could not load your requests. Check your connection and '
                'the Firestore rules.',
                textAlign: TextAlign.center,
              ),
            ),
          );
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final requests = snapshot.data!;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Text(
                'Summary of your requests (${requests.length})',
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            Expanded(
              child: requests.isEmpty
                  ? const Center(
                      child: Padding(
                        padding: EdgeInsets.all(24),
                        child: Text(
                          'No requests yet. Tap a service above to add one.',
                          textAlign: TextAlign.center,
                        ),
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                      itemCount: requests.length,
                      separatorBuilder: (context, index) =>
                          const SizedBox(height: 8),
                      itemBuilder: (context, index) {
                        final request = requests[index];
                        return Card(
                          child: ListTile(
                            leading: CircleAvatar(child: Icon(request.icon)),
                            title: Text(request.title),
                            subtitle: Text(request.description),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  tooltip: 'Edit ${request.title}',
                                  icon: const Icon(Icons.edit_outlined),
                                  onPressed: () => _edit(request),
                                ),
                                IconButton(
                                  tooltip: 'Delete ${request.title}',
                                  icon: const Icon(Icons.delete_outline),
                                  onPressed: () => _confirmDelete(request),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Room Service')),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Text(
              'Tap the service you need',
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Wrap(
              children: [
                for (final option in kServiceIconOptions)
                  _ServiceTile(
                    key: ValueKey('tile_${option.key}'),
                    option: option,
                    onTap: () => _request(option),
                  ),
              ],
            ),
          ),
          const Divider(height: 24),
          Expanded(child: _summary()),
        ],
      ),
    );
  }
}

/// One tappable service: an icon and its name.
class _ServiceTile extends StatelessWidget {
  const _ServiceTile({super.key, required this.option, required this.onTap});

  final ServiceIconOption option;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SizedBox(
      width: 108,
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(option.icon, size: 28, color: theme.colorScheme.primary),
                const SizedBox(height: 6),
                Text(
                  option.label,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Asks what the guest needs. The service itself is already chosen.
class _RequestDialog extends StatefulWidget {
  const _RequestDialog({required this.option, this.initialDescription = ''});

  final ServiceIconOption option;
  final String initialDescription;

  @override
  State<_RequestDialog> createState() => _RequestDialogState();
}

class _RequestDialogState extends State<_RequestDialog> {
  final _formKey = GlobalKey<FormState>();
  late final _description = TextEditingController(
    text: widget.initialDescription,
  );

  @override
  void dispose() {
    _description.dispose();
    super.dispose();
  }

  void _ok() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.of(context).pop(_description.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Row(
        children: [
          Icon(widget.option.icon),
          const SizedBox(width: 12),
          Expanded(child: Text(widget.option.label)),
        ],
      ),
      content: Form(
        key: _formKey,
        child: TextFormField(
          controller: _description,
          autofocus: true,
          minLines: 2,
          maxLines: 4,
          decoration: const InputDecoration(
            labelText: 'What do you need?',
            hintText: 'Example: 2 extra towels, please',
            border: OutlineInputBorder(),
          ),
          validator: validateServiceDescription,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(onPressed: _ok, child: const Text('OK')),
      ],
    );
  }
}
