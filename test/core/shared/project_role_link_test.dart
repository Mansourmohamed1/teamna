import 'package:flutter_test/flutter_test.dart';
import 'package:t2mna/core/constants/app_links.dart';
import 'package:t2mna/core/services/deep_link_service.dart';
import 'package:t2mna/core/shared/widgets/project_share_button.dart';

void main() {
  test('role share links round trip with project context', () {
    final uri = AppLinks.projectUri('project-1', roleId: 'role-2');
    final link = DeepLinkService.parse(uri) as ProjectDeepLink;
    expect(link.projectId, 'project-1');
    expect(link.roleId, 'role-2');
    expect(
      ProjectShareMessage.build(
        id: 'project-1',
        name: 'Atlas',
        description: 'A project',
        roleId: 'role-2',
      ),
      contains(uri.toString()),
    );
  });

  test('general links remain general and invalid role values are rejected', () {
    final link = DeepLinkService.parse(
      AppLinks.projectUri('project-1'),
    ) as ProjectDeepLink;
    expect(link.roleId, isNull);
    expect(
      DeepLinkService.parse(AppLinks.projectUri('project-1', roleId: '')),
      isNull,
    );
  });
}
