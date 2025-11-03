import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:vox_arcanum/servico_chat.dart';
import 'package:screen_protector/screen_protector.dart';

class FundoArcanoChat extends StatelessWidget {
  const FundoArcanoChat({super.key});
  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        image: DecorationImage(
          image: const AssetImage('assets/images/fundo2.png'),
          fit: BoxFit.cover,
          colorFilter: ColorFilter.mode(
            Colors.black.withOpacity(0.01),
            BlendMode.darken,
          ),
        ),
      ),
    );
  }
}

class BalaoDeMensagemArcano extends StatelessWidget {
  final String mensagem;
  final bool ehUtilizadorAtual;
  const BalaoDeMensagemArcano({super.key, required this.mensagem, required this.ehUtilizadorAtual});
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 18),
      margin: const EdgeInsets.symmetric(vertical: 5, horizontal: 10),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: ehUtilizadorAtual
              ? [const Color(0xFF4C3A7A), const Color(0xFF6A4A9F)]
              : [const Color(0xFF2A5298), const Color(0xFF1E3B70)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      borderRadius: BorderRadius.only(
        topLeft: const Radius.circular(20),
        topRight: const Radius.circular(20),
        bottomLeft: ehUtilizadorAtual ? const Radius.circular(20) : const Radius.circular(4),
        bottomRight: ehUtilizadorAtual ? const Radius.circular(4) : const Radius.circular(20),
      ),
      border: Border.all(
        color: ehUtilizadorAtual
            ? const Color(0xFFA972FF).withOpacity(0.5)
            : const Color(0xFF5A98D0).withOpacity(0.5),
        width: 1,
      ),
      boxShadow: [
        BoxShadow(
          color: ehUtilizadorAtual
              ? const Color(0xFF8338EC).withOpacity(0.3)
              : const Color(0xFF2A5298).withOpacity(0.3),
          blurRadius: 10,
          offset: const Offset(0, 4),
        ),
      ],
    ),
    child: Text(
      mensagem,
      style: GoogleFonts.lato(color: Colors.white, fontSize: 16),
    ),
  );
  }
}

// --- Tela de Chat ATUALIZADA com Novo Bloqueio de Screenshot ---
class TelaDeChat extends StatefulWidget {
  final String? idReceptor;
  final String emailReceptor;
  final String? fotoUrlReceptor;

  const TelaDeChat({
    super.key,
    required this.idReceptor,
    required this.emailReceptor,
    this.fotoUrlReceptor,
  });

  @override
  State<TelaDeChat> createState() => _TelaDeChatState();
}

class _TelaDeChatState extends State<TelaDeChat> {
  final TextEditingController _controladorMensagem = TextEditingController();
  final ServicoChat _servicoChat = ServicoChat();
  final FirebaseAuth _firebaseAuth = FirebaseAuth.instance;
  final ScrollController _scrollController = ScrollController();
  
  List<DocumentSnapshot> _mensagens = [];
  bool _carregamentoInicial = true;
  bool _estaCarregandoMais = false;
  bool _temMaisMensagens = true;
  DocumentSnapshot? _ultimoDocumento;
  StreamSubscription? _streamNovasMensagens;

  @override
  void initState() {
    super.initState();
    // MUDANÇA AQUI: Ativa o bloqueio ao entrar na tela.
    _ativarModoSeguro(); 
    
    _carregarMensagensIniciais();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    // MUDANÇA AQUI: Desativa o bloqueio ao sair da tela.
    _desativarModoSeguro();
    
    _controladorMensagem.dispose();
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    _streamNovasMensagens?.cancel();
    super.dispose();
  }

  Future<void> _ativarModoSeguro() async {
    await ScreenProtector.preventScreenshotOn();
  }

