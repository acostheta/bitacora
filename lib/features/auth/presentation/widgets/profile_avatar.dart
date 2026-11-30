import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../../../data/models/user_profile_model.dart';

class ProfileAvatar extends StatelessWidget {
  const ProfileAvatar({super.key, required this.profile, this.radius = 36});

  final UserProfileModel? profile;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final avatarUrl = profile?.avatarUrl;
    final initials = profile?.iniciales ?? '?';

    return CircleAvatar(
      radius: radius,
      backgroundColor: Theme.of(context).colorScheme.primaryContainer,
      backgroundImage:
          avatarUrl != null && avatarUrl.isNotEmpty
              ? CachedNetworkImageProvider(avatarUrl)
              : null,
      child:
          avatarUrl == null || avatarUrl.isEmpty
              ? Text(
                initials,
                style: TextStyle(
                  fontSize: radius * 0.7,
                  fontWeight: FontWeight.w700,
                  color: Theme.of(context).colorScheme.onPrimaryContainer,
                ),
              )
              : null,
    );
  }
}
