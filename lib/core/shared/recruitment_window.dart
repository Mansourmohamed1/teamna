enum RecruitmentWindowState { scheduled, open, closed, expired }

class RecruitmentWindow {
  final DateTime? opensAt;
  final DateTime? closesAt;

  const RecruitmentWindow({this.opensAt, this.closesAt});

  bool get isValid =>
      opensAt != null && closesAt != null && closesAt!.isAfter(opensAt!);

  RecruitmentWindowState stateAt(DateTime now, {bool closed = false}) {
    if (closed) return RecruitmentWindowState.closed;
    if (closesAt != null && !now.isBefore(closesAt!)) {
      return RecruitmentWindowState.expired;
    }
    if (opensAt != null && now.isBefore(opensAt!)) {
      return RecruitmentWindowState.scheduled;
    }
    return RecruitmentWindowState.open;
  }
}
