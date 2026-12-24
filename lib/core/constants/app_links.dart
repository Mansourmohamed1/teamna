/// Single source of truth for every shareable link the app creates/accepts.
///
/// The host is the Firebase Hosting domain that serves the landing page and
/// the `/.well-known/assetlinks.json` file. To move to a custom domain later,
/// run `python tools/set_host.py NEW_HOST` (updates [host] and the host in
/// AndroidManifest.xml), then redeploy the landing page.
abstract final class AppLinks {
  static const String host = String.fromEnvironment(
    'APP_LINK_HOST',
    defaultValue: 't2mna-f4ab0.web.app',
  );

  /// Public project link: opens the project page with an Apply button.
  static Uri projectUri(String projectId, {String? roleId}) => Uri(
    scheme: 'https',
    host: host,
    pathSegments: ['p', projectId],
    queryParameters: roleId == null ? null : {'role': roleId},
  );

  /// Direct invitation link (leader created, role + expiry + max uses).
  static Uri inviteUri({required String projectId, required String inviteId}) =>
      Uri(
        scheme: 'https',
        host: host,
        path: '/invite',
        queryParameters: {'projectId': projectId, 'inviteId': inviteId},
      );

  /// True when [uri] is one of our app links.
  static bool isAppLink(Uri uri) =>
      (uri.scheme == 'https' || uri.scheme == 'http') && uri.host == host;

  /// Extracts the project id from `/p/<projectId>`; null otherwise.
  static String? projectIdFrom(Uri uri) {
    if (!isAppLink(uri) || uri.pathSegments.length != 2) return null;
    if (uri.pathSegments.first != 'p') return null;
    final id = uri.pathSegments[1].trim();
    return id.isEmpty ? null : id;
  }
}
