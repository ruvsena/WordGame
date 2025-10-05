// custom_game_header.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:word_game/Providers/score_provider.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';// custom_game_header.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:word_game/Providers/score_provider.dart';

class CustomGameHeader extends StatelessWidget {
  const CustomGameHeader({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<ScoreModel>(
      builder: (context, scoreModel, child) {
        if (scoreModel.isLoading) {
          return const CircularProgressIndicator(); // Yükleniyor...
        }

        return Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 20.0, horizontal: 16.0),
          color: Colors.white,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                children: [
                  const Icon(Icons.monetization_on, color: Colors.yellow, size: 30),
                  const SizedBox(height: 4),
                  Text(
                    scoreModel.totalGold.toString(),
                    style: const TextStyle(
                      color: Colors.black, // Beyaz arka plan üzerinde siyah renk
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              Column(
                children: [
                  const Icon(Icons.diamond, color: Colors.lightBlueAccent, size: 30),
                  const SizedBox(height: 4),
                  Text(
                    scoreModel.totalDiamond.toString(),
                    style: const TextStyle(
                      color: Colors.black, // Beyaz arka plan üzerinde siyah renk
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}