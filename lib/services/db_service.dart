import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

import '../models/event.dart';

class DatabaseService {
  DatabaseService._internal();

  static final DatabaseService instance = DatabaseService._internal();

  static const String _databaseName = 'happy_calendar.db';
  static const String _tableName = 'events';
  static const String _webStorageKey = 'happy_calendar_events';

  Database? _database;

  Future<void> initialize() async {
    if (kIsWeb) {
      await SharedPreferences.getInstance();
      return;
    }

    await database;
  }

  Future<Database> get database async {
    if (_database != null) {
      return _database!;
    }

    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final String dbPath = await getDatabasesPath();
    final String path = join(dbPath, _databaseName);

    return openDatabase(
      path,
      version: 1,
      onCreate: (Database db, int version) async {
        await db.execute('''
          CREATE TABLE $_tableName (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL,
            date TEXT NOT NULL,
            repeat_annually INTEGER NOT NULL
          )
        ''');
      },
    );
  }

  Future<int> insertEvent(Event event) async {
    if (kIsWeb) {
      return _insertWebEvent(event);
    }

    final Database db = await database;
    return db.insert(_tableName, event.toMap());
  }

  Future<List<Event>> getEvents() async {
    if (kIsWeb) {
      return _getWebEvents();
    }

    final Database db = await database;
    final List<Map<String, dynamic>> maps = await db.query(_tableName);
    return maps.map(Event.fromMap).toList();
  }

  Future<int> deleteEvent(int id) async {
    if (kIsWeb) {
      return _deleteWebEvent(id);
    }

    final Database db = await database;
    return db.delete(
      _tableName,
      where: 'id = ?',
      whereArgs: <Object>[id],
    );
  }

  Future<int> updateEvent(Event event) async {
    if (kIsWeb) {
      return _updateWebEvent(event);
    }

    final Database db = await database;
    return db.update(
      _tableName,
      event.toMap(),
      where: 'id = ?',
      whereArgs: <Object>[event.id!],
    );
  }

  Future<int> _insertWebEvent(Event event) async {
    final List<Event> events = await _getWebEvents();
    final int nextId = events.isEmpty
        ? 1
        : events
                .map((Event item) => item.id ?? 0)
                .reduce((int a, int b) => a > b ? a : b) +
            1;

    events.add(event.copyWith(id: nextId));
    await _saveWebEvents(events);
    return nextId;
  }

  Future<List<Event>> _getWebEvents() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String? rawEvents = prefs.getString(_webStorageKey);

    if (rawEvents == null || rawEvents.isEmpty) {
      return <Event>[];
    }

    final List<dynamic> decoded = jsonDecode(rawEvents) as List<dynamic>;
    return decoded
        .map((dynamic item) => Event.fromMap(item as Map<String, dynamic>))
        .toList();
  }

  Future<int> _deleteWebEvent(int id) async {
    final List<Event> events = await _getWebEvents();
    final int originalLength = events.length;
    events.removeWhere((Event event) => event.id == id);
    await _saveWebEvents(events);
    return originalLength - events.length;
  }

  Future<int> _updateWebEvent(Event event) async {
    final List<Event> events = await _getWebEvents();
    final int index = events.indexWhere((Event item) => item.id == event.id);

    if (index == -1) {
      return 0;
    }

    events[index] = event;
    await _saveWebEvents(events);
    return 1;
  }

  Future<void> _saveWebEvents(List<Event> events) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String payload = jsonEncode(
      events.map((Event event) => event.toMap()).toList(),
    );
    await prefs.setString(_webStorageKey, payload);
  }
}
