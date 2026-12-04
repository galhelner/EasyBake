import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:easy_bake_mobile/l10n/app_localizations.dart';

import '../../providers/recipe_providers.dart';

class RecipeListHeader extends ConsumerWidget {
  final TextEditingController searchController;
  final ValueChanged<String> onSearchChanged;
  final bool showSearch;
  final VoidCallback onCreateFolder;
  final VoidCallback onCreateRecipe;

  const RecipeListHeader({
    super.key,
    required this.searchController,
    required this.onSearchChanged,
    required this.onCreateFolder,
    required this.onCreateRecipe,
    this.showSearch = true,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 10, 16, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              if (showSearch) ...[
                const _ViewTogglePill(),
                const SizedBox(width: 10),
                _CreateFolderButton(onPressed: onCreateFolder),
              ],
              const Spacer(),
              _AddRecipeButton(onPressed: onCreateRecipe),
            ],
          ),
          if (showSearch) ...[
            const SizedBox(height: 12),
            _SearchInput(
              controller: searchController,
              onChanged: onSearchChanged,
            ),
          ],
          const SizedBox(height: 6),
        ],
      ),
    );
  }
}

class _AddRecipeButton extends StatefulWidget {
  final VoidCallback onPressed;

  const _AddRecipeButton({required this.onPressed});

  @override
  State<_AddRecipeButton> createState() => _AddRecipeButtonState();
}

class _AddRecipeButtonState extends State<_AddRecipeButton> {
  bool _isPressed = false;

  void _setPressed(bool value) {
    if (_isPressed == value) return;
    setState(() {
      _isPressed = value;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return GestureDetector(
      onTapDown: (_) => _setPressed(true),
      onTapUp: (_) => _setPressed(false),
      onTapCancel: () => _setPressed(false),
      child: AnimatedScale(
        scale: _isPressed ? 0.96 : 1.0,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOutCubic,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: widget.onPressed,
            borderRadius: BorderRadius.circular(14),
            child: Ink(
              height: 42,
              padding: const EdgeInsetsDirectional.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFFEAF3FD), Color(0xFFDDEBFF)],
                  begin: AlignmentDirectional.topStart,
                  end: AlignmentDirectional.bottomEnd,
                ),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: const Color(0xFF8BB3D6).withValues(alpha: 0.55),
                ),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF8BB3D6).withValues(alpha: 0.18),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.add_rounded,
                    size: 19,
                    color: Color(0xFF2F5D7E),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    l10n.addButtonLabel,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF0F3559),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CreateFolderButton extends StatelessWidget {
  final VoidCallback onPressed;

  const _CreateFolderButton({required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 42,
      width: 42,
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(14),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFDCE7F1), width: 1),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF17324B).withValues(alpha: 0.05),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: const Center(
              child: Icon(
                Icons.create_new_folder_outlined,
                color: Color(0xFF2E4E69),
                size: 20,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ViewTogglePill extends ConsumerWidget {
  const _ViewTogglePill();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final viewMode = ref.watch(recipeViewModeProvider);
    final isListMode = viewMode == 'list';

    return Container(
      height: 42,
      padding: const EdgeInsetsDirectional.all(3),
      decoration: BoxDecoration(
        color: const Color(0xFFE3ECF5),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFD4E2EE)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _ViewSegment(
            icon: Icons.grid_view_rounded,
            isSelected: !isListMode,
            onTap: () {
              if (isListMode) {
                ref.read(recipeViewModeProvider.notifier).toggle();
              }
            },
          ),
          const SizedBox(width: 2),
          _ViewSegment(
            icon: Icons.view_agenda_outlined,
            isSelected: isListMode,
            onTap: () {
              if (!isListMode) {
                ref.read(recipeViewModeProvider.notifier).toggle();
              }
            },
          ),
        ],
      ),
    );
  }
}

class _ViewSegment extends StatelessWidget {
  const _ViewSegment({
    required this.icon,
    required this.isSelected,
    required this.onTap,
  });

  final IconData icon;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutCubic,
        width: 36,
        height: 34,
        decoration: BoxDecoration(
          color: isSelected ? Colors.white : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: const Color(0xFF17324B).withValues(alpha: 0.08),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Icon(
          icon,
          size: 18,
          color: isSelected
              ? const Color(0xFF0F3559)
              : const Color(0xFF5D7489),
        ),
      ),
    );
  }
}

class _SearchInput extends StatefulWidget {
  final TextEditingController controller;
  final ValueChanged<String> onChanged;

  const _SearchInput({required this.controller, required this.onChanged});

  @override
  State<_SearchInput> createState() => _SearchInputState();
}

class _SearchInputState extends State<_SearchInput> {
  final FocusNode _focusNode = FocusNode(skipTraversal: true);
  bool _isFocused = false;

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(_onFocusChange);
  }

  @override
  void dispose() {
    _focusNode.removeListener(_onFocusChange);
    _focusNode.dispose();
    super.dispose();
  }

  void _onFocusChange() {
    setState(() {
      _isFocused = _focusNode.hasFocus;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      height: 50,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.96),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: _isFocused
              ? const Color(0xFF2E4E69)
              : const Color(0xFFDCE7F1),
          width: _isFocused ? 1.6 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF17324B).withValues(
              alpha: _isFocused ? 0.09 : 0.05,
            ),
            blurRadius: _isFocused ? 16 : 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: TextField(
        controller: widget.controller,
        focusNode: _focusNode,
        onChanged: widget.onChanged,
        textAlignVertical: TextAlignVertical.center,
        style: const TextStyle(
          fontSize: 15,
          color: Color(0xFF0F3559),
          fontWeight: FontWeight.w500,
        ),
        decoration: InputDecoration(
          border: InputBorder.none,
          isDense: true,
          contentPadding: const EdgeInsetsDirectional.symmetric(
            horizontal: 14,
            vertical: 13,
          ),
          hintText: l10n.searchRecipesHint,
          hintStyle: const TextStyle(
            fontSize: 15,
            color: Color(0xFF7D90A5),
            fontWeight: FontWeight.w400,
          ),
          prefixIcon: Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(14, 0, 10, 0),
            child: Icon(
              Icons.search_rounded,
              color: _isFocused
                  ? const Color(0xFF2E4E69)
                  : const Color(0xFF5D7489),
              size: 21,
            ),
          ),
          prefixIconConstraints: const BoxConstraints(
            minWidth: 0,
            minHeight: 50,
          ),
          suffixIcon: widget.controller.text.isNotEmpty
              ? Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(0, 0, 12, 0),
                  child: GestureDetector(
                    onTap: () {
                      widget.controller.clear();
                      widget.onChanged('');
                    },
                    child: const Icon(
                      Icons.close_rounded,
                      color: Color(0xFF5D7489),
                      size: 20,
                    ),
                  ),
                )
              : null,
          suffixIconConstraints: const BoxConstraints(
            minWidth: 0,
            minHeight: 50,
          ),
        ),
      ),
    );
  }
}
