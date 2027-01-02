import 'models/download_error.dart';

/// What a refusal from the server means, or null for a status that is not one.
/// An `overload` is the server asking for fewer connections.
DownloadError? statusError(int code) => switch (code) {
  401 => const DownloadError(
    DownloadErrorCode.authRequired,
    'This site needs a login',
  ),
  403 => const DownloadError(
    DownloadErrorCode.forbidden,
    'The server refused access',
  ),
  404 => const DownloadError(DownloadErrorCode.notFound, 'File not found'),
  407 => const DownloadError(
    DownloadErrorCode.proxyAuth,
    'The proxy needs a login',
  ),
  410 => const DownloadError(DownloadErrorCode.gone, 'The link has expired'),
  408 || 429 || >= 500 => DownloadError(
    DownloadErrorCode.server,
    'Server responded with $code',
    retryable: true,
    overload: code == 429 || code == 503,
  ),
  200 || 206 => null,
  _ => DownloadError(DownloadErrorCode.unknown, 'Unexpected response $code'),
};
