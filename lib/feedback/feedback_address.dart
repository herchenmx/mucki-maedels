/// Where feedback goes. The address is NOT written out anywhere in the source or the
/// built app: it is stored scrambled and only put together when the user taps send,
/// so a scraper reading the page or the repository does not find an email address.
/// (This only stops automatic scrapers. Anyone who reads the code can still work it out.)
const _scrambled = <int>[55, 102, 164, 69, 248, 55, 114, 162, 74, 244, 54, 96, 135, 94, 227, 53, 103, 168, 64, 191, 55, 118];
const _key = <int>[90, 19, 199, 46, 145];

String feedbackAddress() =>
    String.fromCharCodes([for (var i = 0; i < _scrambled.length; i++) _scrambled[i] ^ _key[i % _key.length]]);
