import 'dart:async';

import 'package:hotel_reservation_app/hotel_service.dart';
import 'package:hotel_reservation_app/service_repository.dart';

/// A fake repository for tests. It keeps the services in memory,
/// so there is no Firebase and no network.
class InMemoryServiceRepository implements ServiceRepository {
  InMemoryServiceRepository([List<HotelService> initial = const []])
    : _items = List.of(initial);

  final List<HotelService> _items;
  final _controller = StreamController<List<HotelService>>.broadcast();
  int _nextId = 1;

  /// When set, add, update and delete throw this.
  ServiceException? failWith;

  List<HotelService> get items => List.unmodifiable(_items);

  @override
  Stream<List<HotelService>> watchAll() async* {
    yield List.of(_items);
    yield* _controller.stream;
  }

  void _check() {
    final error = failWith;
    if (error != null) throw error;
  }

  void _notify() => _controller.add(List.of(_items));

  @override
  Future<void> add(HotelService service) async {
    _check();
    _items.add(service.copyWith(id: 'id${_nextId++}'));
    _notify();
  }

  @override
  Future<void> update(HotelService service) async {
    _check();
    final index = _items.indexWhere((item) => item.id == service.id);
    if (index >= 0) _items[index] = service;
    _notify();
  }

  @override
  Future<void> delete(String id) async {
    _check();
    _items.removeWhere((item) => item.id == id);
    _notify();
  }
}
