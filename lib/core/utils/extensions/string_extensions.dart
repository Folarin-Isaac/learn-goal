final RegExp emailPattern = RegExp(
  r'^[a-zA-Z0-9._+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,10}$',
);

extension StringExtensions on String {
  bool get isValidEmail => emailPattern.hasMatch(trim());
}
