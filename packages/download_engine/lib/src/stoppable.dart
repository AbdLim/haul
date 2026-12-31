import 'dart:async';
import 'dart:io';

/// Opens a GET request, or returns null if [stop] completes first.
///
/// Connecting can take many seconds, and until it is done there is no request
/// to abort. One that opens after the stop is dropped.
Future<HttpClientRequest?> openUnlessStopped(
  HttpClient client,
  Uri url,
  Future<void> stop,
) {
  var stopped = false;
  final opening = client.getUrl(url).then<HttpClientRequest?>((request) {
    if (!stopped) return request;
    request.done.ignore();
    request.abort();
    return null;
  });
  return Future.any([
    opening,
    stop.then((_) {
      stopped = true;
      return null;
    }),
  ]);
}

/// [source], ended early when [stop] completes.
///
/// `HttpClientRequest.abort` does nothing once the response has arrived, so
/// this is how a transfer stops at once even if the server has gone quiet.
/// Ending it cancels [source], which drops the connection.
Stream<T> untilStopped<T>(Stream<T> source, Future<void> stop) {
  final out = StreamController<T>(sync: true);
  StreamSubscription<T>? sub;
  out
    ..onListen = () {
      sub = source.listen(out.add, onError: out.addError, onDone: out.close);
      stop.then((_) {
        unawaited(sub?.cancel());
        unawaited(out.close());
      });
    }
    ..onPause = (() => sub?.pause())
    ..onResume = (() => sub?.resume())
    ..onCancel = () => sub?.cancel();
  return out.stream;
}
