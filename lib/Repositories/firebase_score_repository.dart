// lib/services/firebase_score_repository.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class FirebaseScoreRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  Future<void> saveScores(int gold, int diamond) async {
    final user = _auth.currentUser;
    if (user == null) throw Exception('Kullanıcı giriş yapmamış');

    await _firestore.collection('userScores').doc(user.uid).set({
      'gold': FieldValue.increment(gold),
      'diamond': FieldValue.increment(diamond),
      'lastUpdated': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<Map<String, int>> getScores() async {
    final user = _auth.currentUser;
    if (user == null) return {'gold': 0, 'diamond': 0};

    final doc = await _firestore.collection('userScores').doc(user.uid).get();
    return {
      'gold': doc.data()?['gold'] ?? 0,
      'diamond': doc.data()?['diamond'] ?? 0,
    };
  }

  Stream<Map<String, int>> get scoresStream {
    return _auth.authStateChanges().asyncExpand((user) {
      if (user == null) return Stream.value({'gold': 0, 'diamond': 0});
      return _firestore.collection('userScores').doc(user.uid).snapshots().map(
              (doc) => {
            'gold': doc.data()?['gold'] ?? 0,
            'diamond': doc.data()?['diamond'] ?? 0,
          });
    });
  }
}