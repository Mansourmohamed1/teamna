import 'package:flutter_test/flutter_test.dart';
import 'package:t2mna/features/project_workspace/data/models/project_workspace.dart';

void main() {
  test('project member role ID survives Firestore model round trip', () {
    final member = ProjectMemberModel.fromMap({
      'userId': 'developer-1',
      'role': 'Mobile Developer',
      'roleId': 'mobile-dev',
    });

    expect(member.roleId, 'mobile-dev');
    expect(member.toMap()['roleId'], 'mobile-dev');
  });

  test('legacy project member without role ID remains readable', () {
    final member = ProjectMemberModel.fromMap({
      'userId': 'developer-2',
      'role': 'Designer',
    });

    expect(member.roleId, isNull);
    expect(member.role, 'Designer');
    expect(member.toMap().containsKey('roleId'), isFalse);
  });
}
