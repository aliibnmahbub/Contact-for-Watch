import 'dart:convert';
import 'package:android_intent_plus/android_intent.dart';
import 'package:flutter_contacts/flutter_contacts.dart';
import 'package:permission_handler/permission_handler.dart' as ph;
import 'package:shared_preferences/shared_preferences.dart';

class WatchContact {
  final String id;
  final String name;
  final String phone;
  final bool isLocal;

  WatchContact({
    required this.id,
    required this.name,
    required this.phone,
    this.isLocal = false,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'phone': phone,
      };

  factory WatchContact.fromJson(Map<String, dynamic> json) => WatchContact(
        id: json['id'] as String? ?? '',
        name: json['name'] as String? ?? '',
        phone: json['phone'] as String? ?? '',
        isLocal: true,
      );
}

class ContactService {
  static const String _localContactsKey = 'watch_contacts_local_v1';
  static const String _favoritesKey = 'watch_contacts_fav_v1';

  static Future<void> requestPermissions() async {
    await [
      ph.Permission.phone,
      ph.Permission.contacts,
    ].request();
    await FlutterContacts.permissions.request(PermissionType.readWrite);
  }

  /// ঘড়ির ডিফল্ট Phone অ্যাপ দিয়ে সরাসরি কল করা
  static Future<void> callWithDefaultApp(String rawNumber) async {
    final number = rawNumber.replaceAll(RegExp(r'[^0-9+*#]'), '');
    if (number.isEmpty) return;

    var status = await ph.Permission.phone.status;
    if (!status.isGranted) {
      status = await ph.Permission.phone.request();
    }

    final action = status.isGranted
        ? 'android.intent.action.CALL'
        : 'android.intent.action.DIAL';

    final intent = AndroidIntent(
      action: action,
      data: 'tel:$number',
    );
    await intent.launch();
  }

  static Future<List<WatchContact>> getAllContacts() async {
    final List<WatchContact> merged = [];

    try {
      final status =
          await FlutterContacts.permissions.request(PermissionType.readWrite);
      if (status == PermissionStatus.granted ||
          status == PermissionStatus.limited) {
        final systemContacts = await FlutterContacts.getAll(
          properties: {ContactProperty.name, ContactProperty.phone},
        );
        for (final c in systemContacts) {
          final number = c.phones.isNotEmpty ? c.phones.first.number : '';
          final display = (c.displayName ?? '').trim();
          if (display.isNotEmpty || number.isNotEmpty) {
            merged.add(
              WatchContact(
                id: c.id ?? '',
                name: display.isNotEmpty ? display : number,
                phone: number,
                isLocal: false,
              ),
            );
          }
        }
      }
    } catch (_) {}

    final localList = await _getLocalContacts();
    merged.addAll(localList);

    merged.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    return merged;
  }

  static Future<bool> saveNewContact(String name, String phone) async {
    final cleanName = name.trim();
    final cleanPhone = phone.trim();
    if (cleanName.isEmpty || cleanPhone.isEmpty) return false;

    try {
      final status =
          await FlutterContacts.permissions.request(PermissionType.readWrite);
      if (status == PermissionStatus.granted ||
          status == PermissionStatus.limited) {
        final newContact = Contact(
          name: Name(first: cleanName),
          phones: [Phone(number: cleanPhone)],
        );
        await FlutterContacts.create(newContact);
        return true;
      }
    } catch (_) {}

    await _saveLocalContact(cleanName, cleanPhone);
    return true;
  }

  static Future<bool> updateContact(
    WatchContact oldContact,
    String newName,
    String newPhone,
  ) async {
    final cleanName = newName.trim();
    final cleanPhone = newPhone.trim();
    if (cleanName.isEmpty || cleanPhone.isEmpty) return false;

    if (oldContact.isLocal || oldContact.id.isEmpty) {
      await _updateLocalContact(oldContact.id, cleanName, cleanPhone);
      return true;
    }

    try {
      final existing = await FlutterContacts.get(
        oldContact.id,
        properties: {ContactProperty.name, ContactProperty.phone},
      );
      if (existing != null) {
        final updated = existing.copyWith(
          name: Name(first: cleanName),
          phones: [Phone(number: cleanPhone)],
        );
        await FlutterContacts.update(updated);
        return true;
      }
    } catch (_) {}

    return false;
  }

  static Future<void> deleteContact(WatchContact contact) async {
    if (contact.isLocal || contact.id.isEmpty) {
      await _deleteLocalContact(contact.id);
      return;
    }
    try {
      await FlutterContacts.delete(contact.id);
    } catch (_) {}
  }

  static Future<List<String>> getFavoriteNumbers() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList(_favoritesKey) ?? [];
  }

  static Future<void> toggleFavorite(String phone) async {
    final prefs = await SharedPreferences.getInstance();
    final favs = prefs.getStringList(_favoritesKey) ?? [];
    if (favs.contains(phone)) {
      favs.remove(phone);
    } else {
      favs.add(phone);
    }
    await prefs.setStringList(_favoritesKey, favs);
  }

  static Future<List<WatchContact>> _getLocalContacts() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_localContactsKey);
    if (raw == null || raw.isEmpty) return [];
    final List decoded = jsonDecode(raw) as List;
    return decoded
        .map((e) => WatchContact.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  static Future<void> _saveLocalContact(String name, String phone) async {
    final prefs = await SharedPreferences.getInstance();
    final list = await _getLocalContacts();
    list.add(
      WatchContact(
        id: 'local_${DateTime.now().millisecondsSinceEpoch}',
        name: name,
        phone: phone,
        isLocal: true,
      ),
    );
    await prefs.setString(
      _localContactsKey,
      jsonEncode(list.map((e) => e.toJson()).toList()),
    );
  }

  static Future<void> _updateLocalContact(
      String id, String name, String phone) async {
    final prefs = await SharedPreferences.getInstance();
    final list = await _getLocalContacts();
    final idx = list.indexWhere((c) => c.id == id);
    if (idx != -1) {
      list[idx] = WatchContact(id: id, name: name, phone: phone, isLocal: true);
      await prefs.setString(
        _localContactsKey,
        jsonEncode(list.map((e) => e.toJson()).toList()),
      );
    }
  }

  static Future<void> _deleteLocalContact(String id) async {
    final prefs = await SharedPreferences.getInstance();
    final list = await _getLocalContacts();
    list.removeWhere((c) => c.id == id);
    await prefs.setString(
      _localContactsKey,
      jsonEncode(list.map((e) => e.toJson()).toList()),
    );
  }
}