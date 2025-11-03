import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

class ServicoNotificacao {
  final FirebaseMessaging _fcm = FirebaseMessaging.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  Future<void> inicializarNotificacoes() async {
    // 1. Pedir permissão ao utilizador (iOS e Android mais recentes)
    await _fcm.requestPermission();

    // 2. Obter o token FCM para este dispositivo
    final token = await _fcm.getToken();
    debugPrint("---[Token FCM do Dispositivo]: $token");

    // 3. Salvar o token no documento do utilizador no Firestore
    if (token != null) {
      await _salvarTokenNoBancoDeDados(token);
    }

    // 4. Atualiza o token se ele for renovado pelo Firebase
    _fcm.onTokenRefresh.listen(_salvarTokenNoBancoDeDados);
  }

  Future<void> _salvarTokenNoBancoDeDados(String token) async {
    final user = _auth.currentUser;
    if (user == null) return;

    try {
      await _firestore.collection('Utilizadores').doc(user.uid).update({
        // Salva o token num campo chamado 'fcmToken'.
        // É importante que este campo exista no seu documento de utilizador.
        'fcmToken': token,
      });
      debugPrint("---[Serviço de Notificação]: Token FCM salvo com sucesso no Firestore.");
    } catch (e) {
      debugPrint("---[Serviço de Notificação]: Erro ao salvar token: $e");
    }
  }
}
 