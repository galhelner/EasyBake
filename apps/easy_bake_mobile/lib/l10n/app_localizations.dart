import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_he.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('he'),
  ];

  /// No description provided for @appName.
  ///
  /// In en, this message translates to:
  /// **'EasyBake'**
  String get appName;

  /// No description provided for @communityChatTooltip.
  ///
  /// In en, this message translates to:
  /// **'Community Chat'**
  String get communityChatTooltip;

  /// No description provided for @communityChatLabel.
  ///
  /// In en, this message translates to:
  /// **'Chat'**
  String get communityChatLabel;

  /// Title shown in the community chat app bar.
  ///
  /// In en, this message translates to:
  /// **'Community Chat'**
  String get communityChatHeaderTitle;

  /// Subtitle shown in the community chat app bar.
  ///
  /// In en, this message translates to:
  /// **'Bakers Community'**
  String get communityChatHeaderSubtitle;

  /// Hint shown in the chat composer while the app is connecting.
  ///
  /// In en, this message translates to:
  /// **'Connecting to community chat...'**
  String get composerConnectingHint;

  /// Hint shown in the chat composer when sharing is available.
  ///
  /// In en, this message translates to:
  /// **'Share the community...'**
  String get composerShareHint;

  /// Hint shown in the chat composer when chat is offline.
  ///
  /// In en, this message translates to:
  /// **'Chat is offline right now'**
  String get composerOfflineHint;

  /// Accessibility label for the button that opens recipe sharing.
  ///
  /// In en, this message translates to:
  /// **'Share a recipe with the community'**
  String get shareRecipeWithCommunityLabel;

  /// Accessibility label for the disabled recipe sharing button.
  ///
  /// In en, this message translates to:
  /// **'Connect to share recipes'**
  String get connectToShareRecipesLabel;

  /// Text shown in the chat connection pill while connecting.
  ///
  /// In en, this message translates to:
  /// **'Connecting...'**
  String get connectionPillConnectingLabel;

  /// Text shown in the chat connection pill when online.
  ///
  /// In en, this message translates to:
  /// **'Online'**
  String get connectionPillOnlineLabel;

  /// Text shown in the chat connection pill when offline.
  ///
  /// In en, this message translates to:
  /// **'Offline'**
  String get connectionPillOfflineLabel;

  /// No description provided for @homeTooltip.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get homeTooltip;

  /// No description provided for @homeLabel.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get homeLabel;

  /// Label for the Recipes tab in the bottom navigation bar.
  ///
  /// In en, this message translates to:
  /// **'Recipes'**
  String get recipesLabel;

  /// Label for the Shopping List tab in the bottom navigation bar.
  ///
  /// In en, this message translates to:
  /// **'Shopping List'**
  String get shoppingListLabel;

  /// No description provided for @profileTooltip.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get profileTooltip;

  /// No description provided for @profileLabel.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get profileLabel;

  /// No description provided for @signInLabel.
  ///
  /// In en, this message translates to:
  /// **'Sign In'**
  String get signInLabel;

  /// No description provided for @registerLabel.
  ///
  /// In en, this message translates to:
  /// **'Register'**
  String get registerLabel;

  /// Hint text for the full name field on the register form.
  ///
  /// In en, this message translates to:
  /// **'Full Name'**
  String get fullNameHint;

  /// Hint text for the email field on the sign-in form.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get emailHint;

  /// Hint text for the email field on the register form.
  ///
  /// In en, this message translates to:
  /// **'Email Address'**
  String get emailAddressHint;

  /// Hint text for password fields on the auth forms.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get passwordHint;

  /// Hint text for the confirm password field on the register form.
  ///
  /// In en, this message translates to:
  /// **'Confirm Password'**
  String get confirmPasswordHint;

  /// Label for the next step button in the register form.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get nextButtonLabel;

  /// Validation message shown when the sign-in email is invalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid email'**
  String get signInErrorInvalidEmail;

  /// Validation message shown when the sign-in password is too short.
  ///
  /// In en, this message translates to:
  /// **'Min 8 characters'**
  String get signInErrorMinPasswordLength;

  /// Validation message shown when the register name field is empty.
  ///
  /// In en, this message translates to:
  /// **'Please enter your name'**
  String get registerErrorNameRequired;

  /// Validation message shown when the register name is too short.
  ///
  /// In en, this message translates to:
  /// **'Name must be at least 2 characters'**
  String get registerErrorNameTooShort;

  /// Validation message shown when the register email field is empty.
  ///
  /// In en, this message translates to:
  /// **'Please enter your email'**
  String get registerErrorEmailRequired;

  /// Validation message shown when the register email is invalid.
  ///
  /// In en, this message translates to:
  /// **'Please enter a valid email'**
  String get registerErrorEmailInvalid;

  /// Validation message shown when the register password field is empty.
  ///
  /// In en, this message translates to:
  /// **'Please enter a password'**
  String get registerErrorPasswordRequired;

  /// Validation message shown when the register password is too short.
  ///
  /// In en, this message translates to:
  /// **'Min 8 characters'**
  String get registerErrorPasswordMinLength;

  /// Validation message shown when the confirm password field is empty.
  ///
  /// In en, this message translates to:
  /// **'Please confirm your password'**
  String get registerErrorConfirmPasswordRequired;

  /// Validation message shown when the register passwords do not match.
  ///
  /// In en, this message translates to:
  /// **'Passwords do not match'**
  String get registerErrorPasswordMismatch;

  /// Title shown above the register progress indicator.
  ///
  /// In en, this message translates to:
  /// **'Step {current} of {total}'**
  String registerStepIndicatorLabel(Object current, Object total);

  /// Confirmation button label shown in auth dialogs.
  ///
  /// In en, this message translates to:
  /// **'Got it'**
  String get gotItButtonLabel;

  /// Title shown when the sign-in credentials are invalid.
  ///
  /// In en, this message translates to:
  /// **'Wrong credentials'**
  String get authWrongCredentialsTitle;

  /// Message shown when the sign-in credentials are invalid.
  ///
  /// In en, this message translates to:
  /// **'The email or password is incorrect. Please try again.'**
  String get authWrongCredentialsMessage;

  /// Generic title shown for auth-related errors.
  ///
  /// In en, this message translates to:
  /// **'Oops! Something went wrong'**
  String get authGenericErrorTitle;

  /// Message shown when an auth request fails temporarily.
  ///
  /// In en, this message translates to:
  /// **'Please try again in a moment.'**
  String get authRetrySoonMessage;

  /// Message shown when an auth request fails unexpectedly.
  ///
  /// In en, this message translates to:
  /// **'An unexpected error occurred. Please try again.'**
  String get authUnexpectedErrorMessage;

  /// Title shown when the register email is already in use.
  ///
  /// In en, this message translates to:
  /// **'Email already exists'**
  String get emailAlreadyExistsTitle;

  /// Message shown when the register email is already in use.
  ///
  /// In en, this message translates to:
  /// **'A user with this email is already registered.'**
  String get emailAlreadyExistsMessage;

  /// No description provided for @logoutTitle.
  ///
  /// In en, this message translates to:
  /// **'Log out?'**
  String get logoutTitle;

  /// No description provided for @logoutMessage.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to log out of EasyBake?'**
  String get logoutMessage;

  /// No description provided for @cancelButtonLabel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancelButtonLabel;

  /// No description provided for @logoutButtonLabel.
  ///
  /// In en, this message translates to:
  /// **'Logout'**
  String get logoutButtonLabel;

  /// No description provided for @profilePageTitle.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get profilePageTitle;

  /// No description provided for @easyBakeUserFallback.
  ///
  /// In en, this message translates to:
  /// **'EasyBake User'**
  String get easyBakeUserFallback;

  /// No description provided for @askAiChefHint.
  ///
  /// In en, this message translates to:
  /// **'Ask the AI Chef'**
  String get askAiChefHint;

  /// No description provided for @viewRecipeButtonLabel.
  ///
  /// In en, this message translates to:
  /// **'View recipe'**
  String get viewRecipeButtonLabel;

  /// No description provided for @couldNotCreateRecipeTitle.
  ///
  /// In en, this message translates to:
  /// **'Could not create recipe'**
  String get couldNotCreateRecipeTitle;

  /// No description provided for @couldNotCreateRecipeMessage.
  ///
  /// In en, this message translates to:
  /// **'We could not create a recipe from this image. Please try again or use another image.'**
  String get couldNotCreateRecipeMessage;

  /// No description provided for @okButtonLabel.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get okButtonLabel;

  /// No description provided for @uploadFromGalleryLabel.
  ///
  /// In en, this message translates to:
  /// **'Upload from Gallery'**
  String get uploadFromGalleryLabel;

  /// No description provided for @takeAPictureLabel.
  ///
  /// In en, this message translates to:
  /// **'Take a Picture'**
  String get takeAPictureLabel;

  /// Placeholder shown in the recipe title field on the create recipe page.
  ///
  /// In en, this message translates to:
  /// **'Recipe Title'**
  String get recipeTitleHint;

  /// Title shown on the recipe image upload card.
  ///
  /// In en, this message translates to:
  /// **'Upload Recipe Image'**
  String get uploadRecipeImageTitle;

  /// Subtitle shown on the recipe image upload card.
  ///
  /// In en, this message translates to:
  /// **'Gallery or camera'**
  String get uploadRecipeImageSubtitle;

  /// Placeholder shown in each ingredient name field on the create recipe page.
  ///
  /// In en, this message translates to:
  /// **'Ingredient #{index}'**
  String recipeIngredientHint(Object index);

  /// Placeholder shown in each ingredient amount field on the create recipe page.
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get recipeIngredientAmountHint;

  /// Placeholder shown in compact ingredient amount fields on the create recipe page.
  ///
  /// In en, this message translates to:
  /// **'Amount (e.g. 200 g, 120 ml, 2)'**
  String get recipeIngredientAmountExampleHint;

  /// Placeholder shown in each instruction field on the create recipe page.
  ///
  /// In en, this message translates to:
  /// **'Instruction Step #{index}'**
  String recipeInstructionHint(Object index);

  /// Count label shown under create recipe section titles.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No items} =1{1 item} other{{count} items}}'**
  String recipeItemsCount(num count);

  /// No description provided for @creatingYourRecipeMessage.
  ///
  /// In en, this message translates to:
  /// **'Creating your recipe...'**
  String get creatingYourRecipeMessage;

  /// No description provided for @recipeCannotBeDeletedYetMessage.
  ///
  /// In en, this message translates to:
  /// **'This recipe cannot be deleted yet.'**
  String get recipeCannotBeDeletedYetMessage;

  /// No description provided for @deleteRecipeTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete Recipe?'**
  String get deleteRecipeTitle;

  /// No description provided for @deleteRecipeMessage.
  ///
  /// In en, this message translates to:
  /// **'This action cannot be undone. Do you want to delete this recipe?'**
  String get deleteRecipeMessage;

  /// No description provided for @deleteButtonLabel.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get deleteButtonLabel;

  /// No description provided for @recipeNotFoundMessage.
  ///
  /// In en, this message translates to:
  /// **'Recipe not found. It may have already been deleted.'**
  String get recipeNotFoundMessage;

  /// No description provided for @couldNotDeleteRecipeMessage.
  ///
  /// In en, this message translates to:
  /// **'Could not delete recipe. Please try again.'**
  String get couldNotDeleteRecipeMessage;

  /// No description provided for @requestTimedOutMessage.
  ///
  /// In en, this message translates to:
  /// **'Request timed out. Please try again.'**
  String get requestTimedOutMessage;

  /// No description provided for @couldNotSaveRecipeMessage.
  ///
  /// In en, this message translates to:
  /// **'Could not save recipe. Please try again.'**
  String get couldNotSaveRecipeMessage;

  /// No description provided for @communityChatFailureHint.
  ///
  /// In en, this message translates to:
  /// **'You can try again later or refresh the chat.'**
  String get communityChatFailureHint;

  /// No description provided for @communityChatUnavailableTitle.
  ///
  /// In en, this message translates to:
  /// **'Community chat is unavailable'**
  String get communityChatUnavailableTitle;

  /// Message shown when the community chat is temporarily unavailable.
  ///
  /// In en, this message translates to:
  /// **'Community chat is temporarily unavailable. Please refresh or try again later.'**
  String get communityChatUnavailableMessage;

  /// Message shown when refreshing the community chat fails.
  ///
  /// In en, this message translates to:
  /// **'We could not refresh community chat right now. Please try again later.'**
  String get communityChatRefreshFailedMessage;

  /// Message shown when the app cannot identify the user for chat.
  ///
  /// In en, this message translates to:
  /// **'We could not identify your account for chat.'**
  String get communityChatIdentityMessage;

  /// Message shown when sending a community chat message fails.
  ///
  /// In en, this message translates to:
  /// **'Could not send your message right now. Please try again later.'**
  String get communityChatSendFailedMessage;

  /// Title shown when the community chat has no messages yet.
  ///
  /// In en, this message translates to:
  /// **'No messages yet'**
  String get communityChatEmptyTitle;

  /// Subtitle shown when the community chat has no messages yet.
  ///
  /// In en, this message translates to:
  /// **'Start the conversation in this room.'**
  String get communityChatEmptySubtitle;

  /// Title shown when the community chat is offline.
  ///
  /// In en, this message translates to:
  /// **'Community chat is offline'**
  String get communityChatOfflineTitle;

  /// Subtitle shown when the community chat is offline.
  ///
  /// In en, this message translates to:
  /// **'Pull down to refresh to try reconnecting and see messages again.'**
  String get communityChatOfflineSubtitle;

  /// Title shown when the shared recipe preview cannot be loaded.
  ///
  /// In en, this message translates to:
  /// **'Recipe preview unavailable'**
  String get recipePreviewUnavailableTitle;

  /// Message shown when a shared recipe is no longer available.
  ///
  /// In en, this message translates to:
  /// **'This shared recipe is no longer available.'**
  String get recipePreviewNoLongerAvailableMessage;

  /// Hint telling the user to refresh to reload the shared recipe.
  ///
  /// In en, this message translates to:
  /// **'Pull down to refresh the chat to try loading the shared recipe again.'**
  String get recipePreviewRefreshHint;

  /// No description provided for @laterButtonLabel.
  ///
  /// In en, this message translates to:
  /// **'Later'**
  String get laterButtonLabel;

  /// No description provided for @refreshButtonLabel.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get refreshButtonLabel;

  /// No description provided for @tryAgainButtonLabel.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get tryAgainButtonLabel;

  /// No description provided for @searchRecipesHint.
  ///
  /// In en, this message translates to:
  /// **'Search recipes...'**
  String get searchRecipesHint;

  /// No description provided for @chooseShareMethodSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Choose how you\'d like to share your culinary creation'**
  String get chooseShareMethodSubtitle;

  /// No description provided for @createRecipeManuallyTitle.
  ///
  /// In en, this message translates to:
  /// **'Create Recipe Manually'**
  String get createRecipeManuallyTitle;

  /// No description provided for @createRecipeManuallySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Add your recipe step by step'**
  String get createRecipeManuallySubtitle;

  /// No description provided for @aiMagicPhotoToRecipeTitle.
  ///
  /// In en, this message translates to:
  /// **'AI Magic: Photo to Recipe'**
  String get aiMagicPhotoToRecipeTitle;

  /// No description provided for @aiMagicPhotoToRecipeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'AI scans your photo and builds the recipe'**
  String get aiMagicPhotoToRecipeSubtitle;

  /// Title shown on the create recipe page in create mode.
  ///
  /// In en, this message translates to:
  /// **'Create New Recipe'**
  String get createRecipeHeaderCreateTitle;

  /// Title shown on the create recipe page in edit mode.
  ///
  /// In en, this message translates to:
  /// **'Edit Recipe'**
  String get createRecipeHeaderEditTitle;

  /// Subtitle shown on the create recipe page in create mode.
  ///
  /// In en, this message translates to:
  /// **'Share your culinary creation'**
  String get createRecipeHeaderCreateSubtitle;

  /// Subtitle shown on the create recipe page in edit mode.
  ///
  /// In en, this message translates to:
  /// **'Update your culinary creation'**
  String get createRecipeHeaderEditSubtitle;

  /// No description provided for @replaceButtonLabel.
  ///
  /// In en, this message translates to:
  /// **'Replace'**
  String get replaceButtonLabel;

  /// No description provided for @shareRecipeTitle.
  ///
  /// In en, this message translates to:
  /// **'Share a recipe'**
  String get shareRecipeTitle;

  /// Menu item subtitle for sharing a recipe as an image.
  ///
  /// In en, this message translates to:
  /// **'Export as a shareable image'**
  String get shareRecipeSubtitle;

  /// No description provided for @closeTooltip.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get closeTooltip;

  /// No description provided for @couldNotLoadRecipesRightNowMessage.
  ///
  /// In en, this message translates to:
  /// **'Could not load your recipes right now.'**
  String get couldNotLoadRecipesRightNowMessage;

  /// No description provided for @noRecipesYetMessage.
  ///
  /// In en, this message translates to:
  /// **'You do not have any recipes to share yet.'**
  String get noRecipesYetMessage;

  /// Title shown when a recipe search returns no results.
  ///
  /// In en, this message translates to:
  /// **'No recipes found'**
  String get noRecipesFoundTitle;

  /// Subtitle shown when a recipe search returns no results.
  ///
  /// In en, this message translates to:
  /// **'Use AI Chef chat to semantically search your recipes.'**
  String get noRecipesFoundSubtitle;

  /// Title shown when the recipe list is empty.
  ///
  /// In en, this message translates to:
  /// **'Your recipe collection is empty'**
  String get noRecipesYetTitle;

  /// Subtitle shown when the recipe list is empty.
  ///
  /// In en, this message translates to:
  /// **'Tap the create button to add your first recipe, or ask Chef Pierre to create one for you.'**
  String get noRecipesYetSubtitle;

  /// No description provided for @viewButtonLabel.
  ///
  /// In en, this message translates to:
  /// **'View'**
  String get viewButtonLabel;

  /// No description provided for @saveButtonLabel.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get saveButtonLabel;

  /// No description provided for @ingredientsTabLabel.
  ///
  /// In en, this message translates to:
  /// **'Ingredients'**
  String get ingredientsTabLabel;

  /// No description provided for @instructionsTabLabel.
  ///
  /// In en, this message translates to:
  /// **'Instructions'**
  String get instructionsTabLabel;

  /// No description provided for @recipeActionsTooltip.
  ///
  /// In en, this message translates to:
  /// **'Recipe actions'**
  String get recipeActionsTooltip;

  /// No description provided for @editActionLabel.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get editActionLabel;

  /// No description provided for @updateRecipeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Update title, image, or steps'**
  String get updateRecipeSubtitle;

  /// No description provided for @deleteActionLabel.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get deleteActionLabel;

  /// No description provided for @removeRecipePermanentlySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Remove this recipe permanently'**
  String get removeRecipePermanentlySubtitle;

  /// No description provided for @customScaleTitle.
  ///
  /// In en, this message translates to:
  /// **'Custom Scale'**
  String get customScaleTitle;

  /// No description provided for @enterDesiredScaleHint.
  ///
  /// In en, this message translates to:
  /// **'Enter your desired scale'**
  String get enterDesiredScaleHint;

  /// No description provided for @applyButtonLabel.
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get applyButtonLabel;

  /// No description provided for @noIngredientsAvailableMessage.
  ///
  /// In en, this message translates to:
  /// **'No ingredients available.'**
  String get noIngredientsAvailableMessage;

  /// No description provided for @backButtonLabel.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get backButtonLabel;

  /// No description provided for @chatDisplayNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Chat Display Name'**
  String get chatDisplayNameLabel;

  /// No description provided for @enterChatDisplayNameHint.
  ///
  /// In en, this message translates to:
  /// **'Enter your chat display name'**
  String get enterChatDisplayNameHint;

  /// No description provided for @chatDisplayNameDescription.
  ///
  /// In en, this message translates to:
  /// **'This is the name displayed in the community chat'**
  String get chatDisplayNameDescription;

  /// No description provided for @usingFullProfileNameByDefaultMessage.
  ///
  /// In en, this message translates to:
  /// **'Using your full profile name by default'**
  String get usingFullProfileNameByDefaultMessage;

  /// No description provided for @editTooltip.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get editTooltip;

  /// No description provided for @cancelTooltip.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancelTooltip;

  /// No description provided for @saveTooltip.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get saveTooltip;

  /// No description provided for @savingYourRecipeMessage.
  ///
  /// In en, this message translates to:
  /// **'Saving your recipe...'**
  String get savingYourRecipeMessage;

  /// No description provided for @recipeSavedMessage.
  ///
  /// In en, this message translates to:
  /// **'Recipe saved'**
  String get recipeSavedMessage;

  /// No description provided for @deletingYourRecipeMessage.
  ///
  /// In en, this message translates to:
  /// **'Deleting your recipe...'**
  String get deletingYourRecipeMessage;

  /// No description provided for @recipeDeletedMessage.
  ///
  /// In en, this message translates to:
  /// **'Recipe deleted'**
  String get recipeDeletedMessage;

  /// Title shown at the top of the shopping list page.
  ///
  /// In en, this message translates to:
  /// **'Shopping List'**
  String get shoppingListPageTitle;

  /// Subtitle shown under the shopping list page title.
  ///
  /// In en, this message translates to:
  /// **'Future feature: shopping list management will live here.'**
  String get shoppingListPageSubtitle;

  /// Supporting text describing the future shopping list feature.
  ///
  /// In en, this message translates to:
  /// **'This area is reserved for future shopping list tools, saved grocery lists, and ingredient tracking.'**
  String get shoppingListFutureDetails;

  /// Title for the sheet to add a shopping list item.
  ///
  /// In en, this message translates to:
  /// **'Add Item'**
  String get shoppingListAddItemTitle;

  /// Label for the ingredient name field in the editor.
  ///
  /// In en, this message translates to:
  /// **'Ingredient name'**
  String get shoppingListIngredientNameHint;

  /// Label for the amount field in the editor.
  ///
  /// In en, this message translates to:
  /// **'Amount (e.g. 2, 200g, 1 cup)'**
  String get shoppingListIngredientAmountHint;

  /// Label for the button to confirm adding an item.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get addButtonLabel;

  /// Snackbar message shown when an item is successfully added.
  ///
  /// In en, this message translates to:
  /// **'Item added to shopping list'**
  String get shoppingListItemAddedMessage;

  /// Snackbar message shown when adding an item fails.
  ///
  /// In en, this message translates to:
  /// **'Failed to add item to shopping list'**
  String get shoppingListItemAddFailedMessage;

  /// Error message shown when loading the shopping list fails on the dashboard.
  ///
  /// In en, this message translates to:
  /// **'Failed to load shopping list'**
  String get shoppingListLoadFailedMessage;

  /// Title for the sheet to edit a shopping list item.
  ///
  /// In en, this message translates to:
  /// **'Edit Item'**
  String get shoppingListEditItemTitle;

  /// Snackbar message shown when an item is successfully updated.
  ///
  /// In en, this message translates to:
  /// **'Item updated'**
  String get shoppingListItemUpdatedMessage;

  /// Snackbar message shown when updating an item fails.
  ///
  /// In en, this message translates to:
  /// **'Failed to update item'**
  String get shoppingListItemUpdateFailedMessage;

  /// Snackbar message shown when an item is successfully deleted.
  ///
  /// In en, this message translates to:
  /// **'Item deleted'**
  String get shoppingListItemDeletedMessage;

  /// Snackbar message shown when deleting an item fails.
  ///
  /// In en, this message translates to:
  /// **'Failed to delete item'**
  String get shoppingListItemDeleteFailedMessage;

  /// Confirmation message shown before deleting a shopping list item.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to delete this item?'**
  String get confirmDeleteShoppingListItemMessage;

  /// Status message shown while deleting a shopping list item.
  ///
  /// In en, this message translates to:
  /// **'Deleting item...'**
  String get deletingShoppingListItemMessage;

  /// Title shown when there are no items in the shopping list.
  ///
  /// In en, this message translates to:
  /// **'Your shopping list is empty'**
  String get shoppingListEmptyTitle;

  /// Subtitle shown when there are no items in the shopping list.
  ///
  /// In en, this message translates to:
  /// **'Tap the + button to add items to your list.'**
  String get shoppingListEmptySubtitle;

  /// Progress summary showing how many shopping list items are checked.
  ///
  /// In en, this message translates to:
  /// **'{checkedCount} of {totalCount} items checked'**
  String shoppingListProgressSummary(int checkedCount, int totalCount);

  /// Button label to go back from an empty shopping list page.
  ///
  /// In en, this message translates to:
  /// **'Go Back'**
  String get shoppingListEmptyBackLabel;

  /// Heading shown above the recipe instruction steps in recipe details.
  ///
  /// In en, this message translates to:
  /// **'Cooking Steps'**
  String get cookingStepsTitle;

  /// Button label for done actions.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get doneLabel;

  /// Section title shown above the recipe scale controls in recipe details.
  ///
  /// In en, this message translates to:
  /// **'Recipe scales'**
  String get recipeScalesTitle;

  /// Label for the button that opens the custom scale dialog in recipe details.
  ///
  /// In en, this message translates to:
  /// **'Custom'**
  String get customScaleButtonLabel;

  /// Title shown in the recipe details timer card.
  ///
  /// In en, this message translates to:
  /// **'Kitchen Timer'**
  String get timerKitchenTitle;

  /// Subtitle shown under the recipe details timer title.
  ///
  /// In en, this message translates to:
  /// **'Perfect for proofing, resting, and baking'**
  String get timerKitchenSubtitle;

  /// Label for the custom timer chip in recipe details.
  ///
  /// In en, this message translates to:
  /// **'Custom'**
  String get timerCustomButtonLabel;

  /// Title shown in the custom timer bottom sheet.
  ///
  /// In en, this message translates to:
  /// **'Set custom timer'**
  String get timerSetCustomTitle;

  /// Title shown when the recipe timer finishes.
  ///
  /// In en, this message translates to:
  /// **'Timer Complete!'**
  String get timerCompleteTitle;

  /// Message shown when the recipe timer finishes.
  ///
  /// In en, this message translates to:
  /// **'Your step is ready for the next action.'**
  String get timerCompleteMessage;

  /// Confirmation button label shown when the timer completes.
  ///
  /// In en, this message translates to:
  /// **'Great'**
  String get timerCompleteButtonLabel;

  /// Notification title shown when the recipe timer finishes.
  ///
  /// In en, this message translates to:
  /// **'EasyBake Timer Done'**
  String get timerNotificationTitle;

  /// Notification body shown when the recipe timer finishes.
  ///
  /// In en, this message translates to:
  /// **'Your timer has finished. Check your recipe step.'**
  String get timerNotificationBody;

  /// Tooltip shown for the collapsed timer button.
  ///
  /// In en, this message translates to:
  /// **'Open timer'**
  String get timerOpenTooltip;

  /// Tooltip shown for the timer close button.
  ///
  /// In en, this message translates to:
  /// **'Close timer'**
  String get timerCloseTooltip;

  /// Label shown on the timer start button.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get timerStartButtonLabel;

  /// Label shown on the timer pause button.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get timerPauseButtonLabel;

  /// Label shown on the timer reset button.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get timerResetButtonLabel;

  /// Short hour unit used in timer duration chips.
  ///
  /// In en, this message translates to:
  /// **'h'**
  String get timerHourUnitShort;

  /// Short minute unit used in timer duration chips.
  ///
  /// In en, this message translates to:
  /// **'m'**
  String get timerMinuteUnitShort;

  /// Short second unit used in timer duration chips.
  ///
  /// In en, this message translates to:
  /// **'s'**
  String get timerSecondUnitShort;

  /// No description provided for @confirmDeleteRecipeMessage.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to delete this recipe?'**
  String get confirmDeleteRecipeMessage;

  /// Confirmation prompt shown before saving a recipe.
  ///
  /// In en, this message translates to:
  /// **'Do you want to save this recipe?'**
  String get saveRecipeConfirmationMessage;

  /// Message shown when a recipe cannot be deleted because it has no ID.
  ///
  /// In en, this message translates to:
  /// **'Cannot delete: recipe ID is missing'**
  String get deleteRecipeMissingIdMessage;

  /// Message shown when delete is blocked by an authorization issue.
  ///
  /// In en, this message translates to:
  /// **'Unauthorized. Please check your app configuration.'**
  String get deleteRecipeUnauthorizedMessage;

  /// Message shown when the recipe to delete could not be found.
  ///
  /// In en, this message translates to:
  /// **'Recipe not found.'**
  String get deleteRecipeNotFoundMessage;

  /// Subtitle shown under the user's name in the profile header.
  ///
  /// In en, this message translates to:
  /// **'Welcome back to EasyBake'**
  String get profileHeaderGreetingSubtitle;

  /// Summary card title showing how many recipes the user has saved.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No saved recipes} =1{1 saved recipe} other{{count} saved recipes}}'**
  String summaryCardSavedRecipes(num count);

  /// Subtitle shown on the profile summary card.
  ///
  /// In en, this message translates to:
  /// **'Your personal recipe collection'**
  String get summaryCardSubtitle;

  /// Title shown at the top of the dashboard page.
  ///
  /// In en, this message translates to:
  /// **'Dashboard'**
  String get dashboardLabel;

  /// Subtitle shown under the dashboard title.
  ///
  /// In en, this message translates to:
  /// **'Your recipes and health trends at a glance.'**
  String get dashboardSubtitle;

  /// Title for the recent recipes section on the dashboard.
  ///
  /// In en, this message translates to:
  /// **'My Recipes'**
  String get myRecipesLabel;

  /// Label for the action that opens the full recipes list.
  ///
  /// In en, this message translates to:
  /// **'See all'**
  String get seeAllLabel;

  /// Message shown when the dashboard has no recipes to display.
  ///
  /// In en, this message translates to:
  /// **'Create your first recipe or jump into the Recipes tab.'**
  String get dashboardNoRecipesSubtitle;

  /// Title for the health statistics section on the dashboard.
  ///
  /// In en, this message translates to:
  /// **'Health Statistics'**
  String get healthStatisticsLabel;

  /// Title shown when there is no health data yet.
  ///
  /// In en, this message translates to:
  /// **'No data yet'**
  String get dashboardNoHealthStatsTitle;

  /// Subtitle shown when there is no health data yet.
  ///
  /// In en, this message translates to:
  /// **'Add recipes and the health breakdown will appear here.'**
  String get dashboardNoHealthStatsSubtitle;

  /// Label showing how many recipes are in a section.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 recipe} other{{count} recipes}}'**
  String recipeCountLabel(num count);

  /// Label showing how many ingredients are in a section.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 ingredient} other{{count} ingredients}}'**
  String ingredientCountLabel(num count);

  /// Loading message shown while summary card data is being fetched.
  ///
  /// In en, this message translates to:
  /// **'Loading your recipe summary...'**
  String get summaryCardLoadingMessage;

  /// Message shown when the profile summary card cannot be loaded.
  ///
  /// In en, this message translates to:
  /// **'Recipe summary unavailable right now'**
  String get summaryCardUnavailableMessage;

  /// Label for the logout button on the profile page.
  ///
  /// In en, this message translates to:
  /// **'Logout'**
  String get logoutButtonShortLabel;

  /// Title shown at the top of the recipe creation popup.
  ///
  /// In en, this message translates to:
  /// **'Create Your Recipe'**
  String get createRecipeModalTitle;

  /// Title shown at the top of the AI chef chat popup.
  ///
  /// In en, this message translates to:
  /// **'EasyBake AI Chat'**
  String get aiChefPopupTitle;

  /// Subtitle shown under the AI chef popup title.
  ///
  /// In en, this message translates to:
  /// **'Chef Pierre'**
  String get aiChefPopupSubtitle;

  /// Status pill text shown while checking connection in the AI chef popup.
  ///
  /// In en, this message translates to:
  /// **'Checking...'**
  String get aiChefPopupCheckingLabel;

  /// Button text used to refresh the AI chef popup connection.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get aiChefPopupRefreshLabel;

  /// Greeting shown by the AI chef popup when the user has no display name.
  ///
  /// In en, this message translates to:
  /// **'How can I help you?'**
  String get aiChefGreetingWithoutName;

  /// Greeting shown by the AI chef popup when the user has a display name.
  ///
  /// In en, this message translates to:
  /// **'Hello {displayName}!\nHow can I help you?'**
  String aiChefGreetingWithName(Object displayName);

  /// Message shown when the AI chef service is unavailable.
  ///
  /// In en, this message translates to:
  /// **'Recipe service is currently unavailable. Please tap Refresh and try again.'**
  String get aiChefServiceUnavailableMessage;

  /// Message shown when the AI chef starts creating a recipe.
  ///
  /// In en, this message translates to:
  /// **'Sure! I am creating the recipe for you'**
  String get aiChefCreatingRecipeMessage;

  /// Fallback error message shown in the AI chef chat.
  ///
  /// In en, this message translates to:
  /// **'I\'m sorry, it seems like something went wrong 😞, try to ask me again please!'**
  String get aiChefGenericErrorMessage;

  /// Error shown when the user submits an empty AI chef message.
  ///
  /// In en, this message translates to:
  /// **'Please type a message first.'**
  String get aiChefErrorPleaseTypeMessageFirst;

  /// Error shown when the app cannot send an AI chef message.
  ///
  /// In en, this message translates to:
  /// **'Could not send your message. Please try again.'**
  String get aiChefErrorCouldNotSendMessage;

  /// Error shown when the AI chef server returns an empty response.
  ///
  /// In en, this message translates to:
  /// **'Empty response from server.'**
  String get aiChefErrorEmptyResponse;

  /// Error shown when a streamed AI chef response is interrupted.
  ///
  /// In en, this message translates to:
  /// **'Stream interrupted. Please try again.'**
  String get aiChefErrorStreamInterrupted;

  /// Error shown when the assistant could not complete a response.
  ///
  /// In en, this message translates to:
  /// **'The assistant could not complete this response.'**
  String get aiChefErrorAssistantCouldNotComplete;

  /// Error shown when the app cannot read the AI chef server response.
  ///
  /// In en, this message translates to:
  /// **'Could not read server response. Please try again.'**
  String get aiChefErrorCouldNotReadServerResponse;

  /// Error shown when the AI chef server response is in an unsupported format.
  ///
  /// In en, this message translates to:
  /// **'Response received in an unsupported format.'**
  String get aiChefErrorResponseUnsupportedFormat;

  /// Error shown when the AI chef server response format is unexpected.
  ///
  /// In en, this message translates to:
  /// **'Unexpected response format from server.'**
  String get aiChefErrorUnexpectedResponseFormat;

  /// Error shown when the AI chef server response cannot be parsed.
  ///
  /// In en, this message translates to:
  /// **'Failed to parse server response.'**
  String get aiChefErrorFailedToParseServerResponse;

  /// Fallback error shown when an AI chef request fails.
  ///
  /// In en, this message translates to:
  /// **'Request failed. Please try again.'**
  String get aiChefErrorRequestFailed;

  /// Error shown when the AI chef server is slow to respond.
  ///
  /// In en, this message translates to:
  /// **'The server is taking too long to respond. Please try again in a moment.'**
  String get aiChefErrorServerSlow;

  /// Error shown when the AI chef server cannot be reached.
  ///
  /// In en, this message translates to:
  /// **'Cannot reach the server right now. Please check your connection and try again.'**
  String get aiChefErrorCannotReachServer;

  /// Error shown when the AI chef request is cancelled.
  ///
  /// In en, this message translates to:
  /// **'Request was cancelled. Please try again.'**
  String get aiChefErrorRequestCancelled;

  /// Error shown when the user's session has expired.
  ///
  /// In en, this message translates to:
  /// **'Your session has expired. Please sign in again.'**
  String get aiChefErrorUnauthorized;

  /// Error shown when the server has an issue handling the request.
  ///
  /// In en, this message translates to:
  /// **'The server hit an issue while handling your request. Please try again shortly.'**
  String get aiChefErrorServerIssue;

  /// Error shown when the requested item cannot be found.
  ///
  /// In en, this message translates to:
  /// **'I could not find what you requested. Please try again.'**
  String get aiChefErrorNotFound;

  /// Error shown when the AI chef service is rate limited or busy.
  ///
  /// In en, this message translates to:
  /// **'I am a bit busy right now. Please try again in a few seconds.'**
  String get aiChefErrorRateLimited;

  /// Error shown when the user's message failed validation.
  ///
  /// In en, this message translates to:
  /// **'I could not process that message. Please rephrase and try again.'**
  String get aiChefErrorValidation;

  /// Generic fallback error shown for AI chef failures.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong on our side. Please try again.'**
  String get aiChefErrorGeneric;

  /// Title shown above suggested substitutions in the AI chef chat.
  ///
  /// In en, this message translates to:
  /// **'Suggested substitutions'**
  String get aiChefSuggestedSubstitutionsTitle;

  /// Fallback label used when the AI chef creates a recipe without a title.
  ///
  /// In en, this message translates to:
  /// **'your recipe'**
  String get aiChefYourRecipeFallback;

  /// Message shown when the AI chef chat reconnects successfully.
  ///
  /// In en, this message translates to:
  /// **'Connection restored. You can continue chatting.'**
  String get aiChefConnectionRestoredMessage;

  /// Message shown after the app saves a recipe from the AI chef chat.
  ///
  /// In en, this message translates to:
  /// **'Great! I\'ve saved your recipe: {recipeName}'**
  String aiChefRecipeSavedConfirmation(Object recipeName);

  /// Greeting shown by the AI chef when adding items to the shopping list.
  ///
  /// In en, this message translates to:
  /// **'Sure! I am adding the items to your shopping list'**
  String get aiChefAddingToShoppingListMessage;

  /// Message shown when the AI chef starts searching user recipes.
  ///
  /// In en, this message translates to:
  /// **'Checking your recipes...'**
  String get aiChefSearchingRecipesMessage;

  /// Message shown when the AI chef starts answering a general cooking question.
  ///
  /// In en, this message translates to:
  /// **'Let me check that for you...'**
  String get aiChefKitchenAssistantMessage;

  /// Title shown when items have been successfully added to the shopping list.
  ///
  /// In en, this message translates to:
  /// **'I added these items to your shopping list:'**
  String get aiChefShoppingListAddedTitle;

  /// Button label to switch to the shopping list screen.
  ///
  /// In en, this message translates to:
  /// **'View Shopping List'**
  String get aiChefNavigateToShoppingListButton;

  /// Ingredient count label shown on each recipe tile in the share recipe dialog.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No ingredients} =1{1 ingredient} other{{count} ingredients}}'**
  String shareRecipeIngredientsCount(num count);

  /// No description provided for @preferencesSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Preferences'**
  String get preferencesSectionTitle;

  /// No description provided for @customizeYourExperienceSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Customize your experience'**
  String get customizeYourExperienceSubtitle;

  /// Title for the language selection section in Preferences.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get languageSectionTitle;

  /// Label for choosing the system default language option.
  ///
  /// In en, this message translates to:
  /// **'System default'**
  String get languageSystemDefaultLabel;

  /// Label for choosing English language.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get languageEnglishLabel;

  /// Label for choosing Hebrew language.
  ///
  /// In en, this message translates to:
  /// **'עברית'**
  String get languageHebrewLabel;

  /// No description provided for @healthyModeTitle.
  ///
  /// In en, this message translates to:
  /// **'Healthy Mode'**
  String get healthyModeTitle;

  /// No description provided for @healthyModeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Show health badges on recipe cards'**
  String get healthyModeSubtitle;

  /// Label shown on recipe cards for high health scores.
  ///
  /// In en, this message translates to:
  /// **'Healthy'**
  String get healthyBadgeLabel;

  /// Label shown on recipe cards for medium health scores.
  ///
  /// In en, this message translates to:
  /// **'Moderately Healthy'**
  String get averageBadgeLabel;

  /// Label shown on recipe cards for low health scores.
  ///
  /// In en, this message translates to:
  /// **'Unhealthy'**
  String get unhealthyBadgeLabel;

  /// Greeting shown when welcoming the signed-in user.
  ///
  /// In en, this message translates to:
  /// **'Welcome, {username}!'**
  String welcomeUser(Object username);

  /// Label for the button to create a folder.
  ///
  /// In en, this message translates to:
  /// **'Create Folder'**
  String get createFolderButtonLabel;

  /// Title for the create new folder dialog.
  ///
  /// In en, this message translates to:
  /// **'New Folder'**
  String get newFolderDialogTitle;

  /// Hint text for the folder name input field.
  ///
  /// In en, this message translates to:
  /// **'Folder name'**
  String get folderNameHint;

  /// Title for the delete folder dialog.
  ///
  /// In en, this message translates to:
  /// **'Delete Folder?'**
  String get deleteFolderTitle;

  /// Option title for deleting a folder along with all sub-folders and recipes.
  ///
  /// In en, this message translates to:
  /// **'Delete folder and all contents'**
  String get deleteFolderOptionAllTitle;

  /// Option description for deleting a folder along with all sub-folders and recipes.
  ///
  /// In en, this message translates to:
  /// **'This will delete the folder, all its sub-folders, and all the recipes inside them.'**
  String get deleteFolderOptionAllMessage;

  /// Option title for deleting only the folder and moving contents up.
  ///
  /// In en, this message translates to:
  /// **'Delete folder only (keep contents)'**
  String get deleteFolderOptionPopTitle;

  /// Option description for deleting only the folder and moving contents up.
  ///
  /// In en, this message translates to:
  /// **'This will delete only the folder. Recipes and sub-folders will move one level up.'**
  String get deleteFolderOptionPopMessage;

  /// Title for the move recipe dialog.
  ///
  /// In en, this message translates to:
  /// **'Move Recipe'**
  String get moveRecipeDialogTitle;

  /// Title for the move folder dialog.
  ///
  /// In en, this message translates to:
  /// **'Move Folder'**
  String get moveFolderDialogTitle;

  /// Option label to move an item to the root level.
  ///
  /// In en, this message translates to:
  /// **'Root (No folder)'**
  String get moveToRootOption;

  /// Generic label for a folder.
  ///
  /// In en, this message translates to:
  /// **'Folder'**
  String get folderLabel;

  /// Title shown when a folder has no recipes or sub-folders.
  ///
  /// In en, this message translates to:
  /// **'This folder is empty'**
  String get emptyFolderTitle;

  /// Subtitle shown when a folder has no recipes or sub-folders.
  ///
  /// In en, this message translates to:
  /// **'Tap the create button to add a recipe or create a sub-folder.'**
  String get emptyFolderSubtitle;

  /// Label for the button/option to move items.
  ///
  /// In en, this message translates to:
  /// **'Move'**
  String get moveButtonLabel;

  /// Snack bar or loader message when saving a folder.
  ///
  /// In en, this message translates to:
  /// **'Saving folder...'**
  String get savingFolderMessage;

  /// Confirmation message shown when a folder is successfully saved.
  ///
  /// In en, this message translates to:
  /// **'Folder saved'**
  String get folderSavedMessage;

  /// Snack bar or loader message when deleting a folder.
  ///
  /// In en, this message translates to:
  /// **'Deleting folder...'**
  String get deletingFolderMessage;

  /// Confirmation message shown when a folder is successfully deleted.
  ///
  /// In en, this message translates to:
  /// **'Folder deleted'**
  String get folderDeletedMessage;

  /// Loader message when moving a recipe.
  ///
  /// In en, this message translates to:
  /// **'Moving recipe to {folderName}...'**
  String movingRecipeMessage(Object folderName);

  /// Confirmation message when a recipe is successfully moved.
  ///
  /// In en, this message translates to:
  /// **'Recipe moved'**
  String get recipeMovedMessage;

  /// Loader message when moving a folder.
  ///
  /// In en, this message translates to:
  /// **'Moving folder to {folderName}...'**
  String movingFolderMessage(Object folderName);

  /// Confirmation message when a folder is successfully moved.
  ///
  /// In en, this message translates to:
  /// **'Folder moved'**
  String get folderMovedMessage;

  /// Confirmation message shown when deleting an empty folder.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to delete this folder?'**
  String get deleteFolderConfirmationMessage;

  /// Header label shown above the folders section.
  ///
  /// In en, this message translates to:
  /// **'Folders'**
  String get foldersHeaderLabel;

  /// Header label shown above the recipes section.
  ///
  /// In en, this message translates to:
  /// **'Recipes'**
  String get recipesHeaderLabel;

  /// Hint text shown in the recipe author input field.
  ///
  /// In en, this message translates to:
  /// **'Recipe By'**
  String get recipeAuthorHint;

  /// Label text shown in the recipe details header prefixing the author name.
  ///
  /// In en, this message translates to:
  /// **'By'**
  String get recipeAuthorLabel;

  /// Name of the AI Chef.
  ///
  /// In en, this message translates to:
  /// **'AI Chef'**
  String get aiChefName;

  /// Confirmation message shown before clearing AI Chef chat history.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to clear the chat history?'**
  String get clearChatHistoryConfirm;

  /// Status message shown while clearing AI Chef chat history.
  ///
  /// In en, this message translates to:
  /// **'Clearing chat history...'**
  String get clearingChatHistory;

  /// Status message shown when AI Chef chat history is successfully cleared.
  ///
  /// In en, this message translates to:
  /// **'Chat history cleared'**
  String get chatHistoryCleared;

  /// Error message shown when clearing AI Chef chat history fails.
  ///
  /// In en, this message translates to:
  /// **'Failed to clear chat history.'**
  String get clearChatHistoryError;

  /// Label for clear buttons.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get clearButtonLabel;

  /// Toast message displayed when text is copied to the clipboard.
  ///
  /// In en, this message translates to:
  /// **'Copied to clipboard'**
  String get copiedToClipboard;

  /// Title shown at the top of the registration form.
  ///
  /// In en, this message translates to:
  /// **'Create your account'**
  String get registerHeaderTitle;

  /// Subtitle shown below the title on the registration form.
  ///
  /// In en, this message translates to:
  /// **'Join EasyBake and start baking with Pierre'**
  String get registerHeaderSubtitle;

  /// Primary label on the floating AI Chef assistant button.
  ///
  /// In en, this message translates to:
  /// **'Ask Pierre'**
  String get askPierreLabel;

  /// Action label shown in the long-press popup menu to copy a chat message.
  ///
  /// In en, this message translates to:
  /// **'Copy text'**
  String get copyTextLabel;

  /// Role subtitle displayed below Chef Pierre in the AI chat header.
  ///
  /// In en, this message translates to:
  /// **'EasyBake AI Chef'**
  String get aiChefHeaderRoleLabel;

  /// Message shown in the centered loading card while the AI Chef chat initializes.
  ///
  /// In en, this message translates to:
  /// **'Loading chat...'**
  String get aiChefLoadingChatMessage;

  /// Title shown on the recipe details instructions tab when the recipe has no instructions.
  ///
  /// In en, this message translates to:
  /// **'No instructions yet'**
  String get noInstructionsTitle;

  /// Subtitle encouraging the user to add instructions when a recipe has none.
  ///
  /// In en, this message translates to:
  /// **'Add step-by-step instructions so you can follow along while cooking.'**
  String get noInstructionsSubtitle;

  /// Button label on the empty instructions card that opens the edit page focused on instructions.
  ///
  /// In en, this message translates to:
  /// **'Add Instructions'**
  String get addInstructionsButtonLabel;

  /// Title of the dialog asking the user if they want to stay signed in after logging in.
  ///
  /// In en, this message translates to:
  /// **'Stay signed in?'**
  String get rememberMeDialogTitle;

  /// Body message of the remember-me confirmation dialog.
  ///
  /// In en, this message translates to:
  /// **'Would you like us to remember you on this device so you stay logged in until you sign out?'**
  String get rememberMeDialogMessage;

  /// Confirm button label in the remember-me dialog.
  ///
  /// In en, this message translates to:
  /// **'Remember me'**
  String get rememberMeConfirmLabel;

  /// Decline button label in the remember-me dialog.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get rememberMeDeclineLabel;

  /// App version label displayed at the bottom of the splash screen.
  ///
  /// In en, this message translates to:
  /// **'v{version}'**
  String appVersionLabel(String version);

  /// Menu item label for sharing a recipe as an image.
  ///
  /// In en, this message translates to:
  /// **'Share Recipe'**
  String get shareActionLabel;

  /// Error message shown if exporting or sharing the recipe image fails.
  ///
  /// In en, this message translates to:
  /// **'Could not export recipe image. Please try again.'**
  String get shareRecipeErrorMessage;

  /// Default share text sent alongside the recipe image.
  ///
  /// In en, this message translates to:
  /// **'{title} - created in EasyBake'**
  String shareRecipeDefaultText(String title);

  /// Label for the health score badge on the shareable recipe image card.
  ///
  /// In en, this message translates to:
  /// **'Health Score'**
  String get shareCardHealthScoreLabel;

  /// Morning greeting shown on the home dashboard.
  ///
  /// In en, this message translates to:
  /// **'Good morning'**
  String get dashboardGreetingMorning;

  /// Afternoon greeting shown on the home dashboard.
  ///
  /// In en, this message translates to:
  /// **'Good afternoon'**
  String get dashboardGreetingAfternoon;

  /// Late afternoon greeting shown on the home dashboard.
  ///
  /// In en, this message translates to:
  /// **'Good afternoon'**
  String get dashboardGreetingLateAfternoon;

  /// Evening greeting shown on the home dashboard.
  ///
  /// In en, this message translates to:
  /// **'Good evening'**
  String get dashboardGreetingEvening;

  /// Culinary subtitle shown below the welcome greeting on the home dashboard.
  ///
  /// In en, this message translates to:
  /// **'What are we baking today?'**
  String get dashboardHeroSubtitle;

  /// Label for total recipes metric in the home dashboard hero.
  ///
  /// In en, this message translates to:
  /// **'Recipes'**
  String get dashboardStatRecipes;

  /// Label for average health score metric in the home dashboard hero.
  ///
  /// In en, this message translates to:
  /// **'Avg Health'**
  String get dashboardStatAvgHealth;

  /// Label for remaining shopping list items metric in the home dashboard hero.
  ///
  /// In en, this message translates to:
  /// **'To Buy'**
  String get dashboardStatToBuy;

  /// Quick action button label to open the AI Chef chat.
  ///
  /// In en, this message translates to:
  /// **'Ask AI Chef'**
  String get dashboardQuickActionAiChef;

  /// Quick action button label to create a new recipe.
  ///
  /// In en, this message translates to:
  /// **'New Recipe'**
  String get dashboardQuickActionNewRecipe;

  /// Quick action button label to open the shopping list.
  ///
  /// In en, this message translates to:
  /// **'Shopping'**
  String get dashboardQuickActionShopping;

  /// Label shown inside the health donut chart center.
  ///
  /// In en, this message translates to:
  /// **'Avg Score'**
  String get dashboardAvgScoreLabel;

  /// Progress summary shown above the shopping list preview on the home dashboard.
  ///
  /// In en, this message translates to:
  /// **'{checked} of {total} checked'**
  String dashboardShoppingProgressLabel(int checked, int total);

  /// Title for the Recipe of the Day section on the home dashboard.
  ///
  /// In en, this message translates to:
  /// **'Recipe of the Day'**
  String get recipeOfTheDayTitle;

  /// Badge label on the Recipe of the Day card.
  ///
  /// In en, this message translates to:
  /// **'Chef Pierre\'s Pick'**
  String get recipeOfTheDayChefBadge;

  /// Button label to view the Recipe of the Day details.
  ///
  /// In en, this message translates to:
  /// **'View Recipe'**
  String get recipeOfTheDayViewButton;

  /// Button label to save the Recipe of the Day to a folder.
  ///
  /// In en, this message translates to:
  /// **'Save Recipe'**
  String get recipeOfTheDaySaveButton;

  /// Button label shown after the Recipe of the Day has already been saved.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get recipeOfTheDaySavedButton;

  /// Dialog title when choosing a folder to save the Recipe of the Day.
  ///
  /// In en, this message translates to:
  /// **'Save to Folder'**
  String get recipeOfTheDaySaveFolderTitle;

  /// Option to save the recipe to the root My Recipes list without a folder.
  ///
  /// In en, this message translates to:
  /// **'My Recipes (No Folder)'**
  String get recipeOfTheDayRootFolderOption;

  /// Confirmation message shown after saving the Recipe of the Day.
  ///
  /// In en, this message translates to:
  /// **'Saved \"{title}\" to your recipes!'**
  String recipeOfTheDaySavedSuccess(String title);

  /// Fallback message when Recipe of the Day fails to load.
  ///
  /// In en, this message translates to:
  /// **'Could not load today\'s recipe. Pull down to refresh.'**
  String get recipeOfTheDayUnavailable;

  /// Loading message shown while searching ingredient suggestions.
  ///
  /// In en, this message translates to:
  /// **'Searching ingredients...'**
  String get searchingIngredients;

  /// Dialog title shown when saving a recipe with no instructions.
  ///
  /// In en, this message translates to:
  /// **'No Instructions Added'**
  String get missingInstructionsDialogTitle;

  /// Dialog body asking whether Chef Pierre should generate missing instructions.
  ///
  /// In en, this message translates to:
  /// **'Would you like Chef Pierre to deduce and write the preparation instructions from your recipe title and ingredients?'**
  String get missingInstructionsDialogBody;

  /// Confirm button label to let Chef Pierre generate missing instructions.
  ///
  /// In en, this message translates to:
  /// **'Trust Pierre'**
  String get letPierreWriteInstructions;

  /// Decline button label to save the recipe without instructions.
  ///
  /// In en, this message translates to:
  /// **'No, Save Without'**
  String get keepWithoutInstructions;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'he'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'he':
      return AppLocalizationsHe();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
