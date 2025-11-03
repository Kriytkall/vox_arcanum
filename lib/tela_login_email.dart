import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_fonts/google_fonts.dart';

// --- Widgets de Apoio para o Estilo Arcano ---
class FundoArcano extends StatelessWidget {
  const FundoArcano({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF0D0A1A), Color(0xFF1E1A3E)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
      ),
    );
  }
}

// --- Tela de Login ATUALIZADA ---
class TelaLoginEmail extends StatefulWidget {
  const TelaLoginEmail({super.key});

  @override
  State<TelaLoginEmail> createState() => _TelaLoginEmailState();
}

class _TelaLoginEmailState extends State<TelaLoginEmail> {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  // MUDANÇA: Adicionado controlador para o nome
  final TextEditingController _controladorNome = TextEditingController();
  final TextEditingController _controladorEmail = TextEditingController();
  final TextEditingController _controladorSenha = TextEditingController();

  bool _estaCarregando = false;
  String _erro = '';
  // MUDANÇA: Adicionado estado para alternar entre login e registo
  bool _emModoLogin = true;

  @override
  void dispose() {
    _controladorNome.dispose();
    _controladorEmail.dispose();
    _controladorSenha.dispose();
    super.dispose();
  }

  Future<void> _submeterFormulario() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _estaCarregando = true;
      _erro = '';
    });

    try {
      if (_emModoLogin) {
        // Lógica de Login
        await _auth.signInWithEmailAndPassword(
          email: _controladorEmail.text.trim(),
          password: _controladorSenha.text.trim(),
        );
      } else {
        // Lógica de Registo
        UserCredential userCredential = await _auth.createUserWithEmailAndPassword(
          email: _controladorEmail.text.trim(),
          password: _controladorSenha.text.trim(),
        );

        await _firestore.collection("Utilizadores").doc(userCredential.user!.uid).set({
          'uid': userCredential.user!.uid,
          'email': _controladorEmail.text.trim(),
          'nome': _controladorNome.text.trim(),
          'isOnline': false,
          'lastSeen': FieldValue.serverTimestamp(),
          'fotoUrl': null,
        });
      }
    } on FirebaseAuthException catch (e) {
      setState(() {
        _erro = _traduzirErroAuth(e.code);
      });
    } finally {
      if (mounted) {
        setState(() {
          _estaCarregando = false;
        });
      }
    }
  }
  
  String _traduzirErroAuth(String code) {
    switch (code) {
      case 'invalid-email':
        return 'O formato do e-mail é inválido.';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'Credenciais arcanas inválidas.';
      case 'email-already-in-use':
        return 'Este e-mail já foi registado em nossos grimórios.';
      case 'weak-password':
        return 'A senha é muito fraca. Tente um encantamento mais forte.';
      default:
        return 'Um erro místico ocorreu. Tente novamente.';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          const FundoArcano(),
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                child: Padding(
                  padding: const EdgeInsets.all(24.0),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _construirTitulo(),
                        const SizedBox(height: 40),
                        // MUDANÇA: Campo de nome aparece apenas no modo de registo
                        if (!_emModoLogin) ...[
                          _construirCampoDeTexto(
                            controller: _controladorNome,
                            hintText: 'Seu Nome de Arcanista',
                            icon: Icons.person_outline,
                            validator: (value) {
                              if (value == null || value.trim().isEmpty) {
                                return 'Por favor, insira o seu nome.';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 20),
                        ],
                        _construirCampoDeTexto(
                          controller: _controladorEmail,
                          hintText: 'Seu E-mail Arcano',
                          icon: Icons.alternate_email,
                          validator: (value) {
                            if (value == null || value.trim().isEmpty || !value.contains('@')) {
                              return 'Por favor, insira um e-mail válido.';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 20),
                        _construirCampoDeTexto(
                          controller: _controladorSenha,
                          hintText: 'Sua Senha Secreta',
                          icon: Icons.key_rounded,
                          obscureText: true,
                          validator: (value) {
                            if (value == null || value.trim().isEmpty || value.length < 6) {
                              return 'A senha deve ter pelo menos 6 caracteres.';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 20),
                        if (_erro.isNotEmpty) _construirMensagemDeErro(),
                        const SizedBox(height: 20),
                        if (_estaCarregando)
                          const Center(child: CircularProgressIndicator(color: Color(0xFFA972FF)))
                        else
                          _construirBotoesDeAcao(),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _construirTitulo() {
    return Text(
      "Dinneer",
      textAlign: TextAlign.center,
      style: GoogleFonts.cinzel(
        color: Colors.white,
        fontSize: 42,
        fontWeight: FontWeight.bold,
        shadows: [
          const Shadow(blurRadius: 15.0, color: Color(0xFF8338EC)),
          const Shadow(blurRadius: 25.0, color: Color(0xFF3A86FF)),
        ],
      ),
    );
  }

  Widget _construirCampoDeTexto({
    required TextEditingController controller,
    required String hintText,
    required IconData icon,
    bool obscureText = false,
    required String? Function(String?) validator,
  }) {
    return TextFormField(
      controller: controller,
      obscureText: obscureText,
      style: GoogleFonts.lato(color: Colors.white),
      decoration: InputDecoration(
        hintText: hintText,
        hintStyle: GoogleFonts.lato(color: Colors.white54),
        prefixIcon: Icon(icon, color: const Color(0xFFA972FF)),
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
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: const BorderSide(color: Colors.redAccent, width: 1),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: const BorderSide(color: Colors.redAccent, width: 2),
        ),
      ),
      validator: validator,
    );
  }

  Widget _construirMensagemDeErro() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10.0),
      child: Text(
        _erro,
        style: GoogleFonts.lato(color: Colors.redAccent, fontWeight: FontWeight.bold),
        textAlign: TextAlign.center,
      ),
    );
  }

  Widget _construirBotoesDeAcao() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 16),
            backgroundColor: const Color(0xFF6A4A9F),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
          ),
          onPressed: _submeterFormulario,
          child: Text(
            _emModoLogin ? 'Entrar no Círculo' : 'Iniciar Inscrição',
            style: GoogleFonts.cinzel(fontSize: 16, color: Colors.white),
          ),
        ),
        const SizedBox(height: 12),
        // MUDANÇA: Botão para alternar entre os modos
        TextButton(
          onPressed: () {
            setState(() {
              _emModoLogin = !_emModoLogin;
              _formKey.currentState?.reset();
              _erro = '';
            });
          },
          child: Text(
            _emModoLogin ? 'Não tem uma conta? Registre-se' : 'Já tem uma conta? Faça login',
            style: GoogleFonts.lato(color: const Color(0xFFA972FF)),
          ),
        ),
      ],
    );
  }
}
