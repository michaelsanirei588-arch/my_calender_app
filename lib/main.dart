import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  runApp(const MyApp());
}

class Event {
  final String title;
  Event(this.title);

  @override
  String toString() => title;
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'My Calendar App',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
        useMaterial3: true,
      ),
      home: const CalendarPage(),
    );
  }
}

class CalendarPage extends StatefulWidget {
  const CalendarPage({super.key});

  @override
  State<CalendarPage> createState() => _CalendarPageState();
}

class _CalendarPageState extends State<CalendarPage> {
  CalendarFormat _calendarFormat = CalendarFormat.month;
  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;
  Map<DateTime, List<Event>> _events = {};
  final TextEditingController _eventController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _selectedDay = _focusedDay;
    _loadEvents(); // Load saved events when app opens
  }

  @override
  void dispose() {
    _eventController.dispose();
    super.dispose();
  }

  // PERMANENT SAVE - Save to phone storage
  Future<void> _saveEvents() async {
    final prefs = await SharedPreferences.getInstance();
    final Map<String, List<String>> data = {};
    _events.forEach((day, events) {
      data[day.toIso8601String()] = events.map((e) => e.title).toList();
    });
    await prefs.setString('my_events', jsonEncode(data));
  }

  // PERMANENT LOAD - Load from phone storage
  Future<void> _loadEvents() async {
    final prefs = await SharedPreferences.getInstance();
    final String? saved = prefs.getString('my_events');
    if (saved != null) {
      final Map<String, dynamic> data = jsonDecode(saved);
      setState(() {
        data.forEach((key, value) {
          DateTime day = DateTime.parse(key);
          // Normalize to day only (no time) so calendar matches
          DateTime normalized = DateTime.utc(day.year, day.month, day.day);
          _events[normalized] = (value as List)
              .map((title) => Event(title.toString()))
              .toList();
        });
      });
    }
  }

  List<Event> _getEventsForDay(DateTime day) {
    return _events[DateTime.utc(day.year, day.month, day.day)] ?? [];
  }

  void _addEvent() {
    if (_eventController.text.isEmpty) return;
    if (_selectedDay == null) return;

    setState(() {
      final day = DateTime.utc(_selectedDay!.year, _selectedDay!.month, _selectedDay!.day);
      if (_events[day] != null) {
        _events[day]!.add(Event(_eventController.text));
      } else {
        _events[day] = [Event(_eventController.text)];
      }
      _eventController.clear();
    });
    _saveEvents(); // Save immediately after adding
    Navigator.of(context).pop();
  }

  void _showAddDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Add Event'),
        content: TextField(
          controller: _eventController,
          decoration: const InputDecoration(hintText: 'e.g. Birthday, Meeting...'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: _addEvent,
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Calendar App 📅'),
        centerTitle: true,
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showAddDialog,
        child: const Icon(Icons.add),
      ),
      body: Column(
        children: [
          TableCalendar<Event>(
            firstDay: DateTime.utc(2020, 1, 1),
            lastDay: DateTime.utc(2030, 12, 31),
            focusedDay: _focusedDay,
            calendarFormat: _calendarFormat,
            selectedDayPredicate: (day) => isSameDay(_selectedDay, day),
            onDaySelected: (selectedDay, focusedDay) {
              setState(() {
                _selectedDay = selectedDay;
                _focusedDay = focusedDay;
              });
            },
            onFormatChanged: (format) {
              setState(() {
                _calendarFormat = format;
              });
            },
            onPageChanged: (focusedDay) {
              _focusedDay = focusedDay;
            },
            eventLoader: _getEventsForDay,
            calendarStyle: const CalendarStyle(
              todayDecoration: BoxDecoration(
                color: Colors.deepPurple,
                shape: BoxShape.circle,
              ),
              selectedDecoration: BoxDecoration(
                color: Colors.orange,
                shape: BoxShape.circle,
              ),
              markerDecoration: BoxDecoration(
                color: Colors.red,
                shape: BoxShape.circle,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: ListView(
              children: _getEventsForDay(_selectedDay ?? _focusedDay)
                  .map((event) => ListTile(
                        leading: const Icon(Icons.event),
                        title: Text(event.title),
                      ))
                  .toList(),
            ),
          ),
        ],
      ),
    );
  }
}
