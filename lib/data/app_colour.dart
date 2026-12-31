/// The app's style, chosen in Settings, Display. Saved by name (under the
/// key 'appColour'), so never rename these. A name an older version saved
/// (teal, blue and the like) is skipped, so that phone starts on [valley],
/// as a new one does.
enum AppColour {
  /// Sky's colours, with the valley painting behind the Times tab all day.
  valley,

  /// Sky's colours, with Riyadh at dusk behind the Times tab all day:
  /// Diriyah's mud-brick palaces, the city's towers behind.
  riyadh,

  /// Sky's colours, with Al Ghat's desert at sunset behind the Times tab all
  /// day: the Tuwaiq escarpment, the wind farm and the palms, over dunes.
  alGhat,

  /// Sky's colours, with the road climbing through the cut in the ridge above
  /// Al Ghat behind the Times tab all day.
  alGhatRoad,

  /// Plain sky: the countdown sits on the colour of the sky at the current
  /// prayer.
  sky,

  /// White cards on a warm grey ground; colour only on what you can tap.
  warm,

  /// Warm's cards in the phone's own colours (Android 12+); elsewhere it
  /// looks like Warm.
  wallpaper,
}
