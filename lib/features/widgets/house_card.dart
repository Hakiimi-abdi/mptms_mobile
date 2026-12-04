import 'package:material_ui/material_ui.dart';
import 'package:mptms_mobile/core/constants/property_options.dart';
import 'package:mptms_mobile/core/theme/app_theme.dart';
import 'package:mptms_mobile/features/models/property.dart';

class HouseCard extends StatelessWidget {
  const HouseCard(this.house, {super.key});
  final Property house;

  @override
  Widget build(BuildContext context) {
    final type =
        propertyTypes[house.propertyType]?.label ??
        houseTypes[house.houseType]?.label ??
        '';
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFF15803D), width: 1.5),
      ),
      child: Row(
        children: [
          const Icon(Icons.check_circle_rounded, color: Color(0xFF15803D)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  house.houseId,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textDark,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Owner: ${house.ownerName}',
                  style: const TextStyle(
                    fontSize: 14,
                    color: AppColors.textDark,
                  ),
                ),
                Text(
                  '${house.propertyClass} · $type\n'
                  '${house.village} · ${house.section}',
                  style: const TextStyle(
                    fontSize: 13,
                    height: 1.4,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
