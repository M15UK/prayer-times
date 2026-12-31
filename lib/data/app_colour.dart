/// The app's style, a painting behind the Times and Qibla tabs, chosen in
/// Settings, Display. Saved by name (under the key 'appColour'), so never
/// rename these. A name an older version saved (sky, warm, wallpaper, teal and
/// the like) is skipped, so that phone starts on [valley], as a new one does.
enum AppColour {
  /// A valley and its small town at dawn.
  valley,

  /// Riyadh at dusk: Diriyah's mud-brick palaces, the city's towers behind.
  riyadh,

  /// Al Ghat's desert at sunset: the Tuwaiq escarpment, the wind farm and the
  /// palms, over dunes.
  alGhat,

  /// The road climbing through the cut in the ridge above Al Ghat.
  alGhatRoad,
}
