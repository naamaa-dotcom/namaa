/// Offline-first sync boundary.
/// Local writes must succeed without connectivity. Queue records are uploaded
/// later; implement conflict handling and authenticated Supabase access here.
class SyncService {
  Future<void> syncPendingChanges() async {
    // TODO:
    // 1. Check connectivity.
    // 2. Read sync_queue in creation order.
    // 3. Upload each operation using the authenticated shop_id.
    // 4. Mark successful rows as synced; increment attempts on failure.
    // 5. Resolve conflicts using server revisions / updated_at.
  }
}
