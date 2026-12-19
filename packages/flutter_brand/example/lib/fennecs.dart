import 'package:flutter/material.dart';
import 'package:pickforge_brand/pickforge_brand.dart';

/// Open from the example with --dart-define=FENNECS=true.
class FennecGallery extends StatefulWidget {
  const FennecGallery({super.key});

  @override
  State<FennecGallery> createState() => _FennecGalleryState();
}

class _FennecGalleryState extends State<FennecGallery> {
  var character = ForgeFennecCharacter.caliope;
  var state = ForgeFennecState.idle;

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(ForgeSpacing.inset),
    children: [
      Center(
        child: ForgeFennec(
          character: character,
          state: state,
          size: const Size(284, 216),
        ),
      ),
      Center(
        child: Text(
          character.label,
          style: Theme.of(context).textTheme.headlineMedium,
        ),
      ),
      const SizedBox(height: ForgeSpacing.lg),
      Wrap(
        alignment: WrapAlignment.center,
        children: [
          for (final item in ForgeFennecCharacter.values)
            Semantics(
              selected: item == character,
              child: IconButton(
                tooltip: item.label,
                onPressed: () => setState(() => character = item),
                icon: ForgeFennec(
                  character: item,
                  compact: true,
                  animate: false,
                  size: const Size.square(40),
                ),
              ),
            ),
        ],
      ),
      const SizedBox(height: ForgeSpacing.lg),
      Wrap(
        alignment: WrapAlignment.center,
        spacing: ForgeSpacing.sm,
        children: [
          for (final mode in ForgeFennecState.values)
            ChoiceChip(
              label: Text(mode.name),
              selected: state == mode,
              onSelected: (_) => setState(() => state = mode),
            ),
        ],
      ),
    ],
  );
}
