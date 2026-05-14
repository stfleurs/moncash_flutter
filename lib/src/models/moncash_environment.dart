/// Defines which MonCash API environment to target.
enum MoncashEnvironment {
  /// Production environment — uses real money. Use with care.
  live,

  /// Sandbox/test environment — safe for development and integration testing.
  sandbox;

  bool get isLive => this == MoncashEnvironment.live;
  bool get isSandbox => this == MoncashEnvironment.sandbox;

  /// The string label sent to the backend to identify the environment.
  String get label => isLive ? 'live' : 'sandbox';

  /// MonCash REST API host for this environment.
  String get apiHost => isLive
      ? 'moncashbutton.digicelgroup.com/Api'
      : 'sandbox.moncashbutton.digicelgroup.com/Api';

  /// MonCash Gateway base URL for payment redirects.
  String get gatewayBase => isLive
      ? 'https://moncashbutton.digicelgroup.com/Moncash-middleware'
      : 'https://sandbox.moncashbutton.digicelgroup.com/Moncash-middleware';
}
