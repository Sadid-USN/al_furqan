import '../../../core/localization.dart';
import '../../domain/reader/reader.dart';

extension FailureLabel on Failure {
  String get labelKey => switch (this) {
    Failure.configuration => LocaleKeys.configuration,
    Failure.access => LocaleKeys.access,
    Failure.offline => LocaleKeys.offline,
    Failure.localUsb => LocaleKeys.localUsb,
    Failure.localNetwork => LocaleKeys.localNetwork,
    Failure.secureConnection => LocaleKeys.secureConnection,
    Failure.invalid => LocaleKeys.invalid,
    Failure.unavailable => LocaleKeys.unavailable,
    Failure.busy => LocaleKeys.busy,
    Failure.server => LocaleKeys.server,
    Failure.storage => LocaleKeys.storage,
    Failure.audio => LocaleKeys.audio,
    Failure.cancelled => LocaleKeys.cancelled,
  };
}
