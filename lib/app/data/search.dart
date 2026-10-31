import 'package:flutter/material.dart';

enum SearchKind {
  posts('Posts', 'Every image and video on the site', Icons.grid_view),
  pools(
    'Pools',
    'Comics, series and other public collections',
    Icons.photo_library,
  ),
  sets('Sets', 'Personal collections, yours and everyone’s', Icons.folder);

  const SearchKind(this.label, this.description, this.icon);

  final String label;
  final String description;
  final IconData icon;
}
