import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class ServicoChat {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _firebaseAuth = FirebaseAuth.instance;
  
  /// Retorna um stream com todos os utilizadores para a lista de contatos.
  Stream<QuerySnapshot> obterStreamUtilizadores() {
    return _firestore.collection('Utilizadores').snapshots();
  }

  /// Retorna um stream com as salas de chat em que o utilizador atual participa.
  Stream<QuerySnapshot> obterSalasDeChat() {
    final uid = _firebaseAuth.currentUser!.uid;
    return _firestore
        .collection('salas_de_chat')
        .where('membros', arrayContains: uid)
        .snapshots();
  }

  /// Envia uma nova mensagem para uma sala de chat privada ou para o chat geral.
  Future<void> enviarMensagem(String mensagem, String? idReceptor) async {
    final String idUtilizadorAtual = _firebaseAuth.currentUser!.uid;
    final String emailUtilizadorAtual = _firebaseAuth.currentUser!.email!;
    final Timestamp dataHora = Timestamp.now();

    String nomeUtilizadorAtual = emailUtilizadorAtual;
    DocumentSnapshot userDoc = await _firestore.collection('Utilizadores').doc(idUtilizadorAtual).get();
    if (userDoc.exists) {
      final data = userDoc.data() as Map<String, dynamic>;
      if (data.containsKey('nome') && data['nome'] != null && data['nome'].trim().isNotEmpty) {
          nomeUtilizadorAtual = data['nome'];
      }
    }

    final Map<String, dynamic> novaMensagem = {
      'idRemetente': idUtilizadorAtual,
      'emailRemetente': emailUtilizadorAtual,
      'nomeRemetente': nomeUtilizadorAtual,
      'mensagem': mensagem,
      'dataHora': dataHora,
    };

    // Se não houver idReceptor, envia para o chat geral.
    if (idReceptor == null) {
      await _firestore.collection('mensagens_chat_geral').add(novaMensagem);
      return;
    }

    // Lógica para chat privado
    List<String> ids = [idUtilizadorAtual, idReceptor];
    ids.sort(); // Garante que o ID da sala seja sempre o mesmo para os dois utilizadores.
    String idSalaChat = ids.join('_');

    // Adiciona a nova mensagem à subcoleção de mensagens da sala.
    await _firestore
        .collection('salas_de_chat')
        .doc(idSalaChat)
        .collection('mensagens')
        .add(novaMensagem);

    // Atualiza os metadados da sala de chat (última mensagem).
    await _firestore.collection('salas_de_chat').doc(idSalaChat).set({
      'membros': ids,
      'ultimaMensagem': mensagem,
      'ultimaMensagemDataHora': dataHora,
    }, SetOptions(merge: true));
  }

  /// Obtém um lote de mensagens para paginação (carregamento infinito).
  Future<List<DocumentSnapshot>> obterLoteDeMensagens(
      String? idReceptor, DocumentSnapshot? ultimoDocumento) async {
    const int limite = 20;
    Query query;

    if (idReceptor == null) {
      // Chat Geral
      query = _firestore.collection('mensagens_chat_geral');
    } else {
      // Chat Privado
      final String idUtilizadorAtual = _firebaseAuth.currentUser!.uid;
      List<String> ids = [idUtilizadorAtual, idReceptor];
      ids.sort();
      String idSalaChat = ids.join('_');
      query = _firestore
          .collection('salas_de_chat')
          .doc(idSalaChat)
          .collection('mensagens');
    }

    query = query.orderBy('dataHora', descending: true);

    if (ultimoDocumento != null) {
      query = query.startAfterDocument(ultimoDocumento);
    }

    final snapshot = await query.limit(limite).get();
    return snapshot.docs;
  }

  /// Retorna um stream para ouvir apenas as novas mensagens que chegam.
  Stream<QuerySnapshot> obterStreamDeNovasMensagens(String? idReceptor, Timestamp dataHoraUltimaMensagem) {
    Query query;
    if (idReceptor == null) {
      // Chat Geral
      query = _firestore.collection('mensagens_chat_geral');
    } else {
      // Chat Privado
      final String idUtilizadorAtual = _firebaseAuth.currentUser!.uid;
      List<String> ids = [idUtilizadorAtual, idReceptor];
      ids.sort();
      String idSalaChat = ids.join('_');
      query = _firestore
          .collection('salas_de_chat')
          .doc(idSalaChat)
          .collection('mensagens');
    }

    return query
        .orderBy('dataHora', descending: true)
        .where('dataHora', isGreaterThan: dataHoraUltimaMensagem)
        .snapshots();
  }
}
