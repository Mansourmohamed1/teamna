import 'package:flutter_test/flutter_test.dart';
import 'package:t2mna/core/constants/app_links.dart';
import 'package:t2mna/core/services/deep_link_service.dart';

void main() {
  test('project links round trip encoded document IDs', () {
    const id = 'project name-مشروع';
    final link = DeepLinkService.parse(AppLinks.projectUri(id));
    expect(link, isA<ProjectDeepLink>());
    expect((link as ProjectDeepLink).projectId, id);
  });

  test('rejects malformed project and invitation paths', () {
    for (final path in [
      '/p',
      '/p/a/b',
      '/p/a%2Fb',
      '/invite/extra?projectId=p&inviteId=i',
      '/invite?projectId=p',
    ]) {
      expect(DeepLinkService.parse(Uri.parse(path)), isNull, reason: path);
    }
    expect(
      DeepLinkService.parse(Uri.parse('ftp://${AppLinks.host}/p/id')),
      isNull,
    );
  });

  test('legacy invitation links retain both identifiers', () {
    final link = DeepLinkService.parse(
      AppLinks.inviteUri(projectId: 'p', inviteId: 'i'),
    );
    expect(link, isA<InviteDeepLink>());
    expect((link as InviteDeepLink).projectId, 'p');
    expect(link.inviteId, 'i');
  });
}
