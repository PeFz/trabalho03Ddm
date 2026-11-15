import 'package:flutter/material.dart';

/// Renderizador visual de alta fidelidade para fotos de pertences acadêmicos
/// Funciona 100% offline com ilustrações ricas e também suporta URLs HTTP.
class ItemImageWidget extends StatelessWidget {
  final String imageKey;
  final double width;
  final double height;
  final double borderRadius;

  const ItemImageWidget({
    super.key,
    required this.imageKey,
    this.width = 76,
    this.height = 76,
    this.borderRadius = 14,
  });

  static const List<({String key, String label, IconData icon})> galeriaOpcoes =
      [
    (
      key: 'calculadora',
      label: 'Calculadora Científica',
      icon: Icons.calculate_rounded
    ),
    (
      key: 'mochila',
      label: 'Mochila / Bolsa',
      icon: Icons.backpack_rounded
    ),
    (
      key: 'garrafa',
      label: 'Garrafa Térmica',
      icon: Icons.water_drop_rounded
    ),
    (
      key: 'chaveiro',
      label: 'Chaveiro / Chaves',
      icon: Icons.key_rounded
    ),
    (
      key: 'fone',
      label: 'Fone de Ouvido',
      icon: Icons.headphones_rounded
    ),
    (
      key: 'guardachuva',
      label: 'Guarda-chuva',
      icon: Icons.umbrella_rounded
    ),
    (
      key: 'caderno',
      label: 'Caderno / Livro',
      icon: Icons.menu_book_rounded
    ),
    (
      key: 'oculos',
      label: 'Óculos / Estojo',
      icon: Icons.visibility_rounded
    ),
    (
      key: 'documento',
      label: 'Carteirinha / Documento',
      icon: Icons.badge_rounded
    ),
    (
      key: 'eletronico',
      label: 'Notebook / Carregador',
      icon: Icons.laptop_chromebook_rounded
    ),
  ];

