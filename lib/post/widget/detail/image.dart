import 'dart:math';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:e1547/post/post.dart';
import 'package:e1547/shared/shared.dart';
import 'package:flutter/material.dart';

const double postImageLeast = 0.4;
const double postImageNoticeShare = 0.5;

Color imageGroundColor(ThemeData theme) => Color.alphaBlend(
  Colors.black.withValues(alpha: 0.3),
  theme.scaffoldBackgroundColor,
);

class PostImageArea extends StatelessWidget {
  const PostImageArea({super.key, required this.post, this.onOpen});

  final Post post;
  final VoidCallback? onOpen;

  @override
  Widget build(BuildContext context) {
    if (post is Ghost) {
      return AspectRatio(
        aspectRatio: post.aspectRatio,
        child: const Bone(
          width: double.infinity,
          height: double.infinity,
          borderRadius: BorderRadius.zero,
        ),
      );
    }
    final double screen = MediaQuery.sizeOf(context).height;
    if (postImageNotice(context, post) case final notice?) {
      return SizedBox(height: screen * postImageNoticeShare, child: notice);
    }
    return LayoutBuilder(
      builder: (context, box) {
        final double width = box.maxWidth;
        final double natural = post.width > 0 && post.height > 0
            ? width * post.height / post.width
            : screen * postImageLeast;
        final double height = max(natural, screen * postImageLeast);
        final Color ground = imageGroundColor(Theme.of(context));
        return SizedBox(
          height: height,
          child: Stack(
            fit: StackFit.expand,
            children: [
              DismissFade(child: ColoredBox(color: ground)),
              Center(
                child: SizedBox(
                  width: width,
                  height: natural,
                  child: ContentHero(
                    tag: post.link,
                    content: FittedContent(
                      fit: BoxFit.cover,
                      aspectRatio: post.aspectRatio,
                    ),
                    child: ImageCacheSizeProvider(
                      size: context.watch<ImageCacheSize?>()?.size,
                      child: switch (post.type) {
                        PostType.video => PostDetailVideo(post: post),
                        _ => PostDetailImage(post: post),
                      },
                    ),
                  ),
                ),
              ),
              if (onOpen case final onOpen?)
                Material(
                  type: MaterialType.transparency,
                  child: InkWell(
                    hoverColor: Colors.transparent,
                    onTap: switch (post.type) {
                      PostType.video => () {
                        final VideoPlayer? player = post.getVideo(context);
                        if (player == null) return onOpen();
                        player.state.playing ? player.pause() : player.play();
                      },
                      _ => onOpen,
                    },
                  ),
                ),
              Positioned(
                top: 26,
                right: 10,
                child: DismissFade(child: PostHideAgain(post: post)),
              ),
              if (post.type == PostType.video)
                Positioned(
                  left: 4,
                  right: 4,
                  bottom: 0,
                  child: DismissFade(
                    child: Row(
                      children: [
                        const Card(
                          elevation: 0,
                          color: Colors.black12,
                          child: VideoServiceVolumeControl(),
                        ),
                        const Spacer(),
                        if (onOpen != null)
                          Card(
                            elevation: 0,
                            color: Colors.black12,
                            child: InkWell(
                              onTap: onOpen,
                              child: const Padding(
                                padding: EdgeInsets.all(4),
                                child: Icon(
                                  Icons.fullscreen,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class PostDetailImage extends StatefulWidget {
  const PostDetailImage({super.key, required this.post});

  final Post post;

  @override
  State<PostDetailImage> createState() => _PostDetailImageState();
}

class _PostDetailImageState extends State<PostDetailImage> {
  ImageLoadController load = ImageLoadController();
  int attempt = 0;

  @override
  void dispose() {
    load.dispose();
    super.dispose();
  }

  Future<void> retry() async {
    final String? url = widget.post.sample ?? widget.post.file;
    if (url != null) await CachedNetworkImage.evictFromCache(url);
    if (!mounted) return;
    setState(() {
      load.dispose();
      load = ImageLoadController();
      attempt++;
    });
  }

  @override
  Widget build(BuildContext context) {
    final Post post = widget.post;
    final int? lowRes = context.watch<ImageCacheSize?>()?.size;
    return ListenableBuilder(
      listenable: load,
      builder: (context, child) {
        final ImageLoad state = load.value;
        if (state is ImageFailed) return PostImageFailure(onRetry: retry);
        return Stack(
          fit: StackFit.expand,
          children: [
            child!,
            ImageLoadOverlay(load: load, locate: (size) => Offset.zero & size),
          ],
        );
      },
      child: PostImageWidget(
        key: ValueKey(attempt),
        post: post,
        size: PostImageSize.sample,
        fit: BoxFit.cover,
        showProgress: false,
        lowResCacheSize: lowRes,
        load: load,
      ),
    );
  }
}

class PostImageFailure extends StatelessWidget {
  const PostImageFailure({super.key, required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: 12,
        children: [
          const HexagonalLoadingIndicator(state: HexagonState.failed, size: 44),
          const Text(
            'The image did not load',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
          ),
          PostImageAction(label: 'Retry', onPressed: onRetry),
        ],
      ),
    ),
  );
}

class PostDetailVideo extends StatelessWidget {
  const PostDetailVideo({super.key, required this.post});

  final Post post;

  @override
  Widget build(BuildContext context) {
    final VideoPlayer? player = post.getVideo(context);
    return Stack(
      alignment: Alignment.center,
      fit: StackFit.expand,
      children: [
        PostVideoWidget(post: post),
        if (player != null)
          Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
              child: VideoButton(player: player),
            ),
          ),
      ],
    );
  }
}
