/// Versioned (`schemaVersion: 1`) JSON backup encoder, decoder, and validator
/// for LabelIQ (AllergenShield) household profiles and preferences.
library;

import 'dart:convert';

import 'package:flutter/foundation.dart' show immutable;
import 'package:flutter/material.dart' show ThemeMode;

import '../core/l10n/app_l10n.dart';
import '../models/labeliq_models.dart';

/// Machine-readable validation error codes surfaced by [ProfileBackupCodec].
enum ProfileBackupErrorCode {
  emptyPayload,
  invalidJson,
  invalidRoot,
  unsupportedSchemaVersion,
  missingProfiles,
  emptyProfiles,
  invalidProfile,
  duplicateProfileId,
  invalidPantryItem,
  duplicatePantryItemId,
  invalidLocale,
  invalidThemeMode,
  invalidBooleanField,
  invalidTimestamp,
}

/// Structured [FormatException] thrown when a backup payload fails schema or
/// integrity validation.
class ProfileBackupException extends FormatException {
  const ProfileBackupException(
    this.code,
    super.message, [
    super.source,
    super.offset,
  ]);

  final ProfileBackupErrorCode code;

  @override
  String toString() => 'ProfileBackupException(${code.name}): $message';
}

/// Immutable, validated representation of a LabelIQ `schemaVersion: 1` JSON
/// backup snapshot.
@immutable
class ProfileBackupSnapshot {
  const ProfileBackupSnapshot({
    this.schemaVersion = ProfileBackupCodec.currentSchemaVersion,
    required this.profiles,
    this.pantryItems = const <PantryItem>[],
    this.hasPantryItems = false,
    this.locale,
    this.themeMode,
    this.offlineMode,
    this.trialActivated,
    this.exportedAt,
  });

  final int schemaVersion;
  final List<HealthProfile> profiles;
  final List<PantryItem> pantryItems;

  /// Whether `pantryItems` was explicitly included in the source payload.
  final bool hasPantryItems;
  final AppLocale? locale;
  final ThemeMode? themeMode;
  final bool? offlineMode;
  final bool? trialActivated;
  final DateTime? exportedAt;

  /// Serializes this snapshot to a canonical `schemaVersion: 1` JSON map.
  Map<String, dynamic> toJson({bool includeEmptyPantry = true}) {
    return <String, dynamic>{
      'schemaVersion': schemaVersion,
      if (exportedAt != null)
        'exportedAt': exportedAt!.toUtc().toIso8601String(),
      if (locale != null) 'locale': locale!.code,
      if (themeMode != null)
        'themeMode': themeMode == ThemeMode.dark ? 'dark' : 'light',
      if (offlineMode != null) 'offlineMode': offlineMode,
      if (trialActivated != null) 'trialActivated': trialActivated,
      'profiles': profiles
          .map((HealthProfile profile) => profile.toJson())
          .toList(growable: false),
      if (hasPantryItems || includeEmptyPantry || pantryItems.isNotEmpty)
        'pantryItems': pantryItems
            .map((PantryItem item) => item.toJson())
            .toList(growable: false),
    };
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is ProfileBackupSnapshot &&
        other.schemaVersion == schemaVersion &&
        _listEquals(other.profiles, profiles) &&
        _listEquals(other.pantryItems, pantryItems) &&
        other.hasPantryItems == hasPantryItems &&
        other.locale == locale &&
        other.themeMode == themeMode &&
        other.offlineMode == offlineMode &&
        other.trialActivated == trialActivated &&
        other.exportedAt?.toUtc() == exportedAt?.toUtc();
  }

  @override
  int get hashCode => Object.hash(
        schemaVersion,
        Object.hashAll(profiles),
        Object.hashAll(pantryItems),
        hasPantryItems,
        locale,
        themeMode,
        offlineMode,
        trialActivated,
        exportedAt?.toUtc(),
      );
}

/// Pure, deterministic codec for exporting and importing validated LabelIQ
/// household profile backups (`schemaVersion: 1`).
abstract final class ProfileBackupCodec {
  /// Currently supported backup schema version.
  static const int currentSchemaVersion = 1;

