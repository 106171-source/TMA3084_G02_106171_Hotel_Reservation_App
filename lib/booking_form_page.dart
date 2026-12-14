import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'service_page.dart';
import 'map_page.dart';
import 'ai_assistant_page.dart';
import 'room_list_page.dart';
import 'room_type.dart';
import 'validators.dart';

typedef ReservationSaver = Future<void> Function(
  Map<String, dynamic> reservation,
);

class BookingFormPage extends StatefulWidget {
  const BookingFormPage({super.key, this.reservationSaver});

  /// Optional writer for tests. The app defaults to Cloud Firestore.
  final ReservationSaver? reservationSaver;

  @override
  State<BookingFormPage> createState() => _BookingFormPageState();
}

class _BookingFormPageState extends State<BookingFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();

  DateTime? _checkIn;
  double _guests = 2;
  RoomPreference _room = RoomPreference.double;
  bool _breakfast = false;
  bool _accepted = false;
  String? _dateError;
  String? _policyError;

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _checkIn ?? now,
      firstDate: now,
      lastDate: now.add(const Duration(days: 365)),
    );
    if (!mounted || picked == null) return;
    setState(() {
      _checkIn = picked;
      _dateError = null;
    });
  }

  Future<void> _submit() async {
    final formIsValid = _formKey.currentState!.validate();
    final dateError = validateCheckIn(_checkIn);
    final policyError = validateAgreement(_accepted);
    setState(() {
      _dateError = dateError;
      _policyError = policyError;
    });
    if (!formIsValid || dateError != null || policyError != null) return;

    final guest = _nameController.text.trim();
    final checkInText = MaterialLocalizations.of(context)
        .formatShortDate(_checkIn!);

    final reservation = <String, dynamic>{
      'guestName': guest,
      'phone': _phoneController.text.trim(),
      'checkIn': Timestamp.fromDate(_checkIn!),
      'guests': _guests.round(),
      'roomType': _room.name,
      'includeBreakfast': _breakfast,
      'policyAccepted': _accepted,
      'hotelName': 'Grand RosiePosie Hotel',
      'createdAt': FieldValue.serverTimestamp(),
    };

    try {
      final saver = widget.reservationSaver;
      if (saver != null) {
        await saver(reservation);
      } else {
        await FirebaseFirestore.instance
            .collection('reservations')
            .add(reservation);
      }
    } on FirebaseException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not save booking: ${e.message}')),
      );
      return;
    }

    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text('Booking saved for $guest')));
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => RoomListPage(
          preferred: _room,
          guests: _guests.round(),
          checkIn: checkInText,
        ),
      ),
    );
  }

  // ---------- NEW: helper methods ----------

  // Rounded, filled input with an icon
  InputDecoration _decoration(String label, IconData icon) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon),
      filled: true,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
    );
  }

  // Visual change 2 + Animation 1: gradient banner that fades and slides in
  Widget _banner() {
    final scheme = Theme.of(context).colorScheme;
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: const Duration(milliseconds: 800),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) => Opacity(
        opacity: value,
        child: Transform.translate(
          offset: Offset(0, 24 * (1 - value)),
          child: child,
        ),
      ),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: LinearGradient(colors: [scheme.primary, scheme.tertiary]),
          borderRadius: BorderRadius.circular(20),
        ),
        child: const Row(
          children: [
            Icon(Icons.hotel, color: Colors.white, size: 40),
            SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Grand RosiePosie Hotel',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    'Find your perfect stay',
                    style: TextStyle(color: Colors.white),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Animation 2: error text fades in and out
  Widget _errorText(String? message, {double top = 6}) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 300),
      child: message == null
          ? const SizedBox.shrink(key: ValueKey('no-error'))
          : Padding(
              key: ValueKey(message),
              padding: EdgeInsets.only(top: top, left: 12),
              child: Text(
                message,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.error,
                  fontSize: 12,
                ),
              ),
            ),
    );
  }

  // Visual change 3: rounded section card with a title
  Widget _section(String title, List<Widget> children) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 12),
            ...children,
          ],
        ),
      ),
    );
  }

  // ---------- NEW: build() ----------

  @override
  Widget build(BuildContext context) {
    final checkIn = _checkIn;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Book a Room'),
        centerTitle: true,
        actions: [
          IconButton(
            tooltip: 'Hotel services',
            icon: const Icon(Icons.room_service_outlined),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const ServicePage()),
            ),
          ),
          IconButton(
            tooltip: 'Hotel map',
            icon: const Icon(Icons.map_outlined),
            onPressed: () {
              Navigator.of(
                context,
              ).push(MaterialPageRoute<void>(builder: (_) => const MapPage()));
            },
          ),
          Padding(
            padding: const EdgeInsets.only(right: 10),
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                visualDensity: VisualDensity.compact,
              ),
              icon: const Icon(Icons.auto_awesome),
              label: const Text('Ask AI'),
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const AiAssistantPage(),
                  ),
                );
              },
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _banner(),
              const SizedBox(height: 16),
              _section('Guest details', [
                TextFormField(
                  controller: _nameController,
                  decoration: _decoration('Guest name', Icons.person),
                  validator: validateName,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _phoneController,
                  keyboardType: TextInputType.phone,
                  decoration: _decoration('Phone number', Icons.phone),
                  validator: validatePhone,
                ),
              ]),
              const SizedBox(height: 12),
              _section('Stay details', [
                OutlinedButton.icon(
                  onPressed: _pickDate,
                  icon: const Icon(Icons.calendar_month),
                  label: Text(
                    checkIn == null
                        ? 'Choose check-in date'
                        : MaterialLocalizations.of(context)
                              .formatShortDate(checkIn),
                  ),
                ),
                _errorText(_dateError),
                const SizedBox(height: 16),
                Text('Guests: ${_guests.round()}'),
                Slider(
                  value: _guests,
                  min: 1,
                  max: 6,
                  divisions: 5,
                  label: _guests.round().toString(),
                  onChanged: (double value) => setState(() => _guests = value),
                ),
                SegmentedButton<RoomPreference>(
                  segments: const [
                    ButtonSegment(
                      value: RoomPreference.single,
                      label: Text('Single'),
                      icon: Icon(Icons.single_bed),
                    ),
                    ButtonSegment(
                      value: RoomPreference.double,
                      label: Text('Double'),
                      icon: Icon(Icons.bed),
                    ),
                    ButtonSegment(
                      value: RoomPreference.family,
                      label: Text('Family'),
                      icon: Icon(Icons.family_restroom),
                    ),
                  ],
                  selected: {_room},
                  onSelectionChanged: (Set<RoomPreference> next) =>
                      setState(() => _room = next.first),
                ),
                SwitchListTile(
                  title: const Text('Include breakfast'),
                  value: _breakfast,
                  onChanged: (bool value) => setState(() => _breakfast = value),
                ),
              ]),
              const SizedBox(height: 12),
              Card(
                elevation: 2,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  children: [
                    CheckboxListTile(
                      title: const Text('I accept the hotel policy'),
                      value: _accepted,
                      controlAffinity: ListTileControlAffinity.leading,
                      onChanged: (bool? value) {
                        setState(() {
                          _accepted = value ?? false;
                          _policyError = null;
                        });
                      },
                    ),
                    _errorText(_policyError, top: 0),
                    const SizedBox(height: 8),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: _submit,
                icon: const Icon(Icons.hotel),
                label: const Text('Reserve'),
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
