import 'dart:async';

import 'package:buildmap/core/config/env.dart';
import 'package:buildmap/core/navigation/app_routes.dart';
import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/features/appraisal/appraisal_nearby_controller.dart';
import 'package:buildmap/features/appraisal/appraisal_nearby_format.dart';
import 'package:buildmap/features/appraisal/appraisal_project_model.dart';
import 'package:buildmap/features/appraisal/appraisal_repository.dart';
import 'package:buildmap/features/appraisal/widgets/nearby_cards.dart';
import 'package:buildmap/features/appraisal/widgets/nearby_detail.dart';
import 'package:buildmap/features/appraisal/widgets/nearby_map.dart';
import 'package:buildmap/features/appraisal/widgets/nearby_scan_sheet.dart';
import 'package:buildmap/shared/layout/app_page.dart';
import 'package:buildmap/shared/ui/app_feedback.dart';
import 'package:buildmap/shared/ui/app_icons.dart';
import 'package:buildmap/shared/ui/app_map_controls.dart';
import 'package:buildmap/shared/ui/app_photo.dart';
import 'package:material_ui/material_ui.dart';

/// Quét quanh tôi: định vị, chọn bán kính, quét công trình gần đây trên bản đồ và danh sách.
class AppraisalNearbyPage extends StatefulWidget {
  const AppraisalNearbyPage({
    super.key,
    required this.controller,
    required this.repository,
    required this.openUrl,
    this.tileUrl = Env.mapTileUrl,
  });

  final AppraisalNearbyController controller;
  final AppraisalRepository repository;

  /// Mở Google Maps chỉ đường; false khi không mở được.
  final Future<bool> Function(Uri uri) openUrl;

  /// Rỗng thì không tải ô bản đồ (dùng trong test).
  final String tileUrl;

  @override
  State<AppraisalNearbyPage> createState() => _AppraisalNearbyPageState();
}

class _AppraisalNearbyPageState extends State<AppraisalNearbyPage> {
  AppraisalNearbyController get _controller => widget.controller;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  AppPhotoSource? _cover(AppraisalProjectModel project) =>
      switch (project.coverId) {
        final id? => AppPhotoSource(
          widget.repository.photoUrl(id, size: AppraisalPhotoSize.thumb),
          widget.repository.photoHeaders,
        ),
        null => null,
      };

  /// Trang chấm trả `true` khi đã lưu phiếu: gắn "Đã chấm" như danh sách thẩm định.
  Future<void> _onAppraise(int id) async {
    final saved = await Navigator.pushNamed<Object?>(
      context,
      AppRoutes.appraisal(id),
    );
    if (saved == true) _controller.markAppraised(id);
  }

  Future<void> _onDirections(AppraisalProjectModel project) async {
    final destination = switch ((project.lat, project.lng)) {
      (final lat?, final lng?) => '$lat,$lng',
      _ => [
        project.address,
        project.provinceName,
      ].where((s) => s.isNotEmpty).join(', '),
    };
    final opened = await widget.openUrl(
      Uri.https('www.google.com', '/maps/dir/', {
        'api': '1',
        'destination': destination,
      }),
    );
    if (!opened && mounted) showAppError(context, 'Không mở được Google Maps.');
  }

  @override
  Widget build(BuildContext context) => AppPage(
    title: 'Quét quanh tôi',
    body: ListenableBuilder(
      listenable: _controller,
      builder: (context, _) =>
          LayoutBuilder(builder: (context, box) => _content(box.maxHeight)),
    ),
  );

  Widget _content(double height) {
    final c = _controller;
    final located = c.position != null;
    return Stack(
      children: [
        Positioned.fill(
          child: NearbyMap(
            position: c.position,
            radius: c.radius,
            radiusLabel: c.radiusLabel,
            items: c.items,
            selectedId: c.selectedId,
            onSelect: c.select,
            tileUrl: widget.tileUrl,
            bottomInset: height * 0.45,
          ),
        ),
        const Positioned(
          left: 0,
          top: 0,
          child: AppMapAttribution(Env.mapAttribution),
        ),
        Positioned(
          right: AppSpace.s3,
          top: AppSpace.s3,
          child: AppMapRoundButton(
            icon: AppIcons.myLocation,
            label: 'Định vị vị trí của tôi',
            active: located,
            onPressed: () => unawaited(c.locate()),
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: NearbySheetFrame(child: _sheet(height * 0.6)),
        ),
      ],
    );
  }

  Widget _sheet(double maxHeight) {
    final c = _controller;
    final selected = c.selected;
    if (selected != null) {
      final d = c.distanceTo(selected);
      return NearbyDetail(
        project: selected,
        cover: _cover(selected),
        distance: d == null ? '' : formatNearbyDistance(d),
        onClose: () => c.select(null),
        onAppraise: () => unawaited(_onAppraise(selected.id)),
        onDirections: () => unawaited(_onDirections(selected)),
      );
    }
    return switch (c.phase) {
      NearbyPhase.start || NearbyPhase.locating => NearbyStartCard(
        locating: c.phase == NearbyPhase.locating,
        onLocate: () => unawaited(c.locate()),
      ),
      NearbyPhase.denied => NearbyDeniedCard(
        onSettings: () => unawaited(c.openSettings()),
        onLater: c.dismissDenied,
      ),
      NearbyPhase.located || NearbyPhase.scanning || NearbyPhase.scanned =>
        NearbyScanSheet(controller: c, coverOf: _cover, maxHeight: maxHeight),
    };
  }
}
