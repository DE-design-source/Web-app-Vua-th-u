import 'package:buildmap/core/session/user_model.dart';
import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/shared/ui/app_card.dart';
import 'package:buildmap/shared/ui/app_feedback.dart';
import 'package:buildmap/shared/ui/app_pill.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

/// Thẻ hồ sơ: ảnh đại diện, tên, số điện thoại, vai trò.
class AccountProfileCard extends StatelessWidget {
  const AccountProfileCard({super.key, required this.user});

  final UserModel user;

  @override
  Widget build(BuildContext context) => AppCard(
    padded: false,
    child: Padding(
      padding: const EdgeInsets.all(AppSpace.s5),
      child: Row(
        spacing: AppSpace.s4,
        children: [
          AppAvatar(user.name),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSpace.s1,
              children: [
                AppText(user.name, size: AppTextSize.display, bold: true),
                AppText(
                  user.phone,
                  size: AppTextSize.large,
                  tone: AppTone.muted,
                ),
                const AppPill('Cộng tác viên', tone: AppStatusTone.done),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}
