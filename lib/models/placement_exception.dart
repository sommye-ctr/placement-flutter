class PlacementException implements Exception {
  final String message;
  PlacementException(this.message);

  @override
  String toString() {
    return 'PlacementException: $message';
  }
}

/// The profile API does not return this profile to the student: it is for
/// another season, or its session has ended
class ProfileNotOpenException extends PlacementException {
  ProfileNotOpenException()
      : super('This profile is not open for your season, or its session has ended');
}
