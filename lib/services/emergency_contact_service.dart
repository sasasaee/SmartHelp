import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/emergency_contact_model.dart';
import 'supabase_service.dart';

/// -------------------------------------------------------
/// Emergency Contact Service
/// -------------------------------------------------------
/// Queries `emergency_contacts` in Supabase when available.
/// If the table is not yet provisioned in the existing Supabase
/// schema, falls back gracefully to local SharedPreferences storage
/// without modifying database schemas or throwing fatal errors.
/// -------------------------------------------------------

class EmergencyContactLoadResult {
  final List<EmergencyContactModel> contacts;
  final bool loadedFromSupabase;
  final String? notice;

  const EmergencyContactLoadResult({
    required this.contacts,
    required this.loadedFromSupabase,
    this.notice,
  });
}

class EmergencyContactService {
  static const String _tableName = 'emergency_contacts';
  static const String _prefsPrefix = 'smarthelp_emergency_contacts_';

  final SupabaseClient _client = SupabaseService.client;

  Future<EmergencyContactLoadResult> getContacts(String userId) async {
    try {
      final response = await _client
          .from(_tableName)
          .select()
          .eq('user_id', userId)
          .order('is_primary', ascending: false)
          .order('created_at', ascending: true);

      final contacts = (response as List)
          .map((e) => EmergencyContactModel.fromMap(e as Map<String, dynamic>))
          .toList();

      return EmergencyContactLoadResult(
        contacts: contacts,
        loadedFromSupabase: true,
      );
    } on PostgrestException catch (e) {
      final local = await _loadLocalContacts(userId);
      final missingTable = _isMissingTableError(e);
      return EmergencyContactLoadResult(
        contacts: local,
        loadedFromSupabase: false,
        notice: missingTable
            ? 'Supabase `emergency_contacts` table is not configured yet. Using device-local emergency contacts.'
            : 'Could not load contacts from Supabase (${e.message}). Using device-local contacts.',
      );
    } catch (_) {
      final local = await _loadLocalContacts(userId);
      return EmergencyContactLoadResult(
        contacts: local,
        loadedFromSupabase: false,
        notice:
            'Network unavailable or Supabase unreachable. Using device-local emergency contacts.',
      );
    }
  }

  Future<EmergencyContactModel> addContact({
    required String userId,
    required String name,
    required String phone,
    required String relationship,
    required bool isPrimary,
  }) async {
    final trimmedName = name.trim();
    final trimmedPhone = phone.trim();
    final trimmedRel = relationship.trim().isEmpty ? 'Family' : relationship.trim();

    if (!EmergencyContactModel.isValidPhone(trimmedPhone)) {
      throw Exception('Please enter a valid phone number (6-15 digits).');
    }

    try {
      if (isPrimary) {
        await _client
            .from(_tableName)
            .update({'is_primary': false})
            .eq('user_id', userId);
      }

      final inserted = await _client
          .from(_tableName)
          .insert({
            'user_id': userId,
            'name': trimmedName,
            'phone': trimmedPhone,
            'relationship': trimmedRel,
            'is_primary': isPrimary,
            'created_at': DateTime.now().toIso8601String(),
          })
          .select()
          .single();

      return EmergencyContactModel.fromMap(inserted);
    } on PostgrestException catch (e) {
      if (_isMissingTableError(e)) {
        return _addLocalContact(
          userId: userId,
          name: trimmedName,
          phone: trimmedPhone,
          relationship: trimmedRel,
          isPrimary: isPrimary,
        );
      }
      rethrow;
    } catch (_) {
      return _addLocalContact(
        userId: userId,
        name: trimmedName,
        phone: trimmedPhone,
        relationship: trimmedRel,
        isPrimary: isPrimary,
      );
    }
  }

  Future<void> setPrimaryContact({
    required String userId,
    required String contactId,
  }) async {
    try {
      await _client
          .from(_tableName)
          .update({'is_primary': false})
          .eq('user_id', userId);
      await _client
          .from(_tableName)
          .update({'is_primary': true})
          .eq('id', contactId)
          .eq('user_id', userId);
    } on PostgrestException catch (e) {
      if (_isMissingTableError(e)) {
        await _setLocalPrimary(userId, contactId);
        return;
      }
      rethrow;
    } catch (_) {
      await _setLocalPrimary(userId, contactId);
    }
  }

  Future<void> deleteContact({
    required String userId,
    required String contactId,
  }) async {
    try {
      await _client
          .from(_tableName)
          .delete()
          .eq('id', contactId)
          .eq('user_id', userId);
    } on PostgrestException catch (e) {
      if (_isMissingTableError(e)) {
        await _deleteLocalContact(userId, contactId);
        return;
      }
      rethrow;
    } catch (_) {
      await _deleteLocalContact(userId, contactId);
    }
  }

  bool _isMissingTableError(PostgrestException e) {
    final code = e.code ?? '';
    final msg = e.message.toLowerCase();
    return code == '42P01' ||
        code == 'PGRST205' ||
        msg.contains('does not exist') ||
        msg.contains('could not find the table');
  }

  // ── Local SharedPreferences Fallback ──

  Future<List<EmergencyContactModel>> _loadLocalContacts(String userId) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('$_prefsPrefix$userId');
    if (raw == null || raw.isEmpty) return [];
    final list = (jsonDecode(raw) as List)
        .map((e) => EmergencyContactModel.fromMap(e as Map<String, dynamic>))
        .toList();
    list.sort((a, b) {
      if (a.isPrimary != b.isPrimary) return a.isPrimary ? -1 : 1;
      return a.createdAt.compareTo(b.createdAt);
    });
    return list;
  }

  Future<void> _saveLocalContacts(
    String userId,
    List<EmergencyContactModel> contacts,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      '$_prefsPrefix$userId',
      jsonEncode(contacts.map((c) => c.toMap()).toList()),
    );
  }

  Future<EmergencyContactModel> _addLocalContact({
    required String userId,
    required String name,
    required String phone,
    required String relationship,
    required bool isPrimary,
  }) async {
    final current = await _loadLocalContacts(userId);
    final shouldBePrimary = isPrimary || current.isEmpty;
    final updated = shouldBePrimary
        ? current.map((c) => c.copyWith(isPrimary: false)).toList()
        : List<EmergencyContactModel>.from(current);

    final newContact = EmergencyContactModel(
      id: 'local_${DateTime.now().microsecondsSinceEpoch}',
      userId: userId,
      name: name,
      phone: phone,
      relationship: relationship,
      isPrimary: shouldBePrimary,
      createdAt: DateTime.now(),
    );
    updated.add(newContact);
    await _saveLocalContacts(userId, updated);
    return newContact;
  }

  Future<void> _setLocalPrimary(String userId, String contactId) async {
    final current = await _loadLocalContacts(userId);
    final updated = current
        .map((c) => c.copyWith(isPrimary: c.id == contactId))
        .toList();
    await _saveLocalContacts(userId, updated);
  }

  Future<void> _deleteLocalContact(String userId, String contactId) async {
    final current = await _loadLocalContacts(userId);
    final updated = current.where((c) => c.id != contactId).toList();
    if (updated.isNotEmpty && !updated.any((c) => c.isPrimary)) {
      updated[0] = updated[0].copyWith(isPrimary: true);
    }
    await _saveLocalContacts(userId, updated);
  }
}