  /// Encodes a [ProfileBackupSnapshot] as a validated JSON string.
  ///
  /// Throws [ProfileBackupException] if [snapshot] violates schema invariants
  /// (unsupported version, empty profiles, or duplicate IDs).
  static String encode(
    ProfileBackupSnapshot snapshot, {
    bool pretty = true,
    bool includeEmptyPantry = true,
  }) {
    _validateSnapshotForEncoding(snapshot);
    final Map<String, dynamic> map = snapshot.toJson(
      includeEmptyPantry: includeEmptyPantry,
    );
    return pretty
        ? const JsonEncoder.withIndent('  ').convert(map)
        : jsonEncode(map);
  }

  /// Builds a canonical JSON map directly from raw application state fields.
  static Map<String, dynamic> toJsonMap({
    required List<HealthProfile> profiles,
    List<PantryItem> pantryItems = const <PantryItem>[],
    AppLocale? locale,
    ThemeMode? themeMode,
    bool? offlineMode,
    bool? trialActivated,
    DateTime? exportedAt,
  }) {
    final ProfileBackupSnapshot snapshot = ProfileBackupSnapshot(
      schemaVersion: currentSchemaVersion,
      profiles: List<HealthProfile>.unmodifiable(profiles),
      pantryItems: List<PantryItem>.unmodifiable(pantryItems),
      hasPantryItems: true,
      locale: locale,
      themeMode: themeMode,
      offlineMode: offlineMode,
      trialActivated: trialActivated,
      exportedAt: exportedAt,
    );
    _validateSnapshotForEncoding(snapshot);
    return snapshot.toJson();
  }

  /// Decodes and strictly validates a `schemaVersion: 1` JSON backup payload.
  ///
  /// Throws [ProfileBackupException] (a [FormatException] subtype) on empty
  /// input, malformed JSON, unsupported schema versions, invalid fields, or
  /// duplicate profile/pantry identifiers.
  static ProfileBackupSnapshot decode(String rawJson) {
    final String trimmed = rawJson.trim();
    if (trimmed.isEmpty) {
      throw const ProfileBackupException(
        ProfileBackupErrorCode.emptyPayload,
        'Backup payload is empty.',
      );
    }

    final Object? decoded;
    try {
      decoded = jsonDecode(trimmed);
    } on FormatException catch (error) {
      throw ProfileBackupException(
        ProfileBackupErrorCode.invalidJson,
        'Malformed JSON payload: ${error.message}',
        rawJson,
        error.offset,
      );
    }

    if (decoded is! Map) {
      throw const ProfileBackupException(
        ProfileBackupErrorCode.invalidRoot,
        'Backup root must be a JSON object.',
      );
    }
    final Map<String, dynamic> root = decoded is Map<String, dynamic>
        ? decoded
        : Map<String, dynamic>.from(decoded);

    final Object? rawVersion = root['schemaVersion'];
    if (rawVersion is! int || rawVersion != currentSchemaVersion) {
      throw ProfileBackupException(
        ProfileBackupErrorCode.unsupportedSchemaVersion,
        'Unsupported backup schemaVersion: $rawVersion (expected $currentSchemaVersion).',
      );
    }

    final DateTime? exportedAt = _parseOptionalTimestamp(root, 'exportedAt');
    final AppLocale? locale = _parseOptionalLocale(root, 'locale');
    final ThemeMode? themeMode = _parseOptionalThemeMode(root, 'themeMode');
    final bool? offlineMode = _parseOptionalBool(root, 'offlineMode');
    final bool? trialActivated = _parseOptionalBool(root, 'trialActivated');

    final List<HealthProfile> profiles = _parseProfiles(root);
    final _PantryParseResult pantryResult = _parseOptionalPantryItems(root);

    return ProfileBackupSnapshot(
      schemaVersion: currentSchemaVersion,
      profiles: profiles,
      pantryItems: pantryResult.items,
      hasPantryItems: pantryResult.present,
      locale: locale,
      themeMode: themeMode,
      offlineMode: offlineMode,
      trialActivated: trialActivated,
      exportedAt: exportedAt,
    );
  }

  /// Attempts to decode [rawJson], returning `null` if validation fails.
  static ProfileBackupSnapshot? tryDecode(String rawJson) {
    try {
      return decode(rawJson);
    } on ProfileBackupException {
      return null;
    }
  }

