import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:vox_arcanum/portal_auth.dart';
import 'package:vox_arcanum/tela_atualizacao.dart';

class TelaDeVerificacao extends StatefulWidget {
  const TelaDeVerificacao({super.key});

  @override
  State<TelaDeVerificacao> createState() => _TelaDeVerificacaoState();
}

class _TelaDeVerificacaoState extends State<TelaDeVerificacao> {
  @override
  void initState() {
    super.initState();
    _verificarVersao();
  }

  Future<void> _verificarVersao() async {
    try {
      // 1. Obter a versão atual da app instalada
      final PackageInfo info = await PackageInfo.fromPlatform();
      final String versaoInstalada = info.version;

      // --- DEBUG ---
      print("=============================================");
      print("APP INSTALADA: Versão lida do pubspec.yaml -> $versaoInstalada");
      // --- FIM DEBUG ---

      // 2. Obter a versão mais recente do Firestore
      final doc = await FirebaseFirestore.instance.collection('app_config').doc('versao_info').get();

      if (!doc.exists) {
        print("Documento 'versao_info' não encontrado no Firestore. A iniciar a app...");
        _navegarParaApp();
        return;
      }

      final data = doc.data()!;
      final String versaoMaisRecente = data['versaoAtual'] ?? '0.0.0';
      final bool atualizacaoObrigatoria = data['atualizacaoObrigatoria'] ?? false;
      
      // --- DEBUG ---
      print("FIRESTORE: Versão mais recente encontrada -> $versaoMaisRecente");
      print("FIRESTORE: Atualização é obrigatória? -> $atualizacaoObrigatoria");
      // --- FIM DEBUG ---

      // 3. Comparar as versões
      // A função compareTo retorna:
      // < 0 se a string for 'menor' (ex: "1.0.0" vs "1.0.1")
      // = 0 se as strings forem 'iguais'
      // > 0 se a string for 'maior'
      final comparacao = versaoInstalada.compareTo(versaoMaisRecente);
      
      // --- DEBUG ---
      print("COMPARAÇÃO: Resultado de '$versaoInstalada'.compareTo('$versaoMaisRecente') é $comparacao");
      print("=============================================");
      // --- FIM DEBUG ---

      if (atualizacaoObrigatoria && comparacao < 0) {
        // A versão instalada é mais antiga, força a atualização
        _mostrarTelaDeAtualizacao(data);
      } else {
        // A versão está atualizada ou a atualização não é obrigatória
        _navegarParaApp();
      }
    } catch (e) {
      print("Ocorreu um erro ao verificar a versão: $e. A iniciar a app...");
      _navegarParaApp();
    }
  }

  void _navegarParaApp() {
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (context) => const PortalAuth()),
    );
  }

  void _mostrarTelaDeAtualizacao(Map<String, dynamic> dadosVersao) {
     if (!mounted) return;
     Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (context) => TelaDeAtualizacao(dadosVersao: dadosVersao)),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Tela de loading inicial
    return const Scaffold(
      backgroundColor: Color(0xFF0D0A1A),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(color: Color(0xFFA972FF)),
            SizedBox(height: 20),
            Text(
              "A verificar grimórios...", 
              style: TextStyle(color: Colors.white54, fontSize: 16)
            ),
          ],
        ),
      ),
    );
  }
}