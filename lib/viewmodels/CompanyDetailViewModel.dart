import 'package:jiffy/jiffy.dart';

import '../locator.dart';
import '../models/DetailCompanyProfileModel.dart';
import '../models/placement_exception.dart';
import '../services/api_models/deleteService.dart';
import '../services/generic/applyService.dart';
import '../shared/GlobalCache.dart';
import 'BaseViewModel.dart';

class CompanyDetailViewModel extends BaseViewModel {
  DetailCompanyProfileModel? _companyProfile;
  final ApplyService _applyService = locator<ApplyService>();
  final GlobalCache _cache = locator<GlobalCache>();
  final DeleteService _deleteService = DeleteService();
  late int _profileId;
  DetailCompanyProfileModel? get companyProfile => _companyProfile;
  String? _notOpenMessage;
  String? get notOpenMessage => _notOpenMessage;

  String formatIt(String? it) {
    if (it == null || it == "") return "-";
    return it;
  }

  bool checkOverallPackage() {
    return (checkPackage("ug") || checkPackage("pg") || checkPackage("phd"));
  }

  bool checkPackage(String st) {
    if (st == "ug") {
      return (_companyProfile?.packageBaseUg != null) ||
          (_companyProfile?.packageCtcUg != null);
    } else if (st == "pg") {
      return (_companyProfile?.packageBasePg != null) ||
          (_companyProfile?.packageCtcPg != null);
    } else if (st == "phd") {
      return (_companyProfile?.packageBasePhd != null) ||
          (_companyProfile?.packageCtcPhd != null);
    } else {
      return true;
    }
  }

  String formatInt(int? it) {
    if (it == null) return "-";
    return it.toString();
  }

  String formatDate(String? it) {
    if (it == null || it == "") return "-";
    final jiffy = Jiffy.parse(it).toLocal();
    return "${jiffy.yMMMd}, ${jiffy.Hm}";
  }

  Future<void> refreshDetails() async {
    await fetchCompanyDetails(_profileId);
  }

  String getTime(String time) {
    List<String> _list = time.split(":");
    return "${_list[0]}:${_list[1]}";
  }

  Future<void> fetchCompanyDetails(int profileId) async {
    _profileId = profileId;
    setLoading();
    try {
      _companyProfile = await _applyService.fetchCompanyDetails(profileId);
      _notOpenMessage = null;
    } on ProfileNotOpenException catch (e) {
      _companyProfile = null;
      _notOpenMessage = e.message;
    }
    setIdle();
  }

  Future<void> withdraw(int applicationId) async {
    await _deleteService.deleteApplicationService(applicationId);
  }

  /// The profile lists cache each profile's status. A push opens this screen
  /// without a list to refresh, so an apply or withdraw clears the cache
  /// instead.
  void clearProfileCache() {
    _cache.profilesForMe = null;
    _cache.profilesOpenForAll = null;
  }
}