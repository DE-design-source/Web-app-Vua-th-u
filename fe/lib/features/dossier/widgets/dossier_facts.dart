import 'dart:async';

import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/features/dossier/dossier_detail_model.dart';
import 'package:buildmap/shared/ui/app_button.dart';
import 'package:buildmap/shared/ui/app_card.dart';
import 'package:buildmap/shared/ui/app_feedback.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

/// Thông tin công trình chỉ để xem (hồ sơ đã gửi, đã duyệt...), như app cũ.
class DossierFacts extends StatelessWidget {
  const DossierFacts(this.detail, {super.key});

  final DossierDetailModel detail;

  @override
  Widget build(BuildContext context) {
    final fields = detail.fields;
    final map = detail.mapUrl;
    final phone = fields.contractorPhone;
    final divider = Divider(height: 1, color: AppColors.of(context).border);
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpace.s3,
        children: [
          _Fact(
            'Địa chỉ',
            fields.address,
            links: [
              if (map != null) ...[
                AppLinkButton(
                  label: 'Xem Google Maps',
                  onPressed: () => unawaited(_open(map)),
                ),
                AppLinkButton(
                  label: 'Chép link',
                  onPressed: () => unawaited(_copy(context, map)),
                ),
              ],
            ],
          ),
          if (detail.provinceName.isNotEmpty) ...[
            divider,
            _Fact('Tỉnh, thành', detail.provinceName),
          ],
          divider,
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppSpace.s3,
            children: [
              Expanded(child: _Fact('Số tầng', '${fields.floors ?? ''}')),
              Expanded(child: _Fact('Giai đoạn', fields.stage)),
            ],
          ),
          divider,
          _Fact(
            'Nhà thầu',
            fields.contractorName,
            links: [
              if (phone.isNotEmpty)
                AppLinkButton(
                  label: phone,
                  onPressed: () => unawaited(_open('tel:$phone')),
                ),
            ],
          ),
        ],
      ),
    );
  }

  static Future<void> _open(String url) async {
    await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
  }

  static Future<void> _copy(BuildContext context, String url) async {
    await Clipboard.setData(ClipboardData(text: url));
    if (context.mounted) {
      showAppSnackBar(context, 'Đã chép link Google Maps, dán vào Zalo để gửi');
    }
  }
}

class _Fact extends StatelessWidget {
  const _Fact(this.label, this.value, {this.links = const []});

  final String label;
  final String value;
  final List<Widget> links;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      AppText(label, size: AppTextSize.small, tone: AppTone.muted),
      AppText(value.isNotEmpty ? value : '—'),
      if (links.isNotEmpty) Wrap(spacing: AppSpace.s4, children: links),
    ],
  );
}
