import 'package:buildmap/app/app_deps.dart';
import 'package:buildmap/app/app_gate.dart';
import 'package:buildmap/core/session/api_mapping.dart';
import 'package:buildmap/features/support/pages/support_ask_page.dart';
import 'package:buildmap/features/support/pages/support_chat_page.dart';
import 'package:buildmap/features/support/pages/support_home_page.dart';
import 'package:buildmap/features/support/pages/support_list_page.dart';
import 'package:buildmap/features/support/pages/support_topic_page.dart';
import 'package:buildmap/features/support/support_ask_controller.dart';
import 'package:buildmap/features/support/support_chat_controller.dart';
import 'package:buildmap/features/support/support_list_controller.dart';
import 'package:buildmap/features/support/support_model.dart';
import 'package:buildmap/features/support/widgets/support_house_card.dart';
import 'package:material_ui/material_ui.dart';

/// Chat hỗ trợ (`/support/...`) cho CTV và nhà thầu; chỉ gọi khi đã đăng nhập.
/// `/support`: CTV thấy danh sách "Hỗ trợ", nhà thầu thấy lưới "Hỏi Vua Thầu".
/// `/support/new`: CTV chọn chủ đề; `/support/new?topic=&house=`: nhập câu hỏi.
Widget supportPage(AppDeps deps, Uri uri, Object? arguments) {
  final repo = deps.support;
  final contractor = deps.session.me?.user.isContractor ?? false;
  final label = supportStatusLabel(deps);
  return switch (uri.pathSegments) {
    ['support'] when contractor => SupportHomePage(
      controller: SupportListController(repo),
    ),
    ['support'] => SupportListPage(controller: SupportListController(repo)),
    ['support', 'new'] => switch (uri.queryParameters['topic']) {
      final topic? when topic.isNotEmpty => SupportAskPage(
        controller: SupportAskController(
          repo,
          topic: topic,
          houseId: int.tryParse(uri.queryParameters['house'] ?? ''),
        ),
        statusLabel: label,
        contractor: contractor,
      ),
      _ when contractor => SupportHomePage(
        controller: SupportListController(repo),
      ),
      _ => const SupportTopicPage(),
    },
    ['support', 'threads', final id] when int.tryParse(id) != null =>
      SupportChatPage(
        controller: SupportChatController(
          repo,
          int.parse(id),
          initial: arguments is SupportConversation ? arguments : null,
        ),
        statusLabel: label,
        contractor: contractor,
      ),
    _ => AppGate(deps: deps),
  };
}

/// Nhãn trạng thái hồ sơ của CTV lấy từ cấu hình ("cho_duyet" → `ctv_label`).
SupportStatusLabel supportStatusLabel(AppDeps deps) =>
    (status) =>
        deps.session.config?.status(statusFromApi(status)).label ?? status;
