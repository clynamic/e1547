import 'dart:async';
import 'dart:io';

import 'package:e1547/settings/settings.dart';
import 'package:e1547/shared/shared.dart';
import 'package:flutter/material.dart';

const List<VideoResolution> videoQualities = [
  VideoResolution.standard,
  VideoResolution.high,
  VideoResolution.source,
];

String videoQualityLabel(VideoResolution value) => switch (value) {
  VideoResolution.standard => 'Lower',
  VideoResolution.high => '720p',
  VideoResolution.full => '1080p',
  VideoResolution.ultra => '4K',
  VideoResolution.source => 'Original',
};

String videoStartWords({
  required bool muted,
  required VideoResolution resolution,
}) {
  final String sound = muted ? 'Videos start muted' : 'Videos start with sound';
  return switch (resolution) {
    VideoResolution.standard => '$sound, at 480p',
    VideoResolution.source => '$sound, in their original quality',
    _ => '$sound, at ${videoQualityLabel(resolution)}',
  };
}

class ViewingSettingsPage extends StatelessWidget {
  const ViewingSettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final Settings settings = context.watch<Settings>();
    return Scaffold(
      body: ListenableBuilder(
        listenable: Listenable.merge([
          settings.upvoteFavs,
          settings.swipeToClose,
          settings.muteVideos,
          settings.videoResolution,
          settings.downloadPath,
        ]),
        builder: (context, child) {
          final String? downloadPath = settings.downloadPath.value;
          return LargeTitleScrollView(
            title: 'Viewing and downloads',
            subtitle: Text(
              videoStartWords(
                muted: settings.muteVideos.value,
                resolution: settings.videoResolution.value,
              ),
            ),
            slivers: [
              SliverBottomInsetPadding(
                sliver: SliverList.list(
                  children: [
                    const SettingsLabel('Posts'),
                    SwitchRow(
                      title: 'Upvote what you favorite',
                      subtitle: 'A favorite counts as an upvote too',
                      value: settings.upvoteFavs.value,
                      onChanged: (value) => settings.upvoteFavs.value = value,
                    ),
                    SwitchRow(
                      title: 'Swipe to close',
                      subtitle: 'Drag a post down to close it',
                      value: settings.swipeToClose.value,
                      onChanged: (value) => settings.swipeToClose.value = value,
                    ),
                    const SettingsLabel('Video'),
                    SwitchRow(
                      title: 'Start muted',
                      subtitle:
                          'Videos play without sound until you turn it up',
                      value: settings.muteVideos.value,
                      onChanged: (value) => settings.muteVideos.value = value,
                    ),
                    ChoiceRow<VideoResolution>(
                      title: 'Quality',
                      values: videoQualities,
                      label: videoQualityLabel,
                      selected: settings.videoResolution.value,
                      onPick: (value) => settings.videoResolution.value = value,
                    ),
                    if (!Platform.isIOS) ...[
                      const SettingsLabel('Downloads'),
                      LinkRow(
                        title: const Text('Save to'),
                        subtitle: downloadPath != null
                            ? FileDownloader.displayPath(downloadPath)
                            : null,
                        chevron: true,
                        onTap: () async {
                          final String? result =
                              await FileDownloader.pickDirectory(
                                initial: downloadPath,
                              );
                          if (result != null) {
                            unawaited(
                              FileDownloader.forgetDirectory(downloadPath),
                            );
                            settings.downloadPath.value = result;
                          }
                        },
                      ),
                    ],
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
