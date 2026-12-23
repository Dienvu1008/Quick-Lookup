/// UI-level result of an SDK operation. Screens switch on it instead of on
/// `Result<T, LkpError>`, so that every error has an explained state.
sealed class Outcome<T> {
  const Outcome();
}

final class Ready<T> extends Outcome<T> {
  const Ready(this.value);
  final T value;
}

/// The operation cannot run in the current state, for example because no
/// dictionary is installed. [reason] is a stable code, not user text.
final class Unavailable<T> extends Outcome<T> {
  const Unavailable(this.reason);
  final String reason;
}

/// The operation failed. [message] is for logs and diagnostics; the UI shows
/// its own localized text.
final class Failed<T> extends Outcome<T> {
  const Failed(this.message);
  final String message;
}
