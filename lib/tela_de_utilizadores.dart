import 'dart:math';
import 'package:vox_arcanum/servico_chat.dart';
import 'package:vox_arcanum/tela_de_chat.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
// MUDANÇA: Importação do pacote para cache de imagens.
import 'package:cached_network_image/cached_network_image.dart';

class TelaDeUtilizadores extends StatefulWidget {
  const TelaDeUtilizadores({super.key});

  @override
  State<TelaDeUtilizadores> createState() => _TelaDeUtilizadoresState();
}

class _TelaDeUtilizadoresState extends State<TelaDeUtilizadores> with AutomaticKeepAliveClientMixin {
  final ServicoChat _servicoChat = ServicoChat();
  final FirebaseAuth _auth = FirebaseAuth.instance;

  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);

    return Scaffold(
      backgroundColor: const Color(0xFF0D0A1A),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 10),
              child: Text(
                "Invocar Conversa",
                style: GoogleFonts.cinzel(
                  color: Colors.white,
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  shadows: [
                    const Shadow(blurRadius: 10.0, color: Color(0xFF8338EC)),
                  ],
                ),
              ),
            ),
            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream: _servicoChat.obterStreamUtilizadores(),
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return Center(child: Text("Erro etéreo: ${snapshot.error}", style: GoogleFonts.lato(color: Colors.redAccent)));
                  }
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator(color: Color(0xFFA972FF)));
                  }
                  
                  final currentUser = _auth.currentUser;
                  if (currentUser == null) return const SizedBox.shrink();
                  final users = snapshot.data!.docs.where((doc) => doc.id != currentUser.uid).toList();

                  if (users.isEmpty) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(25.0),
                        child: Text(
                          "Nenhum outro arcanista encontrado...",
                          textAlign: TextAlign.center,
                          style: GoogleFonts.cinzel(color: Colors.white54, fontSize: 16),
                        ),
                      ),
                    );
                  }
                  
                  return ListView.builder(
                    padding: const EdgeInsets.only(top: 10),
                    itemCount: users.length,
                    itemBuilder: (context, index) {
                      final userDoc = users[index];
                      final userData = userDoc.data() as Map<String, dynamic>;
                      return _construirItemUtilizador(userData, context);
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _construirItemUtilizador(Map<String, dynamic> userData, BuildContext context) {
    final String nome = userData['nome'] ?? userData['email'] ?? 'Arcanista anônimo';
    final String? fotoUrl = userData['fotoUrl'];
    final Color randomColor = Colors.primaries[nome.hashCode % Colors.primaries.length].withOpacity(0.5);
    final bool isOnline = userData['isOnline'] ?? false;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: ListTile(
        leading: Stack(
          children: [
            CircleAvatar(
              radius: 28,
              backgroundColor: randomColor,
              // MUDANÇA: Substituído NetworkImage por CachedNetworkImageProvider para ativar o cache.
              backgroundImage: fotoUrl != null ? CachedNetworkImageProvider(fotoUrl) : null,
              child: fotoUrl == null
                ? Icon(
                    // MUDANÇA: Ícone aleatório restaurado.
                    [Icons.star_border, Icons.shield_moon_outlined, Icons.auto_awesome, Icons.flare][Random().nextInt(4)],
                    color: Colors.white,
                  )
                : null,
            ),
            if (isOnline)
              Positioned(
                bottom: 0,
                right: 0,
                child: Container(
                  width: 15,
                  height: 15,
                  decoration: BoxDecoration(
                    color: Colors.green,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: const Color(0xFF0D0A1A),
                      width: 2,
                    ),
                  ),
                ),
              ),
          ],
        ),
        title: Text(
          nome,
          style: GoogleFonts.cinzel(fontWeight: FontWeight.bold, color: Colors.white, fontSize: 16),
        ),
        subtitle: Text(
          isOnline ? "Online" : "Offline",
          style: GoogleFonts.lato(color: isOnline ? Colors.green : Colors.white70),
        ),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => TelaDeChat(
                idReceptor: userData['uid'],
                emailReceptor: nome,
                fotoUrlReceptor: fotoUrl,
              ),
            ),
          );
        },
      ),
    );
  }
}
