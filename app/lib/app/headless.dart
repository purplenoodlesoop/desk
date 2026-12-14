extension Headless on Map<String, String> {
  bool get headless => this["DESK_HEADLESS"] == "1";
}
