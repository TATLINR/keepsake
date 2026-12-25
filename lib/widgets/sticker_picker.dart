import 'package:flutter/material.dart';

import '../models/sticker_catalog.dart';
import 'sticker_art.dart';

/// Seçilen çıkartmayı döner; vazgeçilirse `null`.
Future<String?> showStickerPicker(BuildContext context) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (context) => const _StickerPicker(),
  );
}

class _StickerPicker extends StatelessWidget {
  const _StickerPicker();

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: kStickerGroups.length,
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.55,
        child: Column(
          children: [
            TabBar(
              isScrollable: true,
              tabAlignment: TabAlignment.start,
              tabs: [for (final g in kStickerGroups) Tab(text: g.label)],
            ),
            Expanded(
              child: TabBarView(
                children: [
                  for (final group in kStickerGroups)
                    GridView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
                      gridDelegate:
                          const SliverGridDelegateWithMaxCrossAxisExtent(
                        maxCrossAxisExtent: 88,
                        mainAxisSpacing: 10,
                        crossAxisSpacing: 10,
                      ),
                      itemCount: group.items.length,
                      itemBuilder: (context, i) => InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () => Navigator.of(context).pop(group.items[i]),
                        child: Padding(
                          padding: const EdgeInsets.all(6),
                          child: StickerArt(group.items[i], size: 70),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
