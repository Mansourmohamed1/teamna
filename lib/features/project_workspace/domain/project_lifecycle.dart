/// Project lifecycle is independent of the recruitment window.
enum WorkspaceProjectTab { active, completed, archived }

/// Drafts and cancelled projects are outside the workspace tabs.
WorkspaceProjectTab? workspaceProjectTab(String status) {
  switch (status.trim().toLowerCase()) {
    case 'completed':
      return WorkspaceProjectTab.completed;
    case 'archived':
      return WorkspaceProjectTab.archived;
    case 'draft':
    case 'cancelled':
    case 'canceled':
      return null;
    default:
      // Older published projects may not have a lifecycle status.
      return WorkspaceProjectTab.active;
  }
}
