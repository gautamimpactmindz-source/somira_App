/// Optional [serverClientId] for [GoogleSignIn] (OAuth 2.0 **Web client** ID).
///
/// Set this if Android `google-services.json` has an empty `oauth_client` list
/// (common until you add a **SHA-1** in Firebase and re-download the config),
/// or if Google Sign-In fails to return an `id_token` on Android.
///
/// Find it in Firebase Console → Project settings → Your apps → Web app, or
/// Google Cloud Console → APIs & Services → Credentials → Web client.
class GoogleSignInConfig {
  GoogleSignInConfig._();

  /// Web OAuth client ID (client_type: 3) from `google-services.json`.
  /// Explicitly setting this helps avoid Android credential re-auth loops.
  static const String serverClientId =
      '400282563968-i6m9lodqtml5c4utqlmviabo2vedm3ch.apps.googleusercontent.com';
}
