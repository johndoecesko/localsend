import 'package:flutter/material.dart';
import 'package:localsend_app/config/app_name.dart';
import 'package:localsend_app/gen/assets.gen.dart';

class LocalSendLogo extends StatelessWidget {
  final bool withText;

  const LocalSendLogo({required this.withText});

  @override
  Widget build(BuildContext context) {
    // The logo has its own colors, with a lighter body for dark backgrounds.
    final asset = Theme.of(context).brightness == Brightness.dark ? Assets.img.soykaDark : Assets.img.soykaLight;
    final logo = asset.image(
      width: 200,
      height: 200,
    );

    if (withText) {
      return Column(
        children: [
          logo,
          const Text(
            appDisplayName,
            style: TextStyle(fontSize: 36, fontWeight: FontWeight.bold),
            textAlign: TextAlign.center,
          ),
        ],
      );
    } else {
      return logo;
    }
  }
}
