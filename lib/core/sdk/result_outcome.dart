import 'package:lexicon_sdk/lexicon_sdk.dart';

import 'outcome.dart';

/// Maps an SDK [Result] to the UI-level [Outcome]. Failures are logged at
/// warning level; the reason codes are stable and carry no user text.
Outcome<T> outcomeOfResult<T>(Result<T, LkpError> r, LkpLogger logger) {
  switch (r) {
    case Success(:final value):
      return Ready(value);
    case Failure(:final error):
      logger.log(LogEvent.fromError(error, level: LogLevel.warning));
      return switch (error) {
        NotFoundError() => const Unavailable('not-found'),
        ValidationError() => const Unavailable('invalid'),
        MigrationFailedError() => const Unavailable('bad-backup'),
        CapabilityUnavailableError() => const Unavailable('no-user-data'),
        _ => Failed(error.message),
      };
  }
}
