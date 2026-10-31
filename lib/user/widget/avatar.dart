import 'package:cached_network_image/cached_network_image.dart';
import 'package:e1547/client/client.dart';
import 'package:e1547/post/post.dart';
import 'package:e1547/query/query.dart';
import 'package:e1547/shared/shared.dart';
import 'package:e1547/traits/data/client.dart';
import 'package:e1547/user/user.dart';
import 'package:flutter/material.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:flutter_sub/flutter_sub.dart';

class IdentityAvatar extends StatelessWidget {
  const IdentityAvatar(this.id, {super.key, this.radius = 20});

  final int id;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Consumer<TraitsClient>(
      builder: (context, client, child) => SubStream(
        create: () => client.getOrNull(id).stream,
        builder: (context, snapshot) =>
            Avatar(snapshot.data?.avatar, radius: radius),
      ),
    );
  }
}

class UserAvatar extends StatelessWidget {
  const UserAvatar({
    super.key,
    required this.id,
    required this.userId,
    required this.hasCroppedAvatar,
    this.media,
    this.radius = 20,
    this.borderRadius,
    this.onTap,
  });

  final int? id;
  final int userId;
  final bool hasCroppedAvatar;
  final String? media;
  final double radius;
  final BorderRadius? borderRadius;
  final VoidCallback? onTap;

  String? _cropped(int id, String? reference) =>
      !hasCroppedAvatar || reference == null
      ? null
      : croppedAvatarUrl(reference: reference, userId: userId, avatarId: id);

  @override
  Widget build(BuildContext context) {
    final int? id = this.id;
    if (id == null) {
      return Avatar(
        null,
        radius: radius,
        borderRadius: borderRadius,
        onTap: onTap,
      );
    }
    final VoidCallback open = onTap ?? () => pushPostLoadingPage(context, id);
    if (_cropped(id, media) case final String url) {
      return Avatar(
        url,
        radius: radius,
        borderRadius: borderRadius,
        onTap: open,
      );
    }
    final Client client = context.watch<Client>();
    return QueryBuilder(
      query: client.posts.useGet(id: id),
      builder: (context, state) {
        final Post? post = state.data;
        return Avatar(
          switch (post) {
            null => null,
            final post when !post.isDeleted =>
              _cropped(id, post.sample ?? post.preview ?? post.file) ??
                  post.sample,
            final post => post.sample,
          },
          radius: radius,
          borderRadius: borderRadius,
          onTap: onTap ?? (post == null ? null : open),
        );
      },
    );
  }
}

class UserSummaryAvatar extends StatelessWidget {
  const UserSummaryAvatar({
    super.key,
    required this.userId,
    this.media,
    this.radius = 20,
    this.borderRadius,
    this.onTap,
  });

  final int userId;
  final String? media;
  final double radius;
  final BorderRadius? borderRadius;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    if (isSkeleton(context)) {
      return switch (borderRadius) {
        final borderRadius? => Bone(
          width: radius * 2,
          height: radius * 2,
          borderRadius: borderRadius,
        ),
        null => Bone.circle(size: radius * 2),
      };
    }
    final Client client = context.watch<Client>();
    return QueryBuilder(
      query: client.users.usePartial(id: userId),
      builder: (context, state) => UserAvatar(
        id: state.data?.avatarId,
        userId: userId,
        hasCroppedAvatar: state.data?.hasCroppedAvatar ?? false,
        media: media,
        radius: radius,
        borderRadius: borderRadius,
        onTap: onTap,
      ),
    );
  }
}

class PostAvatar extends StatelessWidget {
  const PostAvatar({
    super.key,
    required this.id,
    required this.userId,
    required this.hasCroppedAvatar,
  });

  final int? id;
  final int userId;
  final bool hasCroppedAvatar;

  @override
  Widget build(BuildContext context) {
    if (id == null) {
      return const EmptyAvatar();
    }
    return UserAvatar(
      id: id,
      userId: userId,
      hasCroppedAvatar: hasCroppedAvatar,
    );
  }
}

BoxDecoration avatarShape(BorderRadius? borderRadius) => borderRadius == null
    ? const BoxDecoration(shape: BoxShape.circle)
    : BoxDecoration(borderRadius: borderRadius);

class Avatar extends StatelessWidget {
  const Avatar(
    this.url, {
    super.key,
    this.onTap,
    this.radius = 20,
    this.borderRadius,
  });

  final String? url;
  final double radius;
  final BorderRadius? borderRadius;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => MouseCursorRegion(
    onTap: onTap,
    child: switch (url) {
      final url? => Container(
        decoration: avatarShape(borderRadius),
        clipBehavior: Clip.antiAlias,
        width: radius * 2,
        height: radius * 2,
        child: CachedNetworkImage(
          imageUrl: url,
          fit: BoxFit.cover,
          cacheManager: context.read<BaseCacheManager>(),
          placeholder: (context, url) =>
              EmptyAvatar(radius: radius, borderRadius: borderRadius),
          errorWidget: (context, url, error) =>
              EmptyAvatar(radius: radius, borderRadius: borderRadius),
          fadeInDuration: Duration.zero,
          fadeOutDuration: Duration.zero,
        ),
      ),
      null => EmptyAvatar(radius: radius, borderRadius: borderRadius),
    },
  );
}

class EmptyAvatar extends StatelessWidget {
  const EmptyAvatar({super.key, this.radius = 20, this.borderRadius});

  final double radius;
  final BorderRadius? borderRadius;

  @override
  Widget build(BuildContext context) => Container(
    decoration: avatarShape(borderRadius),
    clipBehavior: Clip.antiAlias,
    width: radius * 2,
    height: radius * 2,
    child: Image.asset('assets/icon/app/user.png'),
  );
}
