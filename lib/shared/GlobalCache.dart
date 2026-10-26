import '../models/branchConciseModel.dart';
import '../models/candidateModel.dart';
import '../models/companyConciseModel.dart';
import '../models/profilesModel.dart';
import '../resources/modelResources.dart';

class GlobalCache {

  /**
   * Cache for Result Search filter,
   * "year" - the year index, 0 implies current year, 1 the year before and so on...
   * "type" - 0 means placement, 1 internship, 2 early internship
   */
  Map<String, int>? filterFields;

  CandidateModel? candidateData;

  List<CompanyConciseModel>? companyWiseResults;

  List<BranchConciseModel>? branchWiseResults;

  List<ProfilesModel>? profilesForMe;

  List<ProfilesModel>? profilesOpenForAll;

  /// Sets the Results filter to the current year of a season code (pla, int
  /// or ear), the way a results notification opens it
  void selectResultsSeason(String season) {
    int? _type = ModelResources.resultTypeForSeason(season);
    if (_type == null) return;
    filterFields = {
      "year": 0,
      "type": _type,
      "sort": filterFields?['sort'] ?? 0,
    };
    companyWiseResults = null;
    branchWiseResults = null;
  }
}
