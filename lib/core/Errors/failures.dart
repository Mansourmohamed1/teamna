import 'package:equatable/equatable.dart';

abstract class Failure extends Equatable {
  final String messageKey;

  const Failure(this.messageKey);

  @override
  List<Object> get props => [messageKey];
}

class ServerFailure extends Failure {
  const ServerFailure(super.messageKey);
}

class CacheFailure extends Failure {
  const CacheFailure(super.messageKey);
}
