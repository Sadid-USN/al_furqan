// ignore_for_file: constant_identifier_names

enum ErrorType {
  /// Bad Request - 400
  BAD_REQUEST(4000),
  STI_AUTHENTICATION_ERROR(4001),
  INVALID_TRANSACTION_TYPE(4002),
  VALIDATION_ERROR(4003),
  CASH_REGISTER_WORK_SESSION_EXPIRED(4004),
  WRONG_LOGIN_OR_PASSWORD(4005),

  /// Forbidden - 403
  ACCESS_DENIED(4030),
  TOKEN_REFRESH_ERROR(4031),
  SHIFT_DATA_DOES_NOT_MATCH(4033),
  TAXPAYER_BLOCKED(4034),

  /// Not Found - 404
  ENTITY_NOT_FOUND(4040),
  COMPANY_NOT_FOUND(4041),
  DICTIONARY_NOT_FOUND(4042),
  TOKEN_NOT_FOUND_BY_USER(4043),
  CASH_REGISTER_NOT_FOUND(4044),
  SHIFT_NOT_FOUND(4045),
  CASH_REGISTER_WORK_SESSION_NOT_FOUND(4046),
  RECEIPT_NOT_FOUND(4047),

  /// Conflict - 409
  TAXPAYER_ALREADY_EXIST(4091),
  SHIFT_ALREADY_OPENED(4092),
  CASH_REGISTER_ALREADY_USED(4093),
  SHIFT_WITHDRAWAL_ERROR(4094),
  NOT_ENOUGH_MONEY(4095),
  STI_SHIFT_MUST_BE_CLOSED(4096),
  SHIFT_NOT_OPENED(4097),
  RETURN_RECEIPT_ERROR(4099),
  SHIFT_MUST_BE_CLOSED(4100),

  /// Locked - 423
  ACCESS_LOCKED(4230),
  ACCESS_LOCKED_BY_MULTIPLE_LOGIN_ATTEMPTS(4231),

  /// Upgrade Required - 426
  UPGRADE_REQUIRED(4260),

  /// Internal Server Error - 500
  INTERNAL_SERVICE_ERROR(5000),
  CASH_REGISTER_REGISTRATION_ERROR(5001),

  /// External Service Error - 503
  EXTERNAL_SERVICE_ERROR(5030),
  STI_REQUEST_ERROR(5031),

  /// Unknown
  UNKNOWN(-1);

  const ErrorType(this.code);
  final int code;
}

extension ErrorTypeX on ErrorType {
  bool get allowErrorMessageFromServer => [
    ErrorType.TAXPAYER_BLOCKED,
    ErrorType.ACCESS_LOCKED_BY_MULTIPLE_LOGIN_ATTEMPTS,
    ErrorType.RETURN_RECEIPT_ERROR,
    ErrorType.SHIFT_MUST_BE_CLOSED,
    ErrorType.UPGRADE_REQUIRED,
  ].any((e) => e == this);

  String get errorMessage {
    switch (this) {
      /// Bad Request - 400
      case ErrorType.BAD_REQUEST:
        return "Bad Request - 400";
      case ErrorType.STI_AUTHENTICATION_ERROR:
        return "STI Authentication Error";
      case ErrorType.INVALID_TRANSACTION_TYPE:
        return "Invalid Transaction Type";
      case ErrorType.VALIDATION_ERROR:
        return "Validation Error";
      case ErrorType.CASH_REGISTER_WORK_SESSION_EXPIRED:
        return "Cash Register Work Session Expired";
      case ErrorType.WRONG_LOGIN_OR_PASSWORD:
        return "Wrong Login or Password";

      /// Forbidden - 403
      case ErrorType.ACCESS_DENIED:
        return "Access Denied";
      case ErrorType.TOKEN_REFRESH_ERROR:
        return "Token Refresh Error";
      case ErrorType.SHIFT_DATA_DOES_NOT_MATCH:
        return "Shift Data Does Not Match";
      case ErrorType.TAXPAYER_BLOCKED:
        return "Taxpayer Blocked";

      /// Not Found - 404
      case ErrorType.ENTITY_NOT_FOUND:
        return "Entity Not Found";
      case ErrorType.COMPANY_NOT_FOUND:
        return "Company Not Found";
      case ErrorType.DICTIONARY_NOT_FOUND:
        return "Dictionary Not Found";
      case ErrorType.TOKEN_NOT_FOUND_BY_USER:
        return "Token Not Found By User";
      case ErrorType.CASH_REGISTER_NOT_FOUND:
        return "Cash Register Not Found";
      case ErrorType.SHIFT_NOT_FOUND:
        return "Shift Not Found";
      case ErrorType.CASH_REGISTER_WORK_SESSION_NOT_FOUND:
        return "Cash Register Work Session Not Found";
      case ErrorType.RECEIPT_NOT_FOUND:
        return "Receipt Not Found";

      /// Conflict - 409
      case ErrorType.TAXPAYER_ALREADY_EXIST:
        return "Taxpayer Already Exist";
      case ErrorType.SHIFT_ALREADY_OPENED:
        return "Shift Already Opened";
      case ErrorType.CASH_REGISTER_ALREADY_USED:
        return "Cash Register Already Used";
      case ErrorType.SHIFT_WITHDRAWAL_ERROR:
        return "Shift Withdrawal Error";
      case ErrorType.NOT_ENOUGH_MONEY:
        return "Not Enough Money in the Cash Register";
      case ErrorType.STI_SHIFT_MUST_BE_CLOSED:
        return "Close Shift";
      case ErrorType.SHIFT_NOT_OPENED:
        return "Shift Not Opened";
      case ErrorType.RETURN_RECEIPT_ERROR:
        return "Unknown Error";
      case ErrorType.SHIFT_MUST_BE_CLOSED:
        return "Unknown Error";
      case ErrorType.ACCESS_LOCKED:
        return "Access Locked";
      case ErrorType.ACCESS_LOCKED_BY_MULTIPLE_LOGIN_ATTEMPTS:
        return "Access Locked by Multiple Login Attempts";

      /// UPGRADE_REQUIRED - 426
      case ErrorType.UPGRADE_REQUIRED:
        return "Upgrade Required";

      /// Internal Server Error - 500
      case ErrorType.INTERNAL_SERVICE_ERROR:
        return "Internal Server Error";
      case ErrorType.CASH_REGISTER_REGISTRATION_ERROR:
        return "Internal Server Error";

      /// External Service Error - 503
      case ErrorType.EXTERNAL_SERVICE_ERROR:
        return "External Service Error";
      case ErrorType.STI_REQUEST_ERROR:
        return "External Service Error";

      /// Unknown
      case ErrorType.UNKNOWN:
        return "Unknown Error";
    }
  }
}
