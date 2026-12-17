part of 'register_bloc.dart';

sealed class RegisterEvent extends Equatable {
  const new();

  @override
  List<Object?> get props => [];
}

class RegisterFirstNameChanged extends RegisterEvent {
  const new(this.firstName);
  final String firstName;

  @override
  List<Object?> get props => [firstName];
}

class RegisterLastNameChanged extends RegisterEvent {
  const new(this.lastName);
  final String lastName;

  @override
  List<Object?> get props => [lastName];
}

class RegisterEmailChanged extends RegisterEvent {
  const new(this.email);
  final String email;

  @override
  List<Object?> get props => [email];
}

class RegisterPhoneNumberChanged extends RegisterEvent {
  const new(this.phoneNumber);
  final String phoneNumber;

  @override
  List<Object?> get props => [phoneNumber];
}

class RegisterPasswordChanged extends RegisterEvent {
  const new(this.password);
  final String password;

  @override
  List<Object?> get props => [password];
}

class RegisterConfirmPasswordChanged extends RegisterEvent {
  const new(this.confirmPassword);
  final String confirmPassword;

  @override
  List<Object?> get props => [confirmPassword];
}

class RegisterSubmitted extends RegisterEvent {
  const new();
}
