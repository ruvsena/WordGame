import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

class UserProvider extends ChangeNotifier {
  User? _user;

  UserProvider() {
    // Uygulama başladığında kimlik doğrulama durumunu dinle
    FirebaseAuth.instance.authStateChanges().listen((user) {
      _user = user;
      notifyListeners(); // Oturum durumu değiştiğinde dinleyicilere bildir
    });
  }

  User? get user => _user;

  // E-posta ve şifre ile giriş yapma
  Future<void> signInWithEmailAndPassword(String email, String password) async {
    try {
      await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
    } on FirebaseAuthException catch (e) {
      throw e; // Hata durumunu yakalayıp sayfaya geri gönder
    }
  }

  // E-posta ve şifre ile yeni hesap oluşturma
  Future<void> signUpWithEmailAndPassword(String email, String password) async {
    try {
      await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
    } on FirebaseAuthException catch (e) {
      throw e;
    }
  }

  // Oturumu kapatma
  Future<void> signOut() async {
    await FirebaseAuth.instance.signOut();
  }
}