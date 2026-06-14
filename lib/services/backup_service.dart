import 'dart:convert';
import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:intl/intl.dart';

class BackupService {
  static final FirebaseFirestore _db = FirebaseFirestore.instance;

  /// Export all data as JSON and share it
  static Future<void> exportBackup() async {
    try {
      final data = await _collectAllData();
      final json = jsonEncode(data);
      final dir = await getApplicationDocumentsDirectory();
      final timestamp = DateFormat('yyyyMMdd_HHmm').format(DateTime.now());
      final path = '${dir.path}/wholesale_backup_$timestamp.json';
      final file = File(path)..createSync(recursive: true);
      file.writeAsStringSync(json);
      await Share.shareXFiles(
        [XFile(path)],
        text: 'Wholesale Manager Backup - $timestamp',
      );
    } catch (e) {
      debugPrint('Backup error: $e');
      rethrow;
    }
  }

  /// Restore data from a JSON backup file
  static Future<void> restoreBackup(String jsonPath) async {
    try {
      final file = File(jsonPath);
      if (!file.existsSync()) throw Exception('Backup file not found');
      final json = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;

      final batch = _db.batch();

      // Restore customers
      if (json['customers'] != null) {
        for (final c in (json['customers'] as List)) {
          final doc = _db.collection('customers').doc(c['id'] as String);
          batch.set(doc, c as Map<String, dynamic>);
        }
      }

      // Restore products
      if (json['products'] != null) {
        for (final p in (json['products'] as List)) {
          final doc = _db.collection('products').doc(p['id'] as String);
          batch.set(doc, p as Map<String, dynamic>);
        }
      }

      // Restore sales
      if (json['sales'] != null) {
        for (final s in (json['sales'] as List)) {
          final doc = _db.collection('sales').doc(s['id'] as String);
          batch.set(doc, s as Map<String, dynamic>);
        }
      }

      // Restore payments
      if (json['payments'] != null) {
        for (final pay in (json['payments'] as List)) {
          final doc = _db.collection('payments').doc(pay['id'] as String);
          batch.set(doc, pay as Map<String, dynamic>);
        }
      }

      await batch.commit();
    } catch (e) {
      debugPrint('Restore error: $e');
      rethrow;
    }
  }

  static Future<Map<String, dynamic>> _collectAllData() async {
    final futures = await Future.wait([
      _db.collection('customers').get(),
      _db.collection('products').get(),
      _db.collection('sales').get(),
      _db.collection('payments').get(),
    ]);

    return {
      'exportedAt': DateTime.now().toIso8601String(),
      'version': '1.0.0',
      'customers': futures[0].docs.map((d) => {...d.data(), 'id': d.id}).toList(),
      'products': futures[1].docs.map((d) => {...d.data(), 'id': d.id}).toList(),
      'sales': futures[2].docs.map((d) => {...d.data(), 'id': d.id}).toList(),
      'payments': futures[3].docs.map((d) => {...d.data(), 'id': d.id}).toList(),
    };
  }
}
