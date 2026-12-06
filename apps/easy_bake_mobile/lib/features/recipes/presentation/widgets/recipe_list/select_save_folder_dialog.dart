import 'package:easy_bake_mobile/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../domain/models/folder_model.dart';
import '../../providers/recipe_providers.dart';

/// Prompts the user to pick a target folder (or root My Recipes) when saving a recipe.
/// Returns `'__root__'` for root, a folder ID string, or `null` if cancelled.
class SelectSaveFolderDialog extends ConsumerWidget {
  const SelectSaveFolderDialog({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final foldersAsync = ref.watch(foldersListProvider);

    return AlertDialog(
      title: Text(l10n.recipeOfTheDaySaveFolderTitle),
      contentPadding: const EdgeInsetsDirectional.fromSTEB(8, 16, 8, 8),
      content: foldersAsync.when(
        data: (folders) {
          final sortedFolders = _buildSortedFolders(folders);

          return SizedBox(
            width: double.maxFinite,
            height: 280,
            child: ListView(
              shrinkWrap: true,
              children: [
                ListTile(
                  leading: const Icon(
                    Icons.folder_open_outlined,
                    color: Color(0xFF2F5D7E),
                  ),
                  title: Text(
                    l10n.recipeOfTheDayRootFolderOption,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF0F3559),
                    ),
                  ),
                  onTap: () => Navigator.of(context).pop('__root__'),
                ),
                if (sortedFolders.isNotEmpty) const Divider(height: 1),
                ...sortedFolders.map((folder) {
                  final depth = _getDepth(folder, folders);

                  return ListTile(
                    contentPadding: EdgeInsetsDirectional.only(
                      start: 16.0 + (depth * 16.0),
                      end: 16.0,
                    ),
                    leading: const Icon(
                      Icons.folder_rounded,
                      color: Color(0xFF8BB3D6),
                    ),
                    title: Text(
                      folder.name,
                      style: const TextStyle(
                        color: Color(0xFF17324B),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    onTap: () => Navigator.of(context).pop(folder.id),
                  );
                }),
              ],
            ),
          );
        },
        loading: () => const SizedBox(
          height: 140,
          child: Center(
            child: CircularProgressIndicator(color: Color(0xFF8BB3D6)),
          ),
        ),
        error: (err, _) => Padding(
          padding: const EdgeInsetsDirectional.all(16.0),
          child: Text(
            err.toString(),
            style: const TextStyle(color: Colors.red),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(
            l10n.cancelButtonLabel,
            style: const TextStyle(color: Color(0xFF6B859D)),
          ),
        ),
      ],
    );
  }

  List<FolderModel> _buildSortedFolders(List<FolderModel> allFolders) {
    final result = <FolderModel>[];
    final byParent = <String?, List<FolderModel>>{};
    for (final f in allFolders) {
      byParent.putIfAbsent(f.parentId, () => []).add(f);
    }

    void traverse(String? parentId) {
      final children = byParent[parentId] ?? [];
      children.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
      for (final child in children) {
        result.add(child);
        traverse(child.id);
      }
    }

    traverse(null);
    return result;
  }

  int _getDepth(FolderModel folder, List<FolderModel> allFolders) {
    var depth = 0;
    var current = folder;
    final map = {for (final f in allFolders) f.id: f};
    while (current.parentId != null && map.containsKey(current.parentId)) {
      depth++;
      current = map[current.parentId]!;
      if (depth > 10) break;
    }
    return depth;
  }
}
