import 'package:animated_bottom_navigation_bar/animated_bottom_navigation_bar.dart';
import 'package:vox_arcanum/servico_presenca.dart';
import 'package:vox_arcanum/tela_de_perfil.dart';
import 'package:vox_arcanum/tela_de_utilizadores.dart';
import 'package:vox_arcanum/tela_principal.dart';
import 'package:flutter/material.dart';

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

class TelaNavegacao extends StatefulWidget {
  const TelaNavegacao({super.key});

  @override
  State<TelaNavegacao> createState() => _TelaNavegacaoState();
}

class _TelaNavegacaoState extends State<TelaNavegacao> {
  int _bottomNavIndex = 0;
  late PageController _pageController;
  // MUDANÇA: Instanciar o serviço de presença
  final ServicoPresenca _servicoPresenca = ServicoPresenca();

  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: _bottomNavIndex);
    _servicoPresenca.inicializarPresenca();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  final iconList = <IconData>[
    Icons.forum_rounded,
    Icons.group_add_rounded,
    Icons.account_circle_rounded,
  ];

  final List<Widget> _telas = [
    const TelaPrincipal(),
    const TelaDeUtilizadores(),
    const TelaDePerfil(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          const FundoArcano(),
          PageView(
            controller: _pageController,
            children: _telas,
            onPageChanged: (index) {
              setState(() {
                _bottomNavIndex = index;
              });
            },
          ),
        ],
      ),
      bottomNavigationBar: AnimatedBottomNavigationBar.builder(
        itemCount: iconList.length,
        tabBuilder: (int index, bool isActive) {
          final color = isActive ? const Color(0xFFA972FF) : Colors.white54;
          return SizedBox(
            width: 60,
            height: 60,
            child: Stack(
              alignment: Alignment.center,
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  curve: Curves.easeInOut,
                  width: isActive ? 52 : 0,
                  height: isActive ? 52 : 0,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: const Color(0xFF8338EC).withOpacity(0.25),
                  ),
                ),
                Icon(
                  iconList[index],
                  size: 28,
                  color: color,
                ),
              ],
            ),
          );
        },
        activeIndex: _bottomNavIndex,
        onTap: (index) {
          setState(() => _bottomNavIndex = index);
          _pageController.animateToPage(
            index,
            duration: const Duration(milliseconds: 400),
            curve: Curves.easeInOut,
          );
        },
        backgroundColor: const Color(0xFF14112A),
        splashColor: const Color(0xFF8338EC),
        splashSpeedInMilliseconds: 300,
        gapLocation: GapLocation.none,
        notchSmoothness: NotchSmoothness.softEdge,
        height: 65,
      ),
    );
  }
}
