import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

/// Có đóng máy ảnh nhật ký khi app đổi trạng thái [state] không.
///
/// Bản web: hộp hỏi quyền máy ảnh của Safari, kéo thanh thông báo cũng báo
/// "inactive"; đóng lúc đó thì mở lại sẽ hỏi quyền mãi. Chỉ đóng khi trang ẩn.
bool ntShouldCloseCamera(AppLifecycleState state, {bool isWeb = kIsWeb}) =>
    isWeb
    ? state == AppLifecycleState.hidden || state == AppLifecycleState.paused
    : state == AppLifecycleState.inactive;
