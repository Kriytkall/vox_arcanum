import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/foundation.dart';

class ServicoPresenca {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseDatabase _rtdb = FirebaseDatabase.instance;

  /// Inicializa o sistema de presença, gerenciando o status APENAS no Realtime Database.
  void inicializarPresenca() {
    final user = _auth.currentUser;
    if (user == null) return;

    final DatabaseReference statusRef = _rtdb.ref('status/${user.uid}');

    _rtdb.ref('.info/connected').onValue.listen((event) {
      if (event.snapshot.value == true) {
        // Define a ação a ser executada no servidor quando o cliente se desconectar.
        statusRef.onDisconnect().set({
          'isOnline': false,
          'lastSeen': ServerValue.timestamp,
        }).then((_) {
          // Se a ação de desconexão for definida com sucesso, marca como online.
          statusRef.set({
            'isOnline': true,
            'lastSeen': ServerValue.timestamp,
          });
        });
      }
    });
  }

  /// Define manualmente o status do utilizador como offline no Realtime Database.
  Future<void> definirOffline() async {
    final user = _auth.currentUser;
    if (user == null) return;

    final DatabaseReference statusRef = _rtdb.ref('status/${user.uid}');

    try {
      await statusRef.set({
        'isOnline': false,
        'lastSeen': ServerValue.timestamp,
      });
    } catch (e) {
      debugPrint("---[Serviço de Presença]: ERRO ao definir status offline: $e");
    }
  }
}
