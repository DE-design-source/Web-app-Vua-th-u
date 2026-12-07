import 'package:buildmap/core/network/api_exception.dart';
import 'package:buildmap/features/dossier/dossier_model.dart';
import 'package:buildmap/features/dossier/dossier_repository.dart';
import 'package:flutter/foundation.dart';

class DossierListController extends ChangeNotifier {
  DossierListController(this._repository);

  final DossierRepository _repository;
  bool _disposed = false;
  int _request = 0;

  String tab = '';
  bool loading = true;
  String error = '';
  DossierSummaryModel? summary;
  List<DossierModel> items = const [];

  Future<void> selectTab(String key) async {
    if (key == tab) return;
    tab = key;
    items = const [];
    await load();
  }

  Future<void> load() async {
    final request = ++_request;
    loading = true;
    error = '';
    _notify();
    try {
      final home = await _repository.home(tab);
      if (request != _request) return;
      summary = home.summary;
      items = home.items;
    } on ApiException catch (e) {
      if (request != _request) return;
      error = e.message;
    }
    loading = false;
    _notify();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
