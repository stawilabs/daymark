/// Where an entry was recorded, as coarse as the server stores it.
class Place {
  const Place({this.countryCode, this.town});

  final String? countryCode;
  final String? town;

  bool get isEmpty => countryCode == null && town == null;
}
