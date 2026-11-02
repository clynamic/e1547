import 'package:e1547/shared/shared.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

typedef UserCount = ({
  String label,
  int? value,
  bool hidden,
  VoidCallback? onTap,
});

UserCount userCount(
  String label,
  int? value, {
  bool hidden = false,
  VoidCallback? onTap,
}) => (label: label, value: value, hidden: hidden, onTap: onTap);

class UserCounts extends StatelessWidget {
  const UserCounts({super.key, required this.counts});

  final List<UserCount> counts;

  @override
  Widget build(BuildContext context) {
    final NumberFormat format = NumberFormat.decimalPattern();
    return Padding(
      padding: const EdgeInsets.only(left: 8, top: 8, right: 8, bottom: 16),
      child: Row(
        children: [
          for (final UserCount count in counts)
            Expanded(
              child: InkWell(
                onTap: count.hidden ? null : count.onTap,
                borderRadius: BorderRadius.circular(
                  AppStyle.of(context).smallRadius,
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Column(
                    spacing: 2,
                    children: [
                      SizedBox(
                        height: 24,
                        child: count.hidden
                            ? Icon(
                                Icons.lock,
                                size: 18,
                                color: dimTextColor(context),
                              )
                            : Skeletonizer(
                                enabled: count.value == null,
                                child: Text(
                                  format.format(count.value ?? 1000),
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                      ),
                      Skeleton.keep(
                        child: Text(
                          count.label,
                          style: TextStyle(
                            fontSize: 12,
                            color: dimTextColor(context),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
