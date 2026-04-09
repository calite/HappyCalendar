import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/event.dart';
import '../services/db_service.dart';
import '../services/notification_service.dart';
import 'add_event_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final DateFormat _dateFormat = DateFormat.yMMMMd();

  List<Event> _events = <Event>[];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadEvents();
  }

  Future<void> _loadEvents() async {
    setState(() {
      _isLoading = true;
    });

    final List<Event> events = await DatabaseService.instance.getEvents();
    events.sort(_compareByUpcomingDate);
    await NotificationService.instance.rescheduleAllEventNotifications(events);

    if (!mounted) {
      return;
    }

    setState(() {
      _events = events;
      _isLoading = false;
    });
  }

  int _compareByUpcomingDate(Event a, Event b) {
    final DateTime nextA = _nextOccurrence(a);
    final DateTime nextB = _nextOccurrence(b);
    return nextA.compareTo(nextB);
  }

  DateTime _nextOccurrence(Event event) {
    final DateTime now = DateTime.now();
    final DateTime today = DateTime(now.year, now.month, now.day);

    if (event.repeatAnnually) {
      DateTime nextDate = DateTime(now.year, event.date.month, event.date.day);
      if (nextDate.isBefore(today)) {
        nextDate = DateTime(now.year + 1, event.date.month, event.date.day);
      }
      return nextDate;
    }

    if (event.date.isBefore(today)) {
      return DateTime(9999, 12, 31);
    }

    return DateTime(event.date.year, event.date.month, event.date.day);
  }

  Future<void> _openAddEventScreen() async {
    final bool? saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => const AddEventScreen(),
      ),
    );

    if (saved == true) {
      await _loadEvents();
    }
  }

  Future<void> _deleteEvent(Event event) async {
    if (event.id == null) {
      return;
    }

    await DatabaseService.instance.deleteEvent(event.id!);
    await NotificationService.instance.cancelForEvent(event.id!);
    await _loadEvents();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Happy Calendar'),
      ),
      body: SafeArea(
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : _events.isEmpty
                ? const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Text(
                        'No events yet.\nTap the + button to add your first reminder.',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  )
                : RefreshIndicator(
                    onRefresh: _loadEvents,
                    child: ListView.separated(
                      padding: const EdgeInsets.all(16),
                      itemCount: _events.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 12),
                      itemBuilder: (BuildContext context, int index) {
                        final Event event = _events[index];
                        return Card(
                          child: ListTile(
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 8,
                            ),
                            title: Text(event.name),
                            subtitle: Text(
                              '${_dateFormat.format(event.date)}'
                              '${event.repeatAnnually ? ' - Repeats yearly' : ''}',
                            ),
                            trailing: IconButton(
                              icon: const Icon(Icons.delete_outline),
                              onPressed: () => _deleteEvent(event),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _openAddEventScreen,
        child: const Icon(Icons.add),
      ),
    );
  }
}
