import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// Owner-scoped records for the personal future-planning workspace.
class FuturePlannerService {
  FuturePlannerService({FirebaseFirestore? firestore, FirebaseAuth? auth})
      : _db = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  final FirebaseFirestore _db;
  final FirebaseAuth _auth;

  String get _uid => _auth.currentUser?.uid ??
      (throw StateError('Sign in to manage your plans.'));

  CollectionReference<Map<String, dynamic>> get _plans =>
      _db.collection('users').doc(_uid).collection('futurePlans');

  Stream<List<Map<String, dynamic>>> watchPlans() => _plans
      .orderBy('updatedAt', descending: true)
      .snapshots()
      .map((snapshot) => snapshot.docs
          .map((doc) => <String, dynamic>{'id': doc.id, ...doc.data()})
          .toList(growable: false));

  Future<String> createPlan({
    required String title,
    required String category,
    String description = '',
  }) async {
    final cleanTitle = title.trim();
    final cleanDescription = description.trim();
    const categories = {'project', 'plot', 'planting', 'house', 'reminder'};
    if (cleanTitle.isEmpty || cleanTitle.length > 100) {
      throw ArgumentError('Enter a title between 1 and 100 characters.');
    }
    if (!categories.contains(category)) {
      throw ArgumentError('Unsupported plan category.');
    }
    if (cleanDescription.length > 1000) {
      throw ArgumentError('Description is too long.');
    }
    final doc = await _plans.add({
      'title': cleanTitle,
      'category': category,
      'description': cleanDescription,
      'status': 'planned',
      'progress': 0,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    return doc.id;
  }

  Future<String> createPlot({
    required String title,
    required double lengthMetres,
    required double widthMetres,
    String location = '',
    String notes = '',
  }) async {
    if (lengthMetres <= 0 || widthMetres <= 0 ||
        lengthMetres > 100000 || widthMetres > 100000) {
      throw ArgumentError('Enter valid plot dimensions in metres.');
    }
    if (location.trim().length > 160 || notes.trim().length > 1000) {
      throw ArgumentError('Plot details are too long.');
    }
    final cleanTitle = title.trim();
    if (cleanTitle.isEmpty || cleanTitle.length > 100) {
      throw ArgumentError('Enter a plot name between 1 and 100 characters.');
    }
    final area = lengthMetres * widthMetres;
    final doc = await _plans.add({
      'title': cleanTitle,
      'category': 'plot',
      'description': notes.trim(),
      'status': 'planned',
      'progress': 0,
      'lengthMetres': lengthMetres,
      'widthMetres': widthMetres,
      'areaSqMetres': area,
      'location': location.trim(),
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    return doc.id;
  }

  Future<void> updateProgress(String id, int progress) async {
    if (id.isEmpty || progress < 0 || progress > 100) {
      throw ArgumentError('Invalid plan progress.');
    }
    await _plans.doc(id).update({
      'progress': progress,
      'status': progress == 100 ? 'completed' : 'in_progress',
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> deletePlan(String id) async {
    if (id.isEmpty) throw ArgumentError('Invalid plan ID.');
    await _plans.doc(id).delete();
  }
}