  Future<void> _desativarModoSeguro() async {
    await ScreenProtector.preventScreenshotOff();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >= _scrollController.position.maxScrollExtent - 100) {
      _carregarMaisMensagens();
    }
  }

  Future<void> _carregarMensagensIniciais() async {
    setState(() { _carregamentoInicial = true; });
    final loteInicial = await _servicoChat.obterLoteDeMensagens(widget.idReceptor, null);
    if (mounted) {
      setState(() {
        _mensagens = loteInicial;
        if (loteInicial.isNotEmpty) _ultimoDocumento = loteInicial.last;
        _temMaisMensagens = loteInicial.length == 20;
        _carregamentoInicial = false;
      });
    }
    _iniciarStreamDeNovasMensagens();
  }

  Future<void> _carregarMaisMensagens() async {
    if (_estaCarregandoMais || !_temMaisMensagens) return;
    setState(() { _estaCarregandoMais = true; });
    final novoLote = await _servicoChat.obterLoteDeMensagens(widget.idReceptor, _ultimoDocumento);
    if (mounted) {
      setState(() {
        _mensagens.addAll(novoLote);
        if (novoLote.isNotEmpty) _ultimoDocumento = novoLote.last;
        _temMaisMensagens = novoLote.length == 20;
        _estaCarregandoMais = false;
      });
    }
  }

  void _iniciarStreamDeNovasMensagens() {
    _streamNovasMensagens?.cancel();
    final dataHoraUltimaMensagem = _mensagens.isNotEmpty
        ? (_mensagens.first.data() as Map<String, dynamic>)['dataHora'] as Timestamp
        : Timestamp.now();
    _streamNovasMensagens = _servicoChat
        .obterStreamDeNovasMensagens(widget.idReceptor, dataHoraUltimaMensagem)
        .listen((snapshot) {
      for (var doc in snapshot.docs.reversed) {
        if (!_mensagens.any((m) => m.id == doc.id)) {
          if (mounted) setState(() => _mensagens.insert(0, doc));
        }
      }
    });
  }

  void _enviarMensagem() async {
    if (_controladorMensagem.text.isNotEmpty) {
      String texto = _controladorMensagem.text;
      _controladorMensagem.clear();
      await _servicoChat.enviarMensagem(texto, widget.idReceptor);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          const FundoArcanoChat(),
          SafeArea(
            child: Column(
              children: [
                _construirCabecalhoChat(),
                Expanded(
                  child: _carregamentoInicial
                      ? const Center(child: CircularProgressIndicator(color: Color(0xFFA972FF)))
                      : _construirListaDeMensagens(),
                ),
                _construirEntradaDeMensagem(),
                const SizedBox(height: 10),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _construirListaDeMensagens() {
    if (_mensagens.isEmpty) {
      return Center(
        child: Text(
          'Invoque a primeira mensagem...',
          style: GoogleFonts.cinzel(color: Colors.white54, fontSize: 16),
        ),
      );
    }
    return ListView.builder(
      controller: _scrollController,
      reverse: true,
      itemCount: _mensagens.length + (_estaCarregandoMais ? 1 : 0),
      itemBuilder: (context, index) {
        if (_estaCarregandoMais && index == _mensagens.length) {
          return const Padding(
            padding: EdgeInsets.all(16.0),
            child: Center(child: CircularProgressIndicator(color: Color(0xFFA972FF))),
          );
        }
        return _construirItemDeMensagem(_mensagens[index]);
      },
    );
  }

  Widget _construirCabecalhoChat() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 10, 10, 10),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.arrow_back_ios_new, color: Color(0xFFA972FF)),
            onPressed: () => Navigator.of(context).pop(),
          ),
          const SizedBox(width: 10),
          CircleAvatar(
            backgroundColor: const Color(0xFF3D3B8E),
            backgroundImage: widget.fotoUrlReceptor != null
                ? NetworkImage(widget.fotoUrlReceptor!)
                : null,
            child: widget.fotoUrlReceptor == null
                ? Icon(
                    widget.idReceptor == null ? Icons.group_work : Icons.shield_moon_outlined,
                    color: const Color(0xFFA972FF),
                  )
                : null,
          ),
          const SizedBox(width: 15),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.emailReceptor, // Usa o nome passado como parâmetro
                  style: GoogleFonts.cinzel(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
                if (widget.idReceptor != null)
                  StreamBuilder<DocumentSnapshot>(
                    stream: FirebaseFirestore.instance
                        .collection('Utilizadores')
                        .doc(widget.idReceptor)
                        .snapshots(),
                    builder: (context, snapshot) {
                      if (!snapshot.hasData || !snapshot.data!.exists) {
                        return const SizedBox.shrink();
                      }
                      final userData = snapshot.data!.data() as Map<String, dynamic>;
                      final bool isOnline = userData['isOnline'] ?? false;
                      
                      return Text(
                        isOnline ? "Online" : "Offline",
                        style: GoogleFonts.lato(
                          color: isOnline ? Colors.greenAccent : Colors.white54,
                          fontSize: 12,
                        ),
                      );
                    },
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _construirItemDeMensagem(DocumentSnapshot documento) {
    Map<String, dynamic> dados = documento.data() as Map<String, dynamic>;
    final utilizadorAtual = _firebaseAuth.currentUser;
    if (utilizadorAtual == null) return const SizedBox.shrink();
    bool ehUtilizadorAtual = dados['idRemetente'] == utilizadorAtual.uid;
    var alinhamento = ehUtilizadorAtual ? CrossAxisAlignment.end : CrossAxisAlignment.start;
    return Column(
      crossAxisAlignment: alinhamento,
      children: [
        if (widget.idReceptor == null && !ehUtilizadorAtual)
          Padding(
            padding: const EdgeInsets.only(left: 12, right: 12, top: 4),
            child: Text(
              dados['nomeRemetente'] ?? dados['emailRemetente'],
              style: GoogleFonts.lato(fontSize: 12, color: Colors.white38),
            ),
          ),
        BalaoDeMensagemArcano(
          mensagem: dados['mensagem'],
          ehUtilizadorAtual: ehUtilizadorAtual,
        ),
      ],
    );
  }

  Widget _construirEntradaDeMensagem() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0xFF1E1A3E).withOpacity(0.8),
          borderRadius: BorderRadius.circular(30),
          border: Border.all(color: const Color(0xFFA972FF).withOpacity(0.5)),
        ),
        child: Row(
          children: [
            Expanded(
              child: TextField(
                controller: _controladorMensagem,
                style: GoogleFonts.lato(color: Colors.white),
                decoration: InputDecoration(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 20),
                  hintText: 'Digite seu feitiço...',
                  hintStyle: GoogleFonts.lato(color: Colors.white54),
                  border: InputBorder.none,
                ),
                onSubmitted: (value) => _enviarMensagem(),
              ),
            ),
            IconButton(
              icon: const Icon(Icons.auto_fix_high, color: Color(0xFFA972FF)),
              onPressed: _enviarMensagem,
            ),
          ],
        ),
      ),
    );
  }
}