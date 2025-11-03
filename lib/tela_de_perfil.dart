import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:file_picker/file_picker.dart';

class TelaAdminVersao extends StatefulWidget {
  const TelaAdminVersao({super.key});

  @override
  State<TelaAdminVersao> createState() => _TelaAdminVersaoState();
}

class _TelaAdminVersaoState extends State<TelaAdminVersao> {
  final _controladorVersao = TextEditingController();
  final _controladorNotas = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  bool _estaCarregandoDados = true;
  bool _estaPublicando = false;
  
  // Variáveis para gerir o ficheiro APK
  File? _ficheiroApk;
  String? _nomeFicheiro;
  double? _progressoUpload;

  @override
  void initState() {
    super.initState();
    _carregarDadosAtuais();
  }

  @override
  void dispose() {
    _controladorVersao.dispose();
    _controladorNotas.dispose();
    super.dispose();
  }

  Future<void> _carregarDadosAtuais() async {
    try {
      final doc = await FirebaseFirestore.instance.collection('app_config').doc('versao_info').get();
      if (doc.exists && mounted) {
        final data = doc.data()!;
        _controladorVersao.text = data['versaoAtual'] ?? '';
        _controladorNotas.text = data['notasDaVersao'] ?? '';
      }
    } catch (e) {
      // Tratar erro
    } finally {
      if (mounted) setState(() => _estaCarregandoDados = false);
    }
  }

  Future<void> _selecionarApk() async {
    final resultado = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['apk'],
    );

    if (resultado != null && resultado.files.single.path != null) {
      setState(() {
        _ficheiroApk = File(resultado.files.single.path!);
        _nomeFicheiro = resultado.files.single.name;
      });
    }
  }

  Future<void> _publicarVersao() async {
    if (!_formKey.currentState!.validate()) return;
    if (_ficheiroApk == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Por favor, selecione um ficheiro APK.')));
      return;
    }

    setState(() {
      _estaPublicando = true;
      _progressoUpload = 0.0;
    });

    try {
      final versao = _controladorVersao.text.trim();
      final refStorage = FirebaseStorage.instance.ref('apks/vox_arcanum_v$versao.apk');
      final tarefaUpload = refStorage.putFile(_ficheiroApk!);

      tarefaUpload.snapshotEvents.listen((snapshot) {
        setState(() {
          _progressoUpload = snapshot.bytesTransferred / snapshot.totalBytes;
        });
      });

      await tarefaUpload;
      final urlDownload = await refStorage.getDownloadURL();

      await FirebaseFirestore.instance.collection('app_config').doc('versao_info').set({
        'versaoAtual': versao,
        'notasDaVersao': _controladorNotas.text.trim(),
        'urlApk': urlDownload,
        'atualizacaoObrigatoria': true,
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Nova versão publicada com sucesso!')));
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Erro ao publicar: $e')));
      }
    } finally {
      if (mounted) setState(() => _estaPublicando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0D0A1A),
      appBar: AppBar(
        title: Text('Gerir Versão da App', style: GoogleFonts.cinzel(color: Colors.white)),
        backgroundColor: const Color(0xFF1E1A3E),
        iconTheme: const IconThemeData(color: Color(0xFFA972FF)),
      ),
      body: _estaCarregandoDados
          ? const Center(child: CircularProgressIndicator(color: Color(0xFFA972FF)))
          : SingleChildScrollView(
              padding: const EdgeInsets.all(24.0),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextFormField(
                      controller: _controladorVersao,
                      decoration: _getDecoration('Versão Atual (ex: 1.0.3)'),
                      style: GoogleFonts.lato(color: Colors.white),
                      validator: (v) => v!.isEmpty ? 'Campo obrigatório' : null,
                    ),
                    const SizedBox(height: 20),
                    TextFormField(
                      controller: _controladorNotas,
                      decoration: _getDecoration('Notas da Versão'),
                      style: GoogleFonts.lato(color: Colors.white),
                      maxLines: 5,
                      validator: (v) => v!.isEmpty ? 'Campo obrigatório' : null,
                    ),
                    const SizedBox(height: 20),
                    _construirBotaoUploadApk(), // Botão de upload
                    const SizedBox(height: 40),
                    if (_estaPublicando)
                      LinearProgressIndicator(
                        value: _progressoUpload,
                        backgroundColor: const Color(0xFF1E1A3E),
                        valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFFA972FF)),
                      )
                    else
                      ElevatedButton(
                        onPressed: _publicarVersao,
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          backgroundColor: const Color(0xFF6A4A9F),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                        ),
                        child: Text('Publicar Nova Versão', style: GoogleFonts.cinzel(fontSize: 16, color: Colors.white)),
                      ),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _construirBotaoUploadApk() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        OutlinedButton.icon(
          icon: const Icon(Icons.upload_file, color: Color(0xFFA972FF)),
          label: Text('Selecionar APK', style: GoogleFonts.lato(color: const Color(0xFFA972FF))),
          onPressed: _selecionarApk,
          style: OutlinedButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
            side: const BorderSide(color: Color(0xFFA972FF)),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
          ),
        ),
        if (_nomeFicheiro != null)
          Padding(
            padding: const EdgeInsets.only(top: 8.0),
            child: Text(
              'Ficheiro: $_nomeFicheiro',
              style: GoogleFonts.lato(color: Colors.white70),
            ),
          ),
      ],
    );
  }

  InputDecoration _getDecoration(String label) {
    return InputDecoration(
      labelText: label,
      labelStyle: GoogleFonts.lato(color: Colors.white54),
      filled: true,
      fillColor: const Color(0xFF1E1A3E).withOpacity(0.8),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: BorderSide(color: const Color(0xFFA972FF).withOpacity(0.5)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: const BorderSide(color: Color(0xFFA972FF), width: 2),
      ),
    );
  }
}

// --- TELA DE PERFIL (Sem alterações, apenas inclui a chamada para a nova tela) ---
class TelaDePerfil extends StatefulWidget {
  const TelaDePerfil({super.key});

  @override
  State<TelaDePerfil> createState() => _TelaDePerfilState();
}

class _TelaDePerfilState extends State<TelaDePerfil> with AutomaticKeepAliveClientMixin {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;
  final ImagePicker _picker = ImagePicker();
  final TextEditingController _controladorNome = TextEditingController();
  File? _imagemSelecionada;
  bool _estaCarregandoSalvamento = false;

  @override
  bool get wantKeepAlive => true;

  Future<void> _pegarImagem() async {
    final XFile? imagem = await _picker.pickImage(source: ImageSource.gallery, imageQuality: 70);
    if (imagem != null) setState(() => _imagemSelecionada = File(imagem.path));
  }

  Future<void> _salvarPerfil() async {
    setState(() { _estaCarregandoSalvamento = true; });
    final user = _auth.currentUser;
    if (user == null) return;
    try {
      final userDoc = await _firestore.collection('Utilizadores').doc(user.uid).get();
      String? novaFotoUrl = userDoc.data()?['fotoUrl'];
      if (_imagemSelecionada != null) {
        final ref = _storage.ref().child('fotos_perfil').child('${user.uid}.jpg');
        await ref.putFile(_imagemSelecionada!);
        novaFotoUrl = await ref.getDownloadURL();
      }
      await _firestore.collection('Utilizadores').doc(user.uid).update({
        'nome': _controladorNome.text.trim(),
        'fotoUrl': novaFotoUrl,
      });
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Perfil atualizado!')));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Erro: $e')));
    } finally {
      if (mounted) setState(() { _estaCarregandoSalvamento = false; _imagemSelecionada = null; });
    }
  }

  @override
  void dispose() {
    _controladorNome.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return Scaffold(
      backgroundColor: const Color(0xFF0D0A1A),
      body: SafeArea(
        child: StreamBuilder<DocumentSnapshot>(
          stream: _firestore.collection('Utilizadores').doc(_auth.currentUser!.uid).snapshots(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting && !snapshot.hasData) {
              return const Center(child: CircularProgressIndicator(color: Color(0xFFA972FF)));
            }
            if (snapshot.hasError || !snapshot.hasData || !snapshot.data!.exists) {
              return const Center(child: Text('Erro ao carregar perfil.', style: TextStyle(color: Colors.white)));
            }
            final userData = snapshot.data!.data() as Map<String, dynamic>;
            final nome = userData['nome'] ?? '';
            final email = userData['email'] ?? 'E-mail não encontrado';
            final fotoUrl = userData['fotoUrl'];
            if (_controladorNome.text.isEmpty || _controladorNome.text != nome) {
              _controladorNome.text = nome;
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 20, 24, 10),
                  child: Text("Seu Perfil Arcano", style: GoogleFonts.cinzel(color: Colors.white, fontSize: 28, fontWeight: FontWeight.bold)),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(24.0),
                    child: Column(
                      children: [
                        _construirAvatar(fotoUrl),
                        const SizedBox(height: 30),
                        _construirCampoDeTexto(controller: _controladorNome, hintText: 'Seu nome de Arcanista', icon: Icons.person_outline),
                        const SizedBox(height: 20),
                        _construirInfoEmail(email),
                        const SizedBox(height: 40),
                        if (_estaCarregandoSalvamento)
                          const CircularProgressIndicator(color: Color(0xFFA972FF))
                        else
                          _construirBotaoSalvar(),
                        _construirBotaoAdmin(userData),
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _construirAvatar(String? fotoUrl) {
    ImageProvider<Object>? backgroundImage;
    if (_imagemSelecionada != null) backgroundImage = FileImage(_imagemSelecionada!);
    else if (fotoUrl != null) backgroundImage = CachedNetworkImageProvider(fotoUrl);
    return Stack(
      alignment: Alignment.bottomRight,
      children: [
        CircleAvatar(
          radius: 60,
          backgroundColor: const Color(0xFF1E1A3E),
          backgroundImage: backgroundImage,
          child: backgroundImage == null ? const Icon(Icons.camera_alt, size: 50, color: Color(0xFFA972FF)) : null,
        ),
        GestureDetector(
          onTap: _pegarImagem,
          child: const CircleAvatar(radius: 20, backgroundColor: Color(0xFFA972FF), child: Icon(Icons.edit, size: 20, color: Colors.white)),
        ),
      ],
    );
  }

  Widget _construirCampoDeTexto({required TextEditingController controller, required String hintText, required IconData icon}) {
    return TextField(
      controller: controller,
      style: GoogleFonts.lato(color: Colors.white),
      decoration: InputDecoration(
        hintText: hintText,
        hintStyle: GoogleFonts.lato(color: Colors.white54),
        prefixIcon: Icon(icon, color: const Color(0xFFA972FF)),
        filled: true,
        fillColor: const Color(0xFF1E1A3E).withOpacity(0.8),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide(color: const Color(0xFFA972FF).withOpacity(0.5))),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: const BorderSide(color: Color(0xFFA972FF), width: 2)),
      ),
    );
  }

  Widget _construirInfoEmail(String email) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(color: const Color(0xFF1E1A3E).withOpacity(0.8), borderRadius: BorderRadius.circular(15)),
      child: Row(
        children: [
          const Icon(Icons.alternate_email, color: Color(0xFFA972FF)),
          const SizedBox(width: 16),
          Expanded(child: Text(email, style: GoogleFonts.lato(color: Colors.white70, fontSize: 16))),
        ],
      ),
    );
  }

  Widget _construirBotaoSalvar() {
    return ElevatedButton(
      style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 40), backgroundColor: const Color(0xFF6A4A9F), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15))),
      onPressed: _salvarPerfil,
      child: Text('Salvar Alterações', style: GoogleFonts.cinzel(fontSize: 16, color: Colors.white)),
    );
  }
  
  Widget _construirBotaoAdmin(Map<String, dynamic> userData) {
    final bool ehAdmin = userData['isAdmin'] ?? false;
    if (!ehAdmin) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 20.0),
      child: OutlinedButton.icon(
        icon: const Icon(Icons.security, color: Colors.redAccent),
        label: Text('Painel de Admin', style: GoogleFonts.cinzel(fontSize: 16, color: Colors.redAccent)),
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 40),
          side: const BorderSide(color: Colors.redAccent),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        ),
        onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (context) => const TelaAdminVersao())),
      ),
    );
  }
}
