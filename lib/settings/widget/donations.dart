import 'package:cached_network_image/cached_network_image.dart';
import 'package:e1547/settings/settings.dart';
import 'package:e1547/shared/shared.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

extension DonationSummaryExtension on Donor {
  double totalForCurrency(String currency) {
    return donations
        .where((donation) => donation.currency == currency)
        .fold(0, (sum, donation) => sum + donation.amount);
  }

  String formattedAmounts() {
    Map<String, double> totals = {};
    for (final currency in donations.map((e) => e.currency).toSet()) {
      totals[currency] = totalForCurrency(currency);
    }

    return totals.entries
        .map((e) => NumberFormat.simpleCurrency(name: e.key).format(e.value))
        .join(', ');
  }
}

extension DonorSortingExtension on List<Donor> {
  List<Donor> sortByDonation({String preferredCurrency = 'USD'}) {
    List<Donor> sortedDonors = List.from(this);
    sortedDonors.sort((Donor a, Donor b) {
      double totalA = a.totalForCurrency(preferredCurrency);
      double totalB = b.totalForCurrency(preferredCurrency);

      if (totalA > 0 && totalB > 0) {
        return totalB.compareTo(totalA);
      } else if (totalA > 0) {
        return -1;
      } else if (totalB > 0) {
        return 1;
      } else {
        List<String> currenciesA =
            a.donations.map((donation) => donation.currency).toList()..sort();
        List<String> currenciesB =
            b.donations.map((donation) => donation.currency).toList()..sort();
        return currenciesA.first.compareTo(currenciesB.first);
      }
    });

    return sortedDonors;
  }
}

class DonorAvatar extends StatelessWidget {
  const DonorAvatar({super.key, required this.donor});

  final Donor donor;

  @override
  Widget build(BuildContext context) => isSkeleton(context)
      ? const Bone(width: 40, height: 40, shape: BoxShape.circle)
      : Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: AppStyle.of(context).well,
          ),
          clipBehavior: Clip.antiAlias,
          child: switch (donor.avatar) {
            final String avatar => CachedNetworkImage(
              imageUrl: avatar,
              fit: BoxFit.cover,
              errorWidget: (context, url, error) => const Icon(Icons.person),
            ),
            null => const Icon(Icons.person),
          },
        );
}