  static void _validateSnapshotForEncoding(ProfileBackupSnapshot snapshot) {
    if (snapshot.schemaVersion != currentSchemaVersion) {
      throw ProfileBackupException(
        ProfileBackupErrorCode.unsupportedSchemaVersion,
        'Cannot encode unsupported schemaVersion ${snapshot.schemaVersion}.',
      );
    }
    if (snapshot.profiles.isEmpty) {
      throw const ProfileBackupException(
        ProfileBackupErrorCode.emptyProfiles,
        'Backup must contain at least one health profile.',
      );
    }

    final Set<String> seenProfileIds = <String>{};
    for (final HealthProfile profile in snapshot.profiles) {
      final String id = profile.id.trim();
      if (id.isEmpty) {
        throw const ProfileBackupException(
          ProfileBackupErrorCode.invalidProfile,
          'Profile id must not be empty.',
        );
      }
      if (!seenProfileIds.add(id)) {
        throw ProfileBackupException(
          ProfileBackupErrorCode.duplicateProfileId,
          'Duplicate profile id "$id" in backup.',
        );
      }
    }

    final Set<String> seenPantryIds = <String>{};
    for (final PantryItem item in snapshot.pantryItems) {
      final String id = item.id.trim();
      if (id.isEmpty) {
        throw const ProfileBackupException(
          ProfileBackupErrorCode.invalidPantryItem,
          'Pantry item id must not be empty.',
        );
      }
      if (!seenPantryIds.add(id)) {
        throw ProfileBackupException(
          ProfileBackupErrorCode.duplicatePantryItemId,
          'Duplicate pantry item id "$id" in backup.',
        );
      }
    }
  }

  static List<HealthProfile> _parseProfiles(Map<String, dynamic> root) {
    if (!root.containsKey('profiles') || root['profiles'] == null) {
      throw const ProfileBackupException(
        ProfileBackupErrorCode.missingProfiles,
        'Backup must include a "profiles" array.',
      );
    }
    final Object? rawProfiles = root['profiles'];
    if (rawProfiles is! List<dynamic>) {
      throw const ProfileBackupException(
        ProfileBackupErrorCode.invalidProfile,
        'Field "profiles" must be a JSON array.',
      );
    }
    if (rawProfiles.isEmpty) {
      throw const ProfileBackupException(
        ProfileBackupErrorCode.emptyProfiles,
        'Backup must contain at least one health profile.',
      );
    }

    final List<HealthProfile> profiles = <HealthProfile>[];
    final Set<String> seenIds = <String>{};

    for (int i = 0; i < rawProfiles.length; i++) {
      final Object? entry = rawProfiles[i];
      if (entry is! Map) {
        throw ProfileBackupException(
          ProfileBackupErrorCode.invalidProfile,
          'Profile entry at index $i must be a JSON object.',
        );
      }
      final Map<String, dynamic> entryMap = entry is Map<String, dynamic>
          ? entry
          : Map<String, dynamic>.from(entry);

      final HealthProfile profile;
      try {
        profile = HealthProfile.fromJson(entryMap);
      } on FormatException catch (error) {
        throw ProfileBackupException(
          ProfileBackupErrorCode.invalidProfile,
          'Invalid profile at index $i: ${error.message}',
        );
      }

      if (!seenIds.add(profile.id)) {
        throw ProfileBackupException(
          ProfileBackupErrorCode.duplicateProfileId,
          'Duplicate profile id "${profile.id}" in backup.',
        );
      }
      profiles.add(profile);
    }

    return List<HealthProfile>.unmodifiable(profiles);
  }

