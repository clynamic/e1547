import 'package:e1547/shared/shared.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'donations.freezed.dart';
part 'donations.g.dart';

@freezed
abstract class Donor with _$Donor {
  const factory Donor({
    required String name,
    String? avatar,
    required Map<String, String> handles,
    required List<Donation> donations,
  }) = _Donor;

  const Donor._();

  factory Donor.fromJson(Map<String, dynamic> json) => _$DonorFromJson(json);
}

@freezed
abstract class Donation with _$Donation {
  const factory Donation({
    required double amount,
    required String currency,
    required DateTime date,
    required String platform,
  }) = _Donation;

  factory Donation.fromJson(Map<String, dynamic> json) =>
      _$DonationFromJson(json);
}

class DonorGhost extends Donor with Ghost {
  const DonorGhost([this.index = 0]) : super._();

  @override
  final int index;

  @override
  String get name => words(1, 1, 2);

  @override
  String? get avatar => null;

  @override
  Map<String, String> get handles => const {};

  @override
  List<Donation> get donations => [
    Donation(
      amount: 10,
      currency: 'USD',
      date: DateTime(2000),
      platform: words(2, 1),
    ),
  ];

  @override
  $DonorCopyWith<Donor> get copyWith =>
      throw GhostsAreIntangibleError(this, 'Cannot copy a ghost.');

  @override
  Map<String, dynamic> toJson() =>
      throw GhostsAreIntangibleError(this, 'Cannot convert a ghost to json.');
}
