import 'package:e1547/user/user.dart';

extension Linking on User {
  String get link => '/users/$name';
}

const int userLookupMinLength = 3;

const Duration userLookupPause = Duration(milliseconds: 225);

bool userLookupReady(String typed) =>
    typed.replaceAll('*', '').trim().length >= userLookupMinLength;
