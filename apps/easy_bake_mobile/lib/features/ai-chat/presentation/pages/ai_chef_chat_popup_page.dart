import 'dart:async';
import 'dart:math';
import 'dart:ui' show lerpDouble;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import '../../../../core/widgets/app_toast.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:easy_bake_mobile/l10n/app_localizations.dart';

import '../../../auth/presentation/providers/auth_notifier.dart';
import '../../../recipes/domain/models/recipe_model.dart';
import '../../../recipes/presentation/pages/recipe_details_page.dart';
import '../../../recipes/presentation/widgets/recipe_list/delete_confirmation_dialog.dart';
import '../../../recipes/presentation/widgets/recipe_list/deleting_status_card.dart';
import '../../data/services/chat_service.dart';
import '../widgets/ai_chef_chat_popup_composer.dart';
import '../widgets/ai_chef_chat_popup_header.dart';
import '../widgets/ai_chef_hero_anchor.dart';
import '../widgets/ai_chef_loading_card.dart';
import '../widgets/ai_chef_message_bubble.dart';
import '../widgets/chat_message_builder.dart';
import '../../../home/presentation/pages/home_tabs_page.dart';
import '../../../shopping-list/presentation/providers/shopping_list_providers.dart';

Future<void> showAiChefChatPopup(
  BuildContext context, {
  required String pageContext,
  required ChatService chatService,
  ValueChanged<Map<String, dynamic>>? onOpenRecipeCreated,
  String? recipeId,
}) {
  return showAiChefChatPopupDialog(
    context,
    pageContext: pageContext,
    chatService: chatService,
    onOpenRecipeCreated: onOpenRecipeCreated,
    recipeId: recipeId,
  );
}

void notifyRecipeSaved(String recipeName) {
  notifyRecipeSavedInDialog(recipeName);
}

final _chatDialogStateKey = GlobalKey<_AiChefChatPopupDialogState>();

typedef _AiChefTargetBounds = ({Rect dialogRect, Rect avatarRect});

Future<void> showAiChefChatPopupDialog(
  BuildContext context, {
  required String pageContext,
  required ChatService chatService,
  ValueChanged<Map<String, dynamic>>? onOpenRecipeCreated,
  String? recipeId,
}) {
  final origin = AiChefHeroAnchor.consumeOrigin();
  final disableAnimations = MediaQuery.disableAnimationsOf(context);
  final targetBoundsNotifier = ValueNotifier<_AiChefTargetBounds?>(null);
  final dialogSlotKey = GlobalKey();
  final dialogContainerKey = GlobalKey();
  final headerAvatarKey = GlobalKey();

  void measureTargetBounds() {
    final slotBox =
        dialogSlotKey.currentContext?.findRenderObject() as RenderBox?;
    final containerBox =
        dialogContainerKey.currentContext?.findRenderObject() as RenderBox?;
    final avatarBox =
        headerAvatarKey.currentContext?.findRenderObject() as RenderBox?;
    if (slotBox == null ||
        containerBox == null ||
        avatarBox == null ||
        !slotBox.hasSize ||
        !containerBox.hasSize ||
        !avatarBox.hasSize) {
      return;
    }
    final slotTopLeft = slotBox.localToGlobal(Offset.zero);
    final avatarLocalOffset = avatarBox.localToGlobal(
      Offset.zero,
      ancestor: containerBox,
    );
    final measured = (
      dialogRect: slotTopLeft & containerBox.size,
      avatarRect: (slotTopLeft + avatarLocalOffset) & avatarBox.size,
    );
    if (targetBoundsNotifier.value != measured) {
      targetBoundsNotifier.value = measured;
    }
  }

  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    barrierColor: Colors.black54,
    transitionDuration: disableAnimations
        ? Duration.zero
        : const Duration(milliseconds: 520),
    pageBuilder: (dialogContext, animation, secondaryAnimation) =>
        _AiChefChatPopupDialog(
      key: _chatDialogStateKey,
      pageContext: pageContext,
      recipeId: recipeId,
      chatService: chatService,
      onOpenRecipeCreated: onOpenRecipeCreated,
      openAnimation: animation,
      origin: origin,
      disableAnimations: disableAnimations,
      dialogSlotKey: dialogSlotKey,
      dialogContainerKey: dialogContainerKey,
      headerAvatarKey: headerAvatarKey,
      targetBoundsListenable: targetBoundsNotifier,
    ),
    transitionBuilder: (dialogContext, animation, secondaryAnimation, child) {
      if (origin == null || disableAnimations) {
        return child;
      }

      if (targetBoundsNotifier.value == null) {
        WidgetsBinding.instance.addPostFrameCallback(
          (_) => measureTargetBounds(),
        );
      }

      return Stack(
        children: [
          child,
          ValueListenableBuilder<_AiChefTargetBounds?>(
            valueListenable: targetBoundsNotifier,
            builder: (context, targetBounds, _) {
              return AnimatedBuilder(
                animation: animation,
                builder: (context, _) {
                  if (animation.value <= 0.0 || animation.value >= 1.0) {
                    return const SizedBox.shrink();
                  }
                  return FlyingPierreAvatar(
                    animation: animation,
                    originRect: origin.avatarRect,
                    targetRect: targetBounds?.avatarRect ?? origin.avatarRect,
                    logoAssetPath: origin.logoAssetPath,
                  );
                },
              );
            },
          ),
        ],
      );
    },
  );
}

