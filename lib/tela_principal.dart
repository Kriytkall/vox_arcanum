import 'dart:math';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:vox_arcanum/servico_chat.dart';
import 'package:vox_arcanum/tela_de_chat.dart';

class CabecalhoArcano extends StatelessWidget {
  final VoidCallback onDeslogar;
  const CabecalhoArcano({super.key, required this.onDeslogar});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          IconButton(
            onPressed: () {},
            icon: const Icon(Icons.search, color: Colors.transparent, size: 28),
          ),
          Text(
            "Dinneer",
            style: GoogleFonts.cinzel(
              color: Colors.white,
              fontSize: 26,
              fontWeight: FontWeight.bold,
              shadows: [
                const Shadow(blurRadius: 10.0, color: Color(0xFF8338EC)),
              ],
            ),
          ),
          IconButton(
            onPressed: onDeslogar,
            icon: const Icon(Icons.exit_to_app, color: Color(0xFFA972FF), size: 28),
            tooltip: 'Sair',
          ),
        ],
      ),
    );
  }
}

class TelaPrincipal extends StatefulWidget {
  const TelaPrincipal({super.key});

  @override
  State<TelaPrincipal> createState() => _TelaPrincipalState();
}

class _TelaPrincipalState extends State<TelaPrincipal> with AutomaticKeepAliveClientMixin {
  final ServicoChat _servicoChat = ServicoChat();
  final FirebaseAuth _auth = FirebaseAuth.instance;

  @override
  bool get wantKeepAlive => true;

  void _deslogar() {
    _auth.signOut();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);

    return Scaffold(
      backgroundColor: const Color(0xFF0D0A1A),
      body: SafeArea(
        child: Column(
          children: [
            CabecalhoArcano(onDeslogar: _deslogar),
            _construirItemChatGeral(context),
            const Divider(color: Colors.white12, height: 1, indent: 20, endIndent: 20),
            Expanded(
              child: _construirListaDeConversasPrivadas(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _construirListaDeConversasPrivadas() {
    return StreamBuilder<QuerySnapshot>(
      stream: _servicoChat.obterSalasDeChat(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator(color: Color(0xFFA972FF)));
        }
        if (snapshot.hasError) {
          return Center(child: Text("Erro: ${snapshot.error}", style: GoogleFonts.lato(color: Colors.red)));
        }

        var docs = snapshot.data?.docs ?? [];

        if (docs.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(20.0),
              child: Text(
                "Nenhum portal de conversa aberto...\nInvoque uma conversa na próxima aba!",
                textAlign: TextAlign.center,
                style: GoogleFonts.cinzel(color: Colors.white54, fontSize: 16, height: 1.5),
              ),
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.only(top: 10),
          itemCount: docs.length,
          itemBuilder: (context, index) {
            final salaData = docs[index].data() as Map<String, dynamic>;
            return _construirItemDeConversa(context, salaData);
          },
        );
      },
    );
  }

  Widget _construirItemChatGeral(BuildContext context) {
    return ListTile(
      leading: const CircleAvatar(
        radius: 28,
        backgroundColor: Color(0xFF3D3B8E),
        child: Icon(Icons.group_work, color: Color(0xFFA972FF)),
      ),
      title: Text(
        "Grande Salão",
        style: GoogleFonts.cinzel(fontWeight: FontWeight.bold, color: Colors.white, fontSize: 16),
      ),
      subtitle: Text(
        "Converse com todos os arcanistas",
        style: GoogleFonts.lato(color: Colors.white70),
      ),
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => const TelaDeChat(
              idReceptor: null,
              emailReceptor: "Grande Salão",
            ),
          ),
        );
      },
    );
  }

  Widget _construirItemDeConversa(BuildContext context, Map<String, dynamic> salaData) {
    final List<dynamic> membros = salaData['membros'];
    final idOutroUtilizador = membros.firstWhere((id) => id != _auth.currentUser!.uid, orElse: () => '');

    if (idOutroUtilizador.isEmpty) return const SizedBox.shrink();

    // MUDANÇA: Trocado FutureBuilder por StreamBuilder para ouvir em tempo real.
    return StreamBuilder<DocumentSnapshot>(
      // MUDANÇA: Usando .snapshots() para obter um stream de dados.
      stream: FirebaseFirestore.instance.collection('Utilizadores').doc(idOutroUtilizador).snapshots(),
      builder: (context, userSnapshot) {
        // MUDANÇA: A verificação de 'waiting' é mais útil aqui.
        if (userSnapshot.connectionState == ConnectionState.waiting) {
          // Mostra um esqueleto de UI enquanto carrega.
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
            child: Row(
              children: [
                CircleAvatar(radius: 28, backgroundColor: Colors.grey[800]),
                const SizedBox(width: 16),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(height: 16, width: 120, color: Colors.grey[800]),
                    const SizedBox(height: 8),
                    Container(height: 12, width: 180, color: Colors.grey[800]),
                  ],
                )
              ],
            ),
          );
        }
        if (!userSnapshot.hasData || !userSnapshot.data!.exists) {
          // Utilizador não encontrado, pode acontecer se a conta for apagada.
          return const SizedBox.shrink();
        }
        
        final dadosOutroUtilizador = userSnapshot.data!.data() as Map<String, dynamic>;
        final String nome = dadosOutroUtilizador['nome'] ?? dadosOutroUtilizador['email'] ?? 'Arcanista';
        final String? fotoUrl = dadosOutroUtilizador['fotoUrl'];
        final Color randomColor = Colors.primaries[nome.hashCode % Colors.primaries.length].withOpacity(0.5);
        final bool isOnline = dadosOutroUtilizador['isOnline'] ?? false;

        return ListTile(
          leading: Stack(
            children: [
              CircleAvatar(
                radius: 28,
                backgroundColor: randomColor,
                backgroundImage: fotoUrl != null ? NetworkImage(fotoUrl) : null,
                child: fotoUrl == null
                    ? Icon(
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
            salaData['ultimaMensagem'] ?? 'O éter está silencioso...',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.lato(color: Colors.white70),
          ),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => TelaDeChat(
                  idReceptor: dadosOutroUtilizador['uid'],
                  emailReceptor: nome,
                  fotoUrlReceptor: fotoUrl,
                ),
              ),
            );
          },
        );
      },
    );
  }
}
