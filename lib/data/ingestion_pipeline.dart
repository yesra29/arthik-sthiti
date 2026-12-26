import '../domain/allowlists.dart';
import '../domain/ingestion.dart';
import '../platform/queue_api.g.dart';
import 'app_database.dart';
import 'conversion_service.dart';
import 'drift_repositories.dart';
import 'queue_import.dart';

/// Builds the [IngestionService] on top of Drift. Each event is processed in
/// its own database transaction.
IngestionService buildIngestionService(
  AppDatabase db, {
  NotificationAppAllowlist? apps,
}) => IngestionService(
  accounts: DriftAccountRepository(db),
  txns: DriftTxnRepository(db),
  rawEvents: DriftRawEventRepository(db),
  apps: apps ?? NotificationAppAllowlist.seeded(),
  unitOfWork: DriftUnitOfWork(db),
);

/// How long the text of a processed capture is kept before it is blanked.
const Duration rawBodyRetention = Duration(days: 100);

class PipelineResult {
  const PipelineResult(this.imported, this.outcomes);
  final ImportResult imported;
  final List<IngestionOutcome> outcomes;
}

/// Native queue -> Drift raw events -> transactions. Safe to run repeatedly
/// and from the app and the background worker.
Future<PipelineResult> runIngestion(
  AppDatabase db,
  QueueHostApi queue, {
  NotificationAppAllowlist? apps,
}) async {
  final imported = await importQueue(db, queue);
  final outcomes = await buildIngestionService(
    db,
    apps: apps,
  ).processAllUnprocessed();
  // New foreign-currency transactions get their stored conversion right away.
  await ConversionService(db).apply();
  // Message text is only needed to parse it. Keep it past the 3-month history
  // backfill window (so a re-read can still be recognised), then blank it.
  await DriftRawEventRepository(db)
      .scrubProcessedBefore(DateTime.now().subtract(rawBodyRetention));
  return PipelineResult(imported, outcomes);
}