void notifyRecipeSavedInDialog(String recipeName) {
  _chatDialogStateKey.currentState?.addRecipeSavedConfirmation(recipeName);
}

class _AiChefChatPopupDialog extends ConsumerStatefulWidget {
  const _AiChefChatPopupDialog({
    super.key,
    required this.pageContext,
    required this.chatService,
    this.onOpenRecipeCreated,
    required this.openAnimation,
    required this.disableAnimations,
    required this.dialogSlotKey,
    required this.dialogContainerKey,
    required this.headerAvatarKey,
    required this.targetBoundsListenable,
    this.origin,
    this.recipeId,
  });

  final String pageContext;
  final String? recipeId;
  final ChatService chatService;
  final ValueChanged<Map<String, dynamic>>? onOpenRecipeCreated;
  final Animation<double> openAnimation;
  final AiChefOriginSnapshot? origin;
  final bool disableAnimations;
  final GlobalKey dialogSlotKey;
  final GlobalKey dialogContainerKey;
  final GlobalKey headerAvatarKey;
  final ValueNotifier<_AiChefTargetBounds?> targetBoundsListenable;

  @override
  ConsumerState<_AiChefChatPopupDialog> createState() =>
      _AiChefChatPopupDialogState();
}

class _AiChefChatPopupDialogState
    extends ConsumerState<_AiChefChatPopupDialog> {
  final TextEditingController _questionController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final List<ChatMessage> _messages = [];

  StreamSubscription<ChatEvent>? _chatSubscription;
  late final String _sessionId;
  bool _isAwaitingResponse = false;
  bool _isServiceOnline = false;
  bool _isRefreshingConnection = false;
  bool _isCheckingInitialConnection = true;
  int? _typingMessageIndex;
  int? _currentAiResponseMessageIndex;
  bool _recipeIntentAnnounced = false;
  bool _showToast = false;
  Timer? _toastTimer;

  String get _normalizedPageContext {
    final normalized = widget.pageContext.trim().toLowerCase();
    if (normalized == 'recipe_details') {
      return 'recipe_detail';
    }
    if (normalized == 'home' || normalized == 'recipe_detail') {
      return normalized;
    }
    return 'home';
  }

  @override
  void initState() {
    super.initState();
    final random = Random();
    final time = DateTime.now().millisecondsSinceEpoch;
    _sessionId = 'session_${time}_${random.nextInt(1000000)}';
    _initializeConnectionState();
  }

  @override
  void dispose() {
    _chatSubscription?.cancel();
    _toastTimer?.cancel();
    _questionController.dispose();
    _scrollController.dispose();
    widget.targetBoundsListenable.dispose();
    super.dispose();
  }

  Future<void> _initializeConnectionState() async {
    final isOnline = await widget.chatService.pingService();
    if (!mounted) {
      return;
    }

    final l10n = AppLocalizations.of(context)!;
    final authState = ProviderScope.containerOf(
      context,
      listen: false,
    ).read(authNotifierProvider);
    final fullName = authState.fullName?.trim();
    final greeting = fullName != null && fullName.isNotEmpty
        ? l10n.aiChefGreetingWithName(fullName)
        : l10n.aiChefGreetingWithoutName;

    final historyMessages = <ChatMessage>[];
    if (isOnline) {
      try {
        final history = await widget.chatService.getChatHistory(
          pageContext: _normalizedPageContext,
          recipeId: widget.recipeId,
        );
        for (final item in history) {
          final content = item['content']?.toString() ?? '';
          final isAi = item['isAi'] as bool? ?? false;
          final messageType = item['messageType']?.toString() ?? 'text';
          final metadata = item['metadata'];

          if (messageType == 'recipePreview' && metadata is Map) {
            final recipeMap = Map<String, dynamic>.from(metadata);
            final metadataTitle = recipeMap['title']?.toString().trim() ?? '';
            final recipeTitle = metadataTitle.isNotEmpty
                ? metadataTitle
                : (content.isNotEmpty ? content : l10n.aiChefYourRecipeFallback);
            final displayText =
                content.isNotEmpty && content != metadataTitle ? content : '';
            historyMessages.add(
              ChatMessage.recipePreview(
                recipeTitle: recipeTitle,
                recipePayload: recipeMap,
                imageUrl: 'assets/default_recipe.jpg',
              ).copyWith(text: displayText),
            );
          } else if (messageType == 'searchResults' && metadata is Map) {
            historyMessages.add(
              ChatMessage.searchResults(
                recipes: metadata['recipes'] as List<dynamic>? ?? [],
              ).copyWith(text: content),
            );
          } else if (messageType == 'shoppingListAdded' && metadata is Map) {
            historyMessages.add(
              ChatMessage.shoppingListAdded(
                items: List<String>.from(metadata['items'] ?? const []),
              ).copyWith(text: content),
            );
          } else if (messageType == 'swapSummary' && metadata is Map) {
            final displayText =
                content.isNotEmpty && content != 'Suggested Substitutions'
                ? content
                : '';
            historyMessages.add(
              ChatMessage.swapSummary(
                title: l10n.aiChefSuggestedSubstitutionsTitle,
                swaps: List<String>.from(metadata['swaps'] ?? const []),
              ).copyWith(text: displayText),
            );
          } else if (content.isNotEmpty) {
            historyMessages.add(
              ChatMessage.text(
                content,
                sender: isAi ? ChatSender.ai : ChatSender.user,
              ),
            );
          }
        }
      } catch (_) {
        // Ignore and fallback to greeting
      }
    }

    setState(() {
      _isServiceOnline = isOnline;
      _isCheckingInitialConnection = false;
      _messages.clear();
      if (isOnline) {
        if (historyMessages.isNotEmpty) {
          _messages.addAll(historyMessages);
        } else {
          _messages.add(ChatMessage.text(greeting));
        }
      } else {
        _messages.add(ChatMessage.text(l10n.aiChefServiceUnavailableMessage));
      }
    });
    _scrollToBottom();
  }

  void _sendMessage() {
    if (_isAwaitingResponse || _isCheckingInitialConnection) {
      return;
    }

    final message = _questionController.text.trim();
    if (message.isEmpty) {
      return;
    }

    _chatSubscription?.cancel();

    setState(() {
      _messages.add(ChatMessage.text(message, sender: ChatSender.user));
      _messages.add(const ChatMessage.typing());
      _typingMessageIndex = _messages.length - 1;
      _currentAiResponseMessageIndex = null;
      _isAwaitingResponse = true;
    });

    _questionController.clear();
    _scrollToBottom();

    final contextForRequest =
        _normalizedPageContext == 'recipe_detail' &&
            (widget.recipeId == null || widget.recipeId!.trim().isEmpty)
        ? 'home'
        : _normalizedPageContext;

    _recipeIntentAnnounced = false;
    _startChatRequest(message, contextForRequest);
  }

  void _startChatRequest(String message, String contextForRequest) {
    _chatSubscription = widget.chatService
        .sendPrompt(
          prompt: message,
          pageContext: contextForRequest,
          sessionId: _sessionId,
          recipeId: widget.recipeId,
        )
        .listen(_handleChatEvent);
  }

  void _handleChatEvent(ChatEvent event) {
    final l10n = AppLocalizations.of(context)!;

    if (!mounted) {
      return;
    }

    switch (event.type) {
      case ChatEventType.textDelta:
        final delta = event.delta;
        if (delta == null || delta.isEmpty) {
          return;
        }

        setState(() {
          _isServiceOnline = true;
          _removeTypingIndicator();
          if (_currentAiResponseMessageIndex == null) {
            _messages.add(const ChatMessage.text(''));
            _currentAiResponseMessageIndex = _messages.length - 1;
          }

          final index = _currentAiResponseMessageIndex!;
          final existing = _messages[index];
          _messages[index] = existing.copyWith(text: '${existing.text}$delta');
        });
        _scrollToBottom();
      case ChatEventType.intentDetected:
        final intent = event.intent;
        if (intent == null ||
            _recipeIntentAnnounced ||
            !_isAwaitingResponse ||
            _currentAiResponseMessageIndex != null) {
          return;
        }

        final customMessage = event.intentMessage?.trim();
        final statusText = (customMessage != null && customMessage.isNotEmpty)
            ? customMessage
            : switch (intent) {
                'CREATE_RECIPE' => l10n.aiChefCreatingRecipeMessage,
                'ADD_TO_SHOPPING_LIST' => l10n.aiChefAddingToShoppingListMessage,
                'SEARCH_RECIPES' => l10n.aiChefSearchingRecipesMessage,
                'KITCHEN_ASSISTANT' => l10n.aiChefKitchenAssistantMessage,
                _ => null,
              };

        if (statusText == null) {
          return;
        }

        setState(() {
          _isServiceOnline = true;
          _removeTypingIndicator();
          _messages.add(ChatMessage.text(statusText));
          _messages.add(const ChatMessage.typing());
          _typingMessageIndex = _messages.length - 1;
          _recipeIntentAnnounced = true;
        });
        _scrollToBottom();
      case ChatEventType.recipeCreated:
        final recipe = event.recipe;
        final recipeTitle =
            recipe?['title']?.toString() ?? l10n.aiChefYourRecipeFallback;
        const imageUrl = 'assets/default_recipe.jpg';

        setState(() {
          _isServiceOnline = true;
          _removeTypingIndicator();
          if (_currentAiResponseMessageIndex != null &&
              _currentAiResponseMessageIndex! < _messages.length) {
            final index = _currentAiResponseMessageIndex!;
            final existing = _messages[index];
            _messages[index] = existing.copyWith(
              recipeTitle: recipeTitle,
              imageUrl: imageUrl,
              recipePayload: recipe,
            );
          } else {
            _messages.add(
              ChatMessage.text('').copyWith(
                recipeTitle: recipeTitle,
                imageUrl: imageUrl,
                recipePayload: recipe,
              ),
            );
            _currentAiResponseMessageIndex = _messages.length - 1;
          }
          _recipeIntentAnnounced = false;
        });
        _scrollToBottom();
      case ChatEventType.shoppingListAdded:
        final items = event.shoppingListItems;
        setState(() {
          _isServiceOnline = true;
          _removeTypingIndicator();
          if (_currentAiResponseMessageIndex != null &&
              _currentAiResponseMessageIndex! < _messages.length) {
            final index = _currentAiResponseMessageIndex!;
            final existing = _messages[index];
            _messages[index] = existing.copyWith(
              shoppingListItems: items != null ? List<String>.from(items) : const [],
            );
          } else {
            _messages.add(
              ChatMessage.text('').copyWith(
                shoppingListItems: items != null ? List<String>.from(items) : const [],
              ),
            );
            _currentAiResponseMessageIndex = _messages.length - 1;
          }
          _recipeIntentAnnounced = false;
        });
        _scrollToBottom();
      case ChatEventType.searchResults:
        final recipes = event.searchResults;
        if (recipes == null || recipes.isEmpty) {
          return;
        }

        setState(() {
          _isServiceOnline = true;
          _removeTypingIndicator();
          if (_currentAiResponseMessageIndex != null &&
              _currentAiResponseMessageIndex! < _messages.length) {
            final index = _currentAiResponseMessageIndex!;
            final existing = _messages[index];
            _messages[index] = existing.copyWith(
              recipes: recipes,
            );
          } else {
            _messages.add(
              ChatMessage.text('').copyWith(
                recipes: recipes,
              ),
            );
            _currentAiResponseMessageIndex = _messages.length - 1;
          }
        });
        _scrollToBottom();
      case ChatEventType.error:
        final errorMessage = _localizeChatErrorMessage(
          event.errorKind,
          l10n,
          event.isConnectionIssue,
        );

        setState(() {
          _isServiceOnline = !event.isConnectionIssue;
          _removeTypingIndicator();
          _currentAiResponseMessageIndex = null;
          _messages.add(ChatMessage.text(errorMessage));
          _recipeIntentAnnounced = false;
          _isAwaitingResponse = false;
        });
        _scrollToBottom();
      case ChatEventType.metadata:
        final metadata = event.metadata;
        final swapSuggestions = _extractSwapSuggestions(metadata);
        if (swapSuggestions.isEmpty) {
          return;
        }

        setState(() {
          _isServiceOnline = true;
          if (_currentAiResponseMessageIndex != null &&
              _currentAiResponseMessageIndex! < _messages.length) {
            final index = _currentAiResponseMessageIndex!;
            final existing = _messages[index];
            _messages[index] = existing.copyWith(
              title: l10n.aiChefSuggestedSubstitutionsTitle,
              swaps: swapSuggestions,
            );
          } else {
            _messages.add(
              ChatMessage.text('').copyWith(
                title: l10n.aiChefSuggestedSubstitutionsTitle,
                swaps: swapSuggestions,
              ),
            );
            _currentAiResponseMessageIndex = _messages.length - 1;
          }
        });
        _scrollToBottom();
        return;
      case ChatEventType.done:
        setState(() {
          _removeTypingIndicator();
          if (_currentAiResponseMessageIndex != null &&
              _currentAiResponseMessageIndex! < _messages.length) {
            final index = _currentAiResponseMessageIndex!;
            final existing = _messages[index];

            ChatMessageKind finalKind = ChatMessageKind.text;
            if (existing.recipePayload != null) {
              finalKind = ChatMessageKind.recipePreview;
            } else if (existing.shoppingListItems != null &&
                existing.shoppingListItems!.isNotEmpty) {
              finalKind = ChatMessageKind.shoppingListAdded;
            } else if (existing.recipes != null &&
                existing.recipes!.isNotEmpty) {
              finalKind = ChatMessageKind.searchResults;
            } else if (existing.swaps != null &&
                existing.swaps!.isNotEmpty) {
              finalKind = ChatMessageKind.swapSummary;
            }

            _messages[index] = existing.copyWith(kind: finalKind);
          }
          _normalizeCurrentAiResponseMessage();
          _currentAiResponseMessageIndex = null;
          _recipeIntentAnnounced = false;
          _isAwaitingResponse = false;
        });
        _scrollToBottom();
    }
  }

  String _localizeChatErrorMessage(
    ChatErrorKind? errorKind,
    AppLocalizations l10n,
    bool isConnectionIssue,
  ) {
    switch (errorKind) {
      case ChatErrorKind.emptyPrompt:
        return l10n.aiChefErrorPleaseTypeMessageFirst;
      case ChatErrorKind.sendFailed:
        return l10n.aiChefErrorCouldNotSendMessage;
      case ChatErrorKind.emptyResponse:
        return l10n.aiChefErrorEmptyResponse;
      case ChatErrorKind.streamInterrupted:
        return l10n.aiChefErrorStreamInterrupted;
      case ChatErrorKind.assistantCouldNotComplete:
        return l10n.aiChefErrorAssistantCouldNotComplete;
      case ChatErrorKind.couldNotReadServerResponse:
        return l10n.aiChefErrorCouldNotReadServerResponse;
      case ChatErrorKind.responseUnsupportedFormat:
        return l10n.aiChefErrorResponseUnsupportedFormat;
      case ChatErrorKind.unexpectedResponseFormat:
        return l10n.aiChefErrorUnexpectedResponseFormat;
      case ChatErrorKind.failedToParseServerResponse:
        return l10n.aiChefErrorFailedToParseServerResponse;
      case ChatErrorKind.requestFailed:
        return l10n.aiChefErrorRequestFailed;
      case ChatErrorKind.serverSlow:
        return l10n.aiChefErrorServerSlow;
      case ChatErrorKind.cannotReachServer:
        return l10n.aiChefErrorCannotReachServer;
      case ChatErrorKind.requestCancelled:
        return l10n.aiChefErrorRequestCancelled;
      case ChatErrorKind.unauthorized:
        return l10n.aiChefErrorUnauthorized;
      case ChatErrorKind.serverIssue:
        return l10n.aiChefErrorServerIssue;
      case ChatErrorKind.notFound:
        return l10n.aiChefErrorNotFound;
      case ChatErrorKind.rateLimited:
        return l10n.aiChefErrorRateLimited;
      case ChatErrorKind.validation:
        return l10n.aiChefErrorValidation;
      case ChatErrorKind.generic:
      case null:
        if (isConnectionIssue) {
          return l10n.aiChefErrorCannotReachServer;
        }
        return l10n.aiChefGenericErrorMessage;
    }
  }

  List<String> _extractSwapSuggestions(Map<String, dynamic>? metadata) {
    if (metadata == null || metadata.isEmpty) {
      return const [];
    }

    final candidates = [
      metadata['suggested_swaps'],
      metadata['healthier_swaps'],
      metadata['substitutions'],
      metadata['swaps'],
    ];

    final values = <String>[];
    for (final candidate in candidates) {
      if (candidate is List) {
        for (final item in candidate) {
          final text = item?.toString().trim();
          if (text != null && text.isNotEmpty) {
            values.add(text);
          }
        }
      }
    }

    return values.toSet().toList();
  }

  void _normalizeCurrentAiResponseMessage() {
    final index = _currentAiResponseMessageIndex;
    if (index == null || index < 0 || index >= _messages.length) {
      return;
    }

    final existing = _messages[index];
    if (existing.kind != ChatMessageKind.text) {
      return;
    }

    final normalized = existing.text.trimRight();
    if (normalized == existing.text) {
      return;
    }

    if (normalized.isEmpty) {
      _messages.removeAt(index);
      if (_currentAiResponseMessageIndex == index) {
        _currentAiResponseMessageIndex = null;
      }
      return;
    }

    _messages[index] = existing.copyWith(text: normalized);
  }

  void _removeTypingIndicator() {
    final typingIndex = _typingMessageIndex;
    if (typingIndex == null) {
      return;
    }

    if (typingIndex < 0 || typingIndex >= _messages.length) {
      _typingMessageIndex = null;
      return;
    }

    _messages.removeAt(typingIndex);

    if (_currentAiResponseMessageIndex != null &&
        _currentAiResponseMessageIndex! > typingIndex) {
      _currentAiResponseMessageIndex = _currentAiResponseMessageIndex! - 1;
    }

    _typingMessageIndex = null;
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) {
        return;
      }

      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
      );
    });
  }

  String _getCopyableText(ChatMessage message) {
    final l10n = AppLocalizations.of(context)!;
    switch (message.kind) {
      case ChatMessageKind.text:
        return message.text;
      case ChatMessageKind.recipePreview:
        return message.recipeTitle ?? '';
      case ChatMessageKind.swapSummary:
        final buffer = StringBuffer(message.title ?? l10n.aiChefSuggestedSubstitutionsTitle);
        if (message.swaps != null) {
          for (final swap in message.swaps!) {
            buffer.write('\n• $swap');
          }
        }
        return buffer.toString();
      case ChatMessageKind.searchResults:
        return message.text;
      case ChatMessageKind.shoppingListAdded:
        final buffer = StringBuffer(l10n.aiChefShoppingListAddedTitle);
        if (message.shoppingListItems != null) {
          for (final item in message.shoppingListItems!) {
            buffer.write('\n• $item');
          }
        }
        return buffer.toString();
      default:
        return message.text;
    }
  }

  void _copyMessageToClipboard(ChatMessage message) {
    final text = _getCopyableText(message);
    if (text.isEmpty) {
      return;
    }
    Clipboard.setData(ClipboardData(text: text));
    _showCopiedToastNotification();
  }

  void _showCopiedToastNotification() {
    _toastTimer?.cancel();
    setState(() {
      _showToast = true;
    });
    _toastTimer = Timer(const Duration(milliseconds: 1500), () {
      if (mounted) {
        setState(() {
          _showToast = false;
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    final dialogWidth = mediaQuery.size.width < 420
        ? mediaQuery.size.width * 0.92
        : 380.0;
    final maxDialogHeight = mediaQuery.size.height * 0.84;

    final curvedOpen = CurvedAnimation(
      parent: widget.openAnimation,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
    final contentFade = CurvedAnimation(
      parent: widget.openAnimation,
      curve: const Interval(0.14, 0.72, curve: Curves.easeOut),
      reverseCurve: const Interval(0.28, 0.92, curve: Curves.easeIn),
    );
    final fallbackFade = CurvedAnimation(
      parent: widget.openAnimation,
      curve: const Interval(0.0, 0.65, curve: Curves.easeOut),
      reverseCurve: const Interval(0.25, 1.0, curve: Curves.easeIn),
    );

    final dialogCard = Container(
      key: widget.dialogContainerKey,
      width: dialogWidth,
      constraints: BoxConstraints(
        maxHeight: maxDialogHeight,
        minHeight: 460,
      ),
      decoration: BoxDecoration(
        color: const Color(0xFFF6FAFF),
        borderRadius: BorderRadius.circular(20.0),
        border: Border.all(
          color: const Color(0xFFDDEBFF),
          width: 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F3559).withValues(alpha: 0.28),
            blurRadius: 32.0,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedBuilder(
              animation: Listenable.merge([
                widget.openAnimation,
                widget.targetBoundsListenable,
              ]),
              builder: (context, _) {
                final hasHero =
                    widget.origin != null && !widget.disableAnimations;
                final t = widget.openAnimation.value;
                final hasTarget = widget.targetBoundsListenable.value != null;
                final showPortrait =
                    !hasHero || t >= 1.0 || (!hasTarget && t > 0.08);
                final dotOpacity = hasHero && t < 1.0
                    ? const Interval(
                        0.68,
                        1.0,
                        curve: Curves.easeOut,
                      ).transform(t.clamp(0.0, 1.0))
                    : 1.0;

                return AiChefChatPopupHeader(
                  avatarKey: widget.headerAvatarKey,
                  showAvatarPortrait: showPortrait,
                  statusDotOpacity: dotOpacity,
                  isCheckingInitialConnection: _isCheckingInitialConnection,
                  isServiceOnline: _isServiceOnline,
                  isRefreshingConnection: _isRefreshingConnection,
                  onRefreshConnection: _refreshConnectionStatus,
                  onClose: () => Navigator.of(context).pop(),
                  onClearChat:
                      _hasClearableHistory ? _performClearChatHistory : null,
                );
              },
            ),
                  Expanded(
                    child: _isCheckingInitialConnection
                        ? AnimatedBuilder(
                            animation: widget.openAnimation,
                            builder: (context, loadingChild) {
                              final isAnimationDone =
                                  widget.disableAnimations ||
                                  widget.openAnimation.value >= 1.0;
                              return AnimatedSwitcher(
                                duration: const Duration(milliseconds: 180),
                                switchInCurve: Curves.easeOut,
                                child: isAnimationDone
                                    ? loadingChild!
                                    : const SizedBox.shrink(),
                              );
                            },
                            child: const Center(child: AiChefLoadingCard()),
                          )
                        : ListView.builder(
                            controller: _scrollController,
                            padding: const EdgeInsetsDirectional.fromSTEB(
                              12.0,
                              16.0,
                              12.0,
                              8.0,
                            ),
                            itemCount: _messages.length,
                            itemBuilder: (context, index) {
                              final message = _messages[index];
                              return AiChefMessageBubble(
                                message: message,
                                maxWidth: dialogWidth * 0.84,
                                onOpenRecipe: () {
                                  final payload = message.recipePayload;
                                  if (payload == null) {
                                    return;
                                  }
                                  final updatedPayload =
                                      Map<String, dynamic>.from(payload);
                                  updatedPayload['recipeBy'] = 'AI Chef';
                                  final onOpenRecipeCreated =
                                      widget.onOpenRecipeCreated;
                                  if (onOpenRecipeCreated != null) {
                                    onOpenRecipeCreated(updatedPayload);
                                  } else {
                                    _openCreatedRecipeDetails(updatedPayload);
                                  }
                                },
                                onRecipeTap: _openRecipeDetailsFromSearch,
                                onNavigateToShoppingList:
                                    _navigateToShoppingList,
                                onCopy: () => _copyMessageToClipboard(message),
                              );
                            },
                          ),
                  ),
                  AnimatedSize(
                    duration: const Duration(milliseconds: 200),
                    curve: Curves.easeInOut,
                    child: _showToast
                        ? Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16.0,
                              vertical: 8.0,
                            ),
                            child: AnimatedOpacity(
                              opacity: _showToast ? 1.0 : 0.0,
                              duration: const Duration(milliseconds: 200),
                              child: AppToast(
                                message: AppLocalizations.of(
                                  context,
                                )!.copiedToClipboard,
                                leading: Image.asset(
                                  'assets/app_logo.png',
                                  width: 18,
                                  height: 18,
                                ),
                              ),
                            ),
                          )
                        : const SizedBox.shrink(),
                  ),
                  AiChefChatPopupComposer(
                    controller: _questionController,
                    isAwaitingResponse: _isAwaitingResponse,
                    isCheckingInitialConnection: _isCheckingInitialConnection,
                    onSend: _sendMessage,
                  ),
                ],
              ),
            ),
          );

    return AnimatedBuilder(
      animation: Listenable.merge([
        widget.openAnimation,
        widget.targetBoundsListenable,
      ]),
      builder: (context, body) {
        final origin = widget.origin;
        final targetBounds = widget.targetBoundsListenable.value;
        final rawT = widget.openAnimation.value;

        if (widget.disableAnimations ||
            origin == null ||
            targetBounds == null ||
            rawT >= 1.0) {
          final isMeasuring =
              !widget.disableAnimations &&
              origin != null &&
              targetBounds == null;
          final t = curvedOpen.value.clamp(0.0, 1.0);
          final fallbackScale =
              (widget.disableAnimations || origin != null)
                  ? 1.0
                  : (lerpDouble(0.86, 1.0, t) ?? 1.0);
          final fallbackOpacity = widget.disableAnimations
              ? 1.0
              : (isMeasuring ? 0.0 : fallbackFade.value.clamp(0.0, 1.0));

          return Dialog(
            backgroundColor: Colors.transparent,
            insetPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 20,
            ),
            child: GestureDetector(
              behavior: HitTestBehavior.translucent,
              onTap: () => FocusScope.of(context).unfocus(),
              child: Center(
                child: KeyedSubtree(
                  key: widget.dialogSlotKey,
                  child: Opacity(
                    opacity: fallbackOpacity,
                    child: Transform.scale(scale: fallbackScale, child: body),
                  ),
                ),
              ),
            ),
          );
        }

        final t = curvedOpen.value.clamp(0.0, 1.0);
        final rectTween = MaterialRectArcTween(
          begin: origin.buttonRect,
          end: targetBounds.dialogRect,
        );
        final currentRect = rectTween.lerp(t);
        final currentRadius = lerpDouble(16.0, 20.0, t) ?? 20.0;
        final bodyOpacity = contentFade.value.clamp(0.0, 1.0);
        final borderColor = Color.lerp(
          const Color(0xFF8BB3D6).withValues(alpha: 0.45),
          const Color(0xFFDDEBFF),
          t,
        )!;

        return Material(
          type: MaterialType.transparency,
          child: Stack(
            children: [
              Positioned.fromRect(
                rect: currentRect,
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(currentRadius),
                    gradient: const LinearGradient(
                      begin: AlignmentDirectional.topStart,
                      end: AlignmentDirectional.bottomEnd,
                      colors: [Color(0xFF315C84), Color(0xFF17324B)],
                    ),
                    border: Border.all(color: borderColor, width: 1.0),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF0F3559).withValues(alpha: 0.28),
                        blurRadius: lerpDouble(16.0, 32.0, t) ?? 32.0,
                        offset: Offset(0, lerpDouble(8.0, 14.0, t) ?? 14.0),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(currentRadius),
                    child: OverflowBox(
                      minWidth: targetBounds.dialogRect.width,
                      maxWidth: targetBounds.dialogRect.width,
                      minHeight: targetBounds.dialogRect.height,
                      maxHeight: targetBounds.dialogRect.height,
                      alignment: Alignment.topCenter,
                      child: Opacity(opacity: bodyOpacity, child: body),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
      child: dialogCard,
    );
  }

  bool get _hasClearableHistory {
    if (_isCheckingInitialConnection) {
      return false;
    }
    if (_messages.isEmpty) {
      return false;
    }
    if (_messages.length > 1) {
      return true;
    }

    final firstMsg = _messages.first;
    if (firstMsg.sender == ChatSender.user) {
      return true;
    }

    final l10n = AppLocalizations.of(context)!;
    final authState = ref.read(authNotifierProvider);
    final fullName = authState.fullName?.trim();
    final greeting = fullName != null && fullName.isNotEmpty
        ? l10n.aiChefGreetingWithName(fullName)
        : l10n.aiChefGreetingWithoutName;

    final offlineMsg = l10n.aiChefServiceUnavailableMessage;

    if (firstMsg.text == greeting ||
        firstMsg.text == offlineMsg ||
        firstMsg.kind == ChatMessageKind.connectionChecking) {
      return false;
    }

    return true;
  }

  Future<void> _performClearChatHistory() async {
    final l10n = AppLocalizations.of(context)!;

    await showDeleteConfirmationDialog(
      context,
      message: l10n.clearChatHistoryConfirm,
      onDelete: () async {
        if (!mounted) {
          return;
        }

        var isDeleting = true;
        var deleteSucceeded = false;
        String? deleteErrorMessage;

        await showDialog<void>(
          context: context,
          barrierDismissible: false,
          builder: (dialogContext) {
            final dialogL10n = AppLocalizations.of(dialogContext)!;

            return StatefulBuilder(
              builder: (ctx, setDialogState) {
                if (isDeleting) {
                  Future.microtask(() async {
                    try {
                      final success = await widget.chatService.clearChatHistory(
                        pageContext: _normalizedPageContext,
                        recipeId: widget.recipeId,
                      );
                      deleteSucceeded = success;
                      if (!success) {
                        deleteErrorMessage = dialogL10n.clearChatHistoryError;
                      }
                      if (dialogContext.mounted) {
                        setDialogState(() {
                          isDeleting = false;
                        });
                      }
                      if (success && mounted) {
                        final authState = ref.read(authNotifierProvider);
                        final fullName = authState.fullName?.trim();
                        final greeting = fullName != null && fullName.isNotEmpty
                            ? dialogL10n.aiChefGreetingWithName(fullName)
                            : dialogL10n.aiChefGreetingWithoutName;

                        setState(() {
                          _messages.clear();
                          _messages.add(ChatMessage.text(greeting));
                        });
                      }
                    } catch (error) {
                      deleteSucceeded = false;
                      deleteErrorMessage = dialogL10n.clearChatHistoryError;
                      if (dialogContext.mounted) {
                        setDialogState(() {
                          isDeleting = false;
                        });
                      }
                    }
                  });
                }

                return Dialog(
                  backgroundColor: Colors.transparent,
                  insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
                  child: Center(
                    child: DeletingStatusCard(
                      isDeleting: isDeleting,
                      deleteSucceeded: deleteSucceeded,
                      deleteErrorMessage: deleteErrorMessage,
                      deletingMessage: dialogL10n.clearingChatHistory,
                      deletedMessage: dialogL10n.chatHistoryCleared,
                      onOk: () {
                        Navigator.of(dialogContext).pop();
                      },
                    ),
                  ),
                );
              },
            );
          },
        );
      },
    );
  }

  Future<void> _refreshConnectionStatus() async {
    if (_isRefreshingConnection) {
      return;
    }

    final l10n = AppLocalizations.of(context)!;

    setState(() {
      _isRefreshingConnection = true;
    });

    final isOnline = await widget.chatService.pingService();
    if (!mounted) {
      return;
    }

    setState(() {
      _isServiceOnline = isOnline;
      _isRefreshingConnection = false;
    });

    if (!isOnline) {
      return;
    }

    setState(() {
      _messages.add(ChatMessage.text(l10n.aiChefConnectionRestoredMessage));
    });
    _scrollToBottom();
  }

  Future<void> _openCreatedRecipeDetails(
    Map<String, dynamic> recipePayload,
  ) async {
    final recipe = RecipeModel.fromJson(recipePayload);
    final savedRecipe = await Navigator.of(context).push<RecipeModel>(
      MaterialPageRoute(
        builder: (_) => RecipeDetailsPage(
          initialRecipe: recipe,
          showSaveButton: true,
          popRouteAfterSaveAcknowledged: true,
        ),
      ),
    );

    if (savedRecipe != null && mounted) {
      final localeCode = Localizations.localeOf(context).languageCode;
      addRecipeSavedConfirmation(savedRecipe.localizedTitle(localeCode));
    }
  }

  void _openRecipeDetailsFromSearch(Map<String, dynamic> recipeJson) {
    final recipe = RecipeModel.fromJson(recipeJson);

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => RecipeDetailsPage(initialRecipe: recipe),
      ),
    );
  }

  void addRecipeSavedConfirmation(String recipeName) {
    if (!mounted) {
      return;
    }

    final l10n = AppLocalizations.of(context)!;

    setState(() {
      _messages.add(
        ChatMessage.text(l10n.aiChefRecipeSavedConfirmation(recipeName)),
      );
    });
    _scrollToBottom();
  }

  void _navigateToShoppingList() {
    Navigator.of(context).pop();
    Navigator.of(context).popUntil((route) => route.isFirst);
    ref.invalidate(shoppingListItemsProvider);
    ref.read(homeTabIndexProvider.notifier).setIndex(4);
  }
}
