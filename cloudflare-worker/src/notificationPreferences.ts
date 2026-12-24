/** Missing preferences retain the existing push behavior. Inbox delivery is unaffected. */
export function pushAllowed(prefs: Record<string, unknown> | null, type: string): boolean {
  if (prefs?.pushEnabled === false) return false;
  const category = type.startsWith('application_') ? 'applicants'
    : type.startsWith('task_') ? 'tasks'
    : type.startsWith('meeting_') ? 'meetings' : 'team';
  return prefs?.[category] !== false;
}