  static _PantryParseResult _parseOptionalPantryItems(
    Map<String, dynamic> root,
  ) {
    if (!root.containsKey('pantryItems') || root['pantryItems'] == null) {
      return const _PantryParseResult(
        present: false,
        items: <PantryItem>[],
      );
    }

    final Object? rawPantry = root['pantryItems'];
    if (rawPantry is! List<dynamic>) {
      throw const ProfileBackupException(
        ProfileBackupErrorCode.invalidPantryItem,
        'Field "pantryItems" must be a JSON array.',
      );
    }

    final List<PantryItem> items = <PantryItem>[];
    final Set<String> seenIds = <String>{};

    for (int i = 0; i < rawPantry.length; i++) {
      final Object? entry = rawPantry[i];
      if (entry is! Map) {
        throw ProfileBackupException(
          ProfileBackupErrorCode.invalidPantryItem,
          'Pantry item at index $i must be a JSON object.',
        );
      }
      final Map<String, dynamic> entryMap = entry is Map<String, dynamic>
          ? entry
          : Map<String, dynamic>.from(entry);

      final PantryItem item;
      try {
        item = PantryItem.fromJson(entryMap);
      } on FormatException catch (error) {
        throw ProfileBackupException(
          ProfileBackupErrorCode.invalidPantryItem,
          'Invalid pantry item at index $i: ${error.message}',
        );
      }

      if (!seenIds.add(item.id)) {
        throw ProfileBackupException(
          ProfileBackupErrorCode.duplicatePantryItemId,
          'Duplicate pantry item id "${item.id}" in backup.',
        );
      }
      items.add(item);
    }

    return _PantryParseResult(
      present: true,
      items: List<PantryItem>.unmodifiable(items),
    );
  }

  static AppLocale? _parseOptionalLocale(
    Map<String, dynamic> root,
    String key,
  ) {
    final Object? raw = root[key];
    if (raw == null) {
      return null;
    }
    if (raw is! String || raw.trim().isEmpty) {
      throw const ProfileBackupException(
        ProfileBackupErrorCode.invalidLocale,
        'Field "locale" must be a supported language code (fr, en, es, de).',
      );
    }
    final String primary =
        raw.trim().toLowerCase().split(RegExp(r'[-_]')).first;
    for (final AppLocale locale in AppLocale.values) {
      if (locale.code == primary) {
        return locale;
      }
    }
    throw ProfileBackupException(
      ProfileBackupErrorCode.invalidLocale,
      'Unsupported locale "$raw" in backup (expected fr, en, es, or de).',
    );
  }

  static ThemeMode? _parseOptionalThemeMode(
    Map<String, dynamic> root,
    String key,
  ) {
    final Object? raw = root[key];
    if (raw == null) {
      return null;
    }
    if (raw is! String) {
      throw const ProfileBackupException(
        ProfileBackupErrorCode.invalidThemeMode,
        'Field "themeMode" must be "light" or "dark".',
      );
    }
    switch (raw.trim().toLowerCase()) {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      default:
        throw ProfileBackupException(
          ProfileBackupErrorCode.invalidThemeMode,
          'Unsupported themeMode "$raw" in backup (expected "light" or "dark").',
        );
    }
  }

  static bool? _parseOptionalBool(Map<String, dynamic> root, String key) {
    final Object? raw = root[key];
    if (raw == null) {
      return null;
    }
    if (raw is! bool) {
      throw ProfileBackupException(
        ProfileBackupErrorCode.invalidBooleanField,
        'Field "$key" must be a boolean.',
      );
    }
    return raw;
  }

  static DateTime? _parseOptionalTimestamp(
    Map<String, dynamic> root,
    String key,
  ) {
    final Object? raw = root[key];
    if (raw == null) {
      return null;
    }
    if (raw is! String || raw.trim().isEmpty) {
      throw ProfileBackupException(
        ProfileBackupErrorCode.invalidTimestamp,
        'Field "$key" must be a valid ISO-8601 timestamp string.',
      );
    }
    try {
      return DateTime.parse(raw.trim()).toUtc();
    } on FormatException {
      throw ProfileBackupException(
        ProfileBackupErrorCode.invalidTimestamp,
        'Malformed ISO-8601 timestamp "$raw" in "$key".',
      );
    }
  }
}

class _PantryParseResult {
  const _PantryParseResult({
    required this.present,
    required this.items,
  });

  final bool present;
  final List<PantryItem> items;
}

bool _listEquals<T>(List<T> a, List<T> b) {
  if (identical(a, b)) {
    return true;
  }
  if (a.length != b.length) {
    return false;
  }
  for (int i = 0; i < a.length; i++) {
    if (a[i] != b[i]) {
      return false;
    }
  }
  return true;
}
