import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class ScoreModel extends ChangeNotifier {

  int _totalGold = 0;
  int _totalDiamond = 0;
  bool _isLoading = true; // Yükleme durumu değişkeni

  int get totalGold => _totalGold;
  int get totalDiamond => _totalDiamond;
  bool get isLoading => _isLoading;

  Future<void> loadScoresFromDatabase({required String userId}) async {
    _isLoading = true; // Yükleme başladı
    notifyListeners();

    try {
      DocumentSnapshot userData = await FirebaseFirestore.instance.collection('users').doc(userId).get();

      if (userData.exists) {
        Map<String, dynamic> data = userData.data() as Map<String, dynamic>;
        _totalGold = data['totalGold'] ?? 0;
        _totalDiamond = data['totalDiamond'] ?? 0;
      } else {
        _totalGold = 0;
        _totalDiamond = 0;
      }
    } catch (e) {
      print("Puan yükleme hatası: $e");
      _totalGold = 0;
      _totalDiamond = 0;
    } finally {
      _isLoading = false; // Yükleme bitti
      notifyListeners();
    }
  }
  // Oyundan gelen puanları ekleme ve kaydetme metodu
  Future<void> addPoints({required int gold, required int diamond}) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    // Firebase'deki puanları güncelleyin
    await FirebaseFirestore.instance.collection('users').doc(user.uid).set({
      'totalGold': FieldValue.increment(gold),
      'totalDiamond': FieldValue.increment(diamond),
      'lastUpdated': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    // Yerel değişkenleri güncelleyin
    _totalGold += gold;
    _totalDiamond += diamond;

    notifyListeners();
  }
}