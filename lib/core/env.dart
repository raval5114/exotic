/// Backend locations. Override per build, e.g.
///   flutter run --dart-define=XOTIC_LEGACY_API=https://staging.xotic.in/api
const String kLegacyApi = String.fromEnvironment(
  'XOTIC_LEGACY_API',
  defaultValue: 'https://xotic.in/api',
);