  @override
  Widget build(BuildContext context) {
    if (imageKey.startsWith('http://') || imageKey.startsWith('https://')) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius),
        child: Image.network(
          imageKey,
          width: width,
          height: height,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => _buildArtisticScene(),
        ),
      );
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: SizedBox(
        width: width,
        height: height,
        child: _buildArtisticScene(),
      ),
    );
  }

  Widget _buildArtisticScene() {
    final config = _sceneConfig(imageKey);
    final isLarge = height > 130;

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: config.gradient,
        ),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Elementos decorativos de cena (bancada/mesa/luz de fundo)
          Positioned(
            right: -width * 0.15,
            top: -height * 0.15,
            child: Container(
              width: height * 0.75,
              height: height * 0.75,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.22),
              ),
            ),
          ),
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            height: height * 0.34,
            child: Container(
              decoration: BoxDecoration(
                color: config.surfaceColor.withValues(alpha: 0.45),
              ),
            ),
          ),
          // Sombra suave do objeto na bancada
          Positioned(
            bottom: height * 0.16,
            child: Container(
              width: isLarge ? 110 : 42,
              height: isLarge ? 14 : 7,
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(30),
              ),
            ),
          ),
          // Objeto ilustrado em destaque
          _buildDetailedObject(config, isLarge),
        ],
      ),
    );
  }

  Widget _buildDetailedObject(_SceneStyle config, bool isLarge) {
    if (imageKey == 'calculadora') {
      // Ilustração realista da Calculadora Científica Casio fx-82MS dos protótipos 1 e 3
      final w = isLarge ? 105.0 : 40.0;
      final h = isLarge ? 148.0 : 54.0;
      return Transform.rotate(
        angle: -0.18,
        child: Container(
          width: w,
          height: h,
          padding: EdgeInsets.all(isLarge ? 10 : 4),
          decoration: BoxDecoration(
            color: const Color(0xFF2D3748),
            borderRadius: BorderRadius.circular(isLarge ? 14 : 6),
            border: Border.all(
              color: const Color(0xFF4A5568),
              width: isLarge ? 2 : 1,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.28),
                blurRadius: isLarge ? 14 : 6,
                offset: const Offset(3, 5),
              ),
            ],
          ),
          child: Column(
            children: [
              // Visor LCD esverdeado com dígitos "123456789"
              Container(
                width: double.infinity,
                height: isLarge ? 30 : 11,
                padding: EdgeInsets.symmetric(horizontal: isLarge ? 6 : 2),
                alignment: Alignment.centerRight,
                decoration: BoxDecoration(
                  color: const Color(0xFFCBD5C0),
                  borderRadius: BorderRadius.circular(isLarge ? 4 : 2),
                ),
                child: Text(
                  '123456789',
                  style: TextStyle(
                    fontSize: isLarge ? 11 : 4.5,
                    fontWeight: FontWeight.w800,
                    fontFamily: 'monospace',
                    color: const Color(0xFF1A202C),
                  ),
                ),
              ),
              SizedBox(height: isLarge ? 8 : 3),
              // Grade de botões
              Expanded(
                child: GridView.count(
                  crossAxisCount: 4,
                  mainAxisSpacing: isLarge ? 4 : 1.5,
                  crossAxisSpacing: isLarge ? 4 : 1.5,
                  physics: const NeverScrollableScrollPhysics(),
                  children: List.generate(16, (index) {
                    final isAccent = index == 3 || index == 7;
                    return Container(
                      decoration: BoxDecoration(
                        color: isAccent
                            ? const Color(0xFFE53E3E)
                            : const Color(0xFFA0AEC0),
                        borderRadius: BorderRadius.circular(isLarge ? 3 : 1),
                      ),
                    );
                  }),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Container(
      padding: EdgeInsets.all(isLarge ? 22 : 11),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.85),
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: config.iconColor.withValues(alpha: 0.25),
            blurRadius: isLarge ? 18 : 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Icon(
        config.icon,
        size: isLarge ? 56 : 28,
        color: config.iconColor,
      ),
    );
  }

  _SceneStyle _sceneConfig(String key) {
    switch (key) {
      case 'calculadora':
        return const _SceneStyle(
          gradient: [Color(0xFFE2E8F0), Color(0xFFCBD5E1)],
          surfaceColor: Color(0xFFF8FAFC),
          iconColor: Color(0xFF1E293B),
          icon: Icons.calculate_rounded,
        );
      case 'garrafa':
        return const _SceneStyle(
          gradient: [Color(0xFFFDE68A), Color(0xFFD97706)],
          surfaceColor: Color(0xFF92400E),
          iconColor: Color(0xFF0369A1),
          icon: Icons.local_drink_rounded,
        );
      case 'chaveiro':
        return const _SceneStyle(
          gradient: [Color(0xFFF1F5F9), Color(0xFFCBD5E1)],
          surfaceColor: Color(0xFF94A3B8),
          iconColor: Color(0xFFB45309),
          icon: Icons.vpn_key_rounded,
        );
      case 'fone':
        return const _SceneStyle(
          gradient: [Color(0xFFE5E7EB), Color(0xFFD1D5DB)],
          surfaceColor: Color(0xFF9CA3AF),
          iconColor: Color(0xFF111827),
          icon: Icons.headphones_rounded,
        );
      case 'mochila':
        return const _SceneStyle(
          gradient: [Color(0xFFDBEAFE), Color(0xFFBFDBFE)],
          surfaceColor: Color(0xFF93C5FD),
          iconColor: Color(0xFF1E3A8A),
          icon: Icons.backpack_rounded,
        );
      case 'guardachuva':
        return const _SceneStyle(
          gradient: [Color(0xFFE0E7FF), Color(0xFFC7D2FE)],
          surfaceColor: Color(0xFFA5B4FC),
          iconColor: Color(0xFF312E81),
          icon: Icons.umbrella_rounded,
        );
      case 'caderno':
        return const _SceneStyle(
          gradient: [Color(0xFFDCFCE7), Color(0xFFBBF7D0)],
          surfaceColor: Color(0xFF86EFAC),
          iconColor: Color(0xFF065F46),
          icon: Icons.menu_book_rounded,
        );
      case 'oculos':
        return const _SceneStyle(
          gradient: [Color(0xFFFEF3C7), Color(0xFFFDE68A)],
          surfaceColor: Color(0xFFFCD34D),
          iconColor: Color(0xFF78350F),
          icon: Icons.visibility_rounded,
        );
      case 'documento':
        return const _SceneStyle(
          gradient: [Color(0xFFE0F2FE), Color(0xFFBAE6FD)],
          surfaceColor: Color(0xFF7DD3FC),
          iconColor: Color(0xFF0369A1),
          icon: Icons.badge_rounded,
        );
      default:
        return const _SceneStyle(
          gradient: [Color(0xFFEDE9FE), Color(0xFFDDD6FE)],
          surfaceColor: Color(0xFFC4B5FD),
          iconColor: Color(0xFF4C1D95),
          icon: Icons.devices_other_rounded,
        );
    }
  }
}

class _SceneStyle {
  final List<Color> gradient;
  final Color surfaceColor;
  final Color iconColor;
  final IconData icon;

  const _SceneStyle({
    required this.gradient,
    required this.surfaceColor,
    required this.iconColor,
    required this.icon,
  });
}
