import 'dart:isolate';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_downloader/flutter_downloader.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';

class TelaDeAtualizacao extends StatefulWidget {
  final Map<String, dynamic> dadosVersao;
  const TelaDeAtualizacao({super.key, required this.dadosVersao});

  @override
  State<TelaDeAtualizacao> createState() => _TelaDeAtualizacaoState();
}

class _TelaDeAtualizacaoState extends State<TelaDeAtualizacao> {
  final ReceivePort _port = ReceivePort();
  double _progresso = 0.0;
  bool _aDescarregar = false;
  String? _idDaTarefa;
  DownloadTaskStatus _status = DownloadTaskStatus.undefined;

  @override
  void initState() {
    super.initState();
    IsolateNameServer.registerPortWithName(_port.sendPort, 'downloader_send_port');
    _port.listen((dynamic data) {
      String id = data[0];
      int statusValue = data[1];
      int progress = data[2];
      final status = DownloadTaskStatus.fromInt(statusValue);

      if (id == _idDaTarefa && mounted) {
        setState(() {
          _progresso = progress / 100;
          _status = status;
          if (status == DownloadTaskStatus.complete) {
            _aDescarregar = false;
            FlutterDownloader.open(taskId: id);
          } else if (status == DownloadTaskStatus.failed) {
            _aDescarregar = false;
          }
        });
      }
    });
    FlutterDownloader.registerCallback(downloadCallback);
  }
  
  // A CORREÇÃO ESTÁ AQUI
  @pragma('vm:entry-point')
  static void downloadCallback(String id, int status, int progress) {
    final SendPort? send = IsolateNameServer.lookupPortByName('downloader_send_port');
    send?.send([id, status, progress]);
  }

  @override
  void dispose() {
    IsolateNameServer.removePortNameMapping('downloader_send_port');
    super.dispose();
  }

  Future<void> _iniciarDownload() async {
    var status = await Permission.storage.request();
    if (!status.isGranted) {
       if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Permissão de armazenamento negada.')));
       return;
    }

    final urlString = widget.dadosVersao['urlApk'];
    if (urlString == null) return;
    
    setState(() {
      _aDescarregar = true;
      _progresso = 0.0;
    });

    final diretorio = await getExternalStorageDirectory();
    final idTarefa = await FlutterDownloader.enqueue(
      url: urlString,
      savedDir: diretorio!.path,
      fileName: 'vox_arcanum_v${widget.dadosVersao['versaoAtual']}.apk',
      showNotification: true,
      openFileFromNotification: true,
      requiresStorageNotLow: true,
    );
    if (mounted) setState(() => _idDaTarefa = idTarefa);
  }

  // NOVA FUNÇÃO para obter o texto do estado do download
  String _obterTextoEstado() {
    if (_status == DownloadTaskStatus.running) {
      return "A descarregar... (${(_progresso * 100).toStringAsFixed(0)}%)";
    }
    if (_status == DownloadTaskStatus.failed) {
      return "Falha no download. Tente novamente.";
    }
    if (_status == DownloadTaskStatus.complete) {
      return "Download concluído! A abrir instalador...";
    }
    return "A aguardar...";
  }


  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: () async => false,
      child: Scaffold(
        backgroundColor: const Color(0xFF0D0A1A),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Icon(Icons.system_update, color: Color(0xFFA972FF), size: 80),
                const SizedBox(height: 30),
                Text("Nova Versão Disponível!", textAlign: TextAlign.center, style: GoogleFonts.cinzel(fontSize: 28, color: Colors.white, fontWeight: FontWeight.bold)),
                const SizedBox(height: 10),
                Text("Versão ${widget.dadosVersao['versaoAtual']}", textAlign: TextAlign.center, style: GoogleFonts.lato(fontSize: 18, color: Colors.white70)),
                const SizedBox(height: 30),
                Text("O que há de novo:", style: GoogleFonts.cinzel(fontSize: 20, color: Colors.white)),
                const SizedBox(height: 10),
                Text(widget.dadosVersao['notasDaVersao'] ?? 'Sem notas.', style: GoogleFonts.lato(fontSize: 16, color: Colors.white70, height: 1.5)),
                const SizedBox(height: 40),
                if (_aDescarregar)
                  Column(
                    children: [
                      LinearProgressIndicator(
                        value: _progresso,
                        backgroundColor: const Color(0xFF1E1A3E),
                        valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFFA972FF)),
                      ),
                      const SizedBox(height: 10),
                      // MUDANÇA AQUI: Usando a nova função para mostrar o estado
                      Text(_obterTextoEstado(), style: GoogleFonts.lato(color: Colors.white70))
                    ],
                  )
                else
                  ElevatedButton(
                    onPressed: _iniciarDownload,
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      backgroundColor: const Color(0xFF6A4A9F),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                    ),
                    child: Text('Atualizar Agora', style: GoogleFonts.cinzel(fontSize: 18, color: Colors.white)),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

