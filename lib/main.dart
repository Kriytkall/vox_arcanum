import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_downloader/flutter_downloader.dart';
import 'package:vox_arcanum/tela_verificacao.dart';
import 'firebase_options.dart';

void main() async {
  // Garante que todos os bindings do Flutter foram inicializados
  // antes de qualquer código assíncrono ser executado.
  WidgetsFlutterBinding.ensureInitialized();

  // Inicializa o serviço de download de ficheiros em segundo plano.
  // Isto é essencial para a funcionalidade de atualização do APK.
  await FlutterDownloader.initialize(
    debug: true, // Defina como `false` para produção
    ignoreSsl: true, // Pode ser útil se o seu URL de download tiver problemas de SSL
  );

  // Inicializa a conexão com o Firebase usando as configurações
  // do seu ficheiro firebase_options.dart.
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // Inicia a aplicação Flutter.
  runApp(const MeuApp());
}

class MeuApp extends StatelessWidget {
  const MeuApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      // Título da aplicação
      title: 'Vox Arcanum',
      // Remove a faixa de "Debug" no canto superior direito
      debugShowCheckedModeBanner: false,
      // Define o tema visual da aplicação
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF6A4A9F)),
        useMaterial3: true,
      ),
      // Define a primeira tela a ser exibida.
      // A TelaDeVerificacao irá decidir se mostra a tela de atualização
      // ou se prossegue para o fluxo normal de login/autenticação.
      home: const TelaDeVerificacao(),
    );
  }
}
