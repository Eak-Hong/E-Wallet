import 'dart:convert';

import '../services/boss_request_service.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'verify_password_screen.dart';
import 'change_email_screen.dart';
import '../services/user_service.dart';
import '../services/language_service.dart';
import '../services/app_text.dart';
import '../services/profile_photo_service.dart';
import 'create_business_screen.dart';
import 'staff_management_screen.dart';
// ============================================================================
// PROFILE SCREEN
// ============================================================================

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final ImagePicker _picker = ImagePicker();

  String? profilePhotoPath;
  Map<String, dynamic>? currentAccount;

  bool _editingName = false;
  bool _editingPhone = false;

  bool _savingName = false;
  bool _savingPhone = false;
  bool _changingEmail = false;
  bool _submittingBossRequest = false;
  late Future<Map<String, dynamic>> _businessStatusFuture;

  late TextEditingController _nameController;
  late TextEditingController _phoneController;

  // ============================================================
  // FONT
  // ============================================================

  TextStyle appFont(
    String language, {
    double fontSize = 16,
    FontWeight fontWeight = FontWeight.normal,
    Color? color,
  }) {
    if (language == 'Khmer') {
      return GoogleFonts.notoSansKhmer(
        fontSize: fontSize,
        fontWeight: fontWeight,
        color: color,
      );
    }

    if (language == 'Chinese') {
      return GoogleFonts.notoSansSc(
        fontSize: fontSize,
        fontWeight: fontWeight,
        color: color,
      );
    }

    return GoogleFonts.notoSans(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
    );
  }

  // ============================================================
  // INIT
  // ============================================================

  @override
  void initState() {
    super.initState();

    _nameController = TextEditingController(text: UserService.currentUserName);

    _phoneController = TextEditingController(
      text: UserService.currentUserPhone,
    );

    _loadCurrentAccount();
    _loadProfilePhoto();
    _businessStatusFuture = BossRequestService.getMyBusiness();
  }

  // ============================================================
  // DISPOSE
  // ============================================================

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();

    super.dispose();
  }

  // ============================================================
  // SYNC FIREBASE AUTH EMAIL TO FIRESTORE
  // ============================================================

  Future<void> _syncAuthEmailToFirestore() async {
    final userId = UserService.currentUserId;

    if (userId.isEmpty) return;

    try {
      User? firebaseUser = FirebaseAuth.instance.currentUser;

      if (firebaseUser == null) return;

      await firebaseUser.reload();

      firebaseUser = FirebaseAuth.instance.currentUser;

      if (firebaseUser == null) return;

      final authEmail = firebaseUser.email?.trim();

      if (authEmail == null || authEmail.isEmpty) {
        return;
      }

      final docRef = FirebaseFirestore.instance.collection('users').doc(userId);

      final doc = await docRef.get();

      if (!doc.exists) return;

      final data = doc.data();

      final firestoreEmail = data?['email']?.toString().trim() ?? '';

      if (firestoreEmail.toLowerCase() != authEmail.toLowerCase()) {
        await docRef.update({'email': authEmail});

        debugPrint('================================');
        debugPrint('EMAIL SYNC SUCCESSFUL');
        debugPrint('AUTH EMAIL: $authEmail');
        debugPrint('FIRESTORE EMAIL UPDATED');
        debugPrint('================================');
      }

      UserService.currentUserEmail = authEmail;
    } catch (e) {
      debugPrint('Error syncing Auth email to Firestore: $e');
    }
  }

  // ============================================================
  // LOAD CURRENT ACCOUNT
  // ============================================================

  Future<void> _loadCurrentAccount() async {
    final userId = UserService.currentUserId;

    if (userId.isEmpty) return;

    try {
      await _syncAuthEmailToFirestore();

      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(userId)
          .get();

      if (!mounted) return;

      if (doc.exists) {
        final data = doc.data();

        setState(() {
          currentAccount = data;

          final name = data?['fullName']?.toString() ?? '';

          final phone = data?['phone']?.toString() ?? '';

          _nameController.text = name;
          _phoneController.text = phone;
        });

        UserService.currentUserName = data?['fullName']?.toString() ?? '';

        UserService.currentUserPhone = data?['phone']?.toString() ?? '';
      }
    } catch (e) {
      debugPrint('Error loading account: $e');
    }
  }

  // ============================================================
  // LOAD PROFILE PHOTO
  // ============================================================

  Future<void> _loadProfilePhoto() async {
    final userId = UserService.currentUserId;

    if (userId.isEmpty) return;

    try {
      final path = await ProfilePhotoService.getPhotoPath(userId);

      if (!mounted) return;

      setState(() {
        profilePhotoPath = path;
      });
    } catch (e) {
      debugPrint('Error loading profile photo: $e');
    }
  }

  // ============================================================
  // PICK PROFILE PHOTO
  // ============================================================

  Future<void> _pickProfilePhoto(ImageSource source) async {
    try {
      final XFile? image = await _picker.pickImage(
        source: source,
        maxWidth: 500,
        maxHeight: 500,
        imageQuality: 70,
      );

      if (image == null) return;

      final userId = UserService.currentUserId;

      if (userId.isEmpty) return;

      final String photoData = await ProfilePhotoService.savePhoto(
        userId,
        image,
      );

      if (!mounted) return;

      setState(() {
        profilePhotoPath = photoData;
      });
    } catch (e) {
      debugPrint('PROFILE PHOTO ERROR: $e');

      if (!mounted) return;

      _showMessage(AppText.get('unable_to_select_photo'), error: true);
    }
  }

  // ============================================================
  // REMOVE PROFILE PHOTO
  // ============================================================

  Future<void> _removeProfilePhoto() async {
    final userId = UserService.currentUserId;

    if (userId.isEmpty) return;

    try {
      await ProfilePhotoService.removePhoto(userId);

      if (!mounted) return;

      setState(() {
        profilePhotoPath = null;
      });
    } catch (e) {
      debugPrint('Error removing profile photo: $e');
    }
  }

  // ============================================================
  // PHOTO MENU
  // ============================================================

  void _showPhotoOptions() {
    final language = LanguageService.languageNotifier.value;

    showModalBottomSheet(
      context: context,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  AppText.get('profile_photo'),
                  style: appFont(
                    language,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 20),

                ListTile(
                  leading: const Icon(Icons.photo_library_outlined),
                  title: Text(AppText.get('gallery'), style: appFont(language)),
                  onTap: () {
                    Navigator.pop(context);

                    _pickProfilePhoto(ImageSource.gallery);
                  },
                ),

                ListTile(
                  leading: const Icon(Icons.camera_alt_outlined),
                  title: Text(AppText.get('camera'), style: appFont(language)),
                  onTap: () {
                    Navigator.pop(context);

                    _pickProfilePhoto(ImageSource.camera);
                  },
                ),

                if (profilePhotoPath != null)
                  ListTile(
                    leading: const Icon(
                      Icons.delete_outline,
                      color: Colors.red,
                    ),
                    title: Text(
                      AppText.get('remove_photo'),
                      style: appFont(language, color: Colors.red),
                    ),
                    onTap: () {
                      Navigator.pop(context);

                      _removeProfilePhoto();
                    },
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  // ============================================================
  // SHOW MESSAGE
  // ============================================================

  void _showMessage(String message, {bool error = false}) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).hideCurrentSnackBar();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.all(16),
        backgroundColor: error ? Colors.red.shade600 : null,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        content: Text(
          message,
          style: appFont(
            LanguageService.languageNotifier.value,
            color: Colors.white,
          ),
        ),
      ),
    );
  }

  // ============================================================
  // SAVE FULL NAME
  // ============================================================

  Future<void> _saveName() async {
    final name = _nameController.text.trim();

    if (name.isEmpty) {
      _showMessage(AppText.get('enter_full_name'), error: true);
      return;
    }

    final userId = UserService.currentUserId;

    if (userId.isEmpty) {
      _showMessage(AppText.get('account_not_found'), error: true);
      return;
    }

    setState(() {
      _savingName = true;
    });

    try {
      await FirebaseFirestore.instance.collection('users').doc(userId).update({
        'fullName': name,
      });

      UserService.currentUserName = name;

      if (!mounted) return;

      setState(() {
        _savingName = false;
        _editingName = false;
      });

      _showMessage(AppText.get('profile_updated'));
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _savingName = false;
      });

      debugPrint('ERROR SAVING NAME: $e');

      _showMessage(AppText.get('profile_update_failed'), error: true);
    }
  }

  // ============================================================
  // SAVE PHONE
  // ============================================================

  Future<void> _savePhone() async {
    final phone = _phoneController.text.trim();

    final userId = UserService.currentUserId;

    if (userId.isEmpty) {
      _showMessage(AppText.get('account_not_found'), error: true);
      return;
    }

    setState(() {
      _savingPhone = true;
    });

    try {
      await FirebaseFirestore.instance.collection('users').doc(userId).update({
        'phone': phone,
      });

      UserService.currentUserPhone = phone;

      if (!mounted) return;

      setState(() {
        _savingPhone = false;
        _editingPhone = false;
      });

      _showMessage(AppText.get('profile_updated'));
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _savingPhone = false;
      });

      debugPrint('ERROR SAVING PHONE: $e');

      _showMessage(AppText.get('profile_update_failed'), error: true);
    }
  }

  // ============================================================
  // CANCEL NAME EDIT
  // ============================================================

  void _cancelNameEdit() {
    _nameController.text = UserService.currentUserName;

    setState(() {
      _editingName = false;
    });
  }

  // ============================================================
  // CANCEL PHONE EDIT
  // ============================================================

  void _cancelPhoneEdit() {
    _phoneController.text = UserService.currentUserPhone;

    setState(() {
      _editingPhone = false;
    });
  }

  // ============================================================
  // VALIDATE EMAIL
  // ============================================================

  // ============================================================
  // CHANGE EMAIL
  // ============================================================

  Future<void> _changeEmail() async {
    if (_changingEmail) return;

    User? firebaseUser = FirebaseAuth.instance.currentUser;

    if (firebaseUser == null) {
      _showMessage(AppText.get('account_not_found'), error: true);
      return;
    }

    try {
      // ============================================================
      // RELOAD USER
      // ============================================================

      await firebaseUser.reload();

      firebaseUser = FirebaseAuth.instance.currentUser;

      if (firebaseUser == null) {
        _showMessage(AppText.get('account_not_found'), error: true);
        return;
      }

      final currentEmail = firebaseUser.email?.trim() ?? '';

      if (currentEmail.isEmpty) {
        _showMessage(AppText.get('account_email_not_found'), error: true);
        return;
      }

      // ============================================================
      // VERIFY CURRENT PASSWORD
      // ============================================================

      if (!mounted) {
        return;
      }

      final bool? passwordVerified = await Navigator.of(context).push<bool>(
        MaterialPageRoute(builder: (_) => const VerifyPasswordScreen()),
      );

      if (!mounted || passwordVerified != true) {
        return;
      }

      // ============================================================
      // OPEN CHANGE EMAIL PAGE
      // ============================================================

      final String? newEmail = await Navigator.of(context).push<String>(
        MaterialPageRoute(
          builder: (_) => ChangeEmailScreen(currentEmail: currentEmail),
        ),
      );

      if (!mounted || newEmail == null || newEmail.isEmpty) {
        return;
      }

      // ============================================================
      // CHECK FIRESTORE DUPLICATE
      // ============================================================

      final usersSnapshot = await FirebaseFirestore.instance
          .collection('users')
          .get();

      for (final doc in usersSnapshot.docs) {
        if (doc.id == UserService.currentUserId) {
          continue;
        }

        final storedEmail =
            doc.data()['email']?.toString().trim().toLowerCase() ?? '';

        if (storedEmail == newEmail.toLowerCase()) {
          _showMessage(AppText.get('email_already_in_use'), error: true);
          return;
        }
      }

      // ============================================================
      // SEND VERIFICATION EMAIL
      // ============================================================

      if (!mounted) return;

      setState(() {
        _changingEmail = true;
      });

      await firebaseUser.verifyBeforeUpdateEmail(newEmail);

      if (!mounted) return;

      setState(() {
        _changingEmail = false;
      });

      _showMessage(AppText.get('verification_email_sent'));
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;

      setState(() {
        _changingEmail = false;
      });

      debugPrint('CHANGE EMAIL ERROR: ${e.code}');

      String message;

      switch (e.code) {
        case 'email-already-in-use':
          message = AppText.get('email_already_in_use');
          break;

        case 'invalid-email':
          message = AppText.get('invalid_email');
          break;

        case 'requires-recent-login':
          message = AppText.get('login_again_before_change_email');
          break;

        case 'operation-not-allowed':
          message = AppText.get('email_change_not_allowed');
          break;

        default:
          message = e.message ?? AppText.get('unable_to_update_email');
      }

      _showMessage(message, error: true);
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _changingEmail = false;
      });

      debugPrint('CHANGE EMAIL UNKNOWN ERROR: $e');

      _showMessage(AppText.get('unable_to_update_email'), error: true);
    }
  }

  // ============================================================
  // SUBMIT BOSS ACCESS REQUEST
  // ============================================================

  Future<void> _submitBossRequest() async {
    if (_submittingBossRequest) return;

    setState(() {
      _submittingBossRequest = true;
    });

    try {
      await BossRequestService.submitBossRequest();

      _showMessage(AppText.get('boss_request_submitted'));
    } catch (error) {
      _showMessage(
        error.toString().replaceFirst('Exception: ', ''),
        error: true,
      );
    } finally {
      if (mounted) {
        setState(() {
          _submittingBossRequest = false;
        });
      }
    }
  }

  // ============================================================
  // BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String>(
      valueListenable: LanguageService.languageNotifier,
      builder: (context, language, child) {
        final theme = Theme.of(context);

        final scheme = theme.colorScheme;

        final backgroundColor = theme.brightness == Brightness.dark
            ? const Color(0xFF0F172A)
            : const Color(0xFFF5F7FB);

        final cardColor = scheme.surfaceContainer;

        final name = UserService.currentUserName.isNotEmpty
            ? UserService.currentUserName
            : 'User';

        final email = UserService.currentUserEmail;

        final accountNumber =
            currentAccount?['accountNumber']?.toString() ?? '';

        return Scaffold(
          backgroundColor: backgroundColor,

          appBar: AppBar(
            elevation: 0,
            backgroundColor: backgroundColor,
            title: Text(
              AppText.get('profile'),
              style: appFont(
                language,
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
            centerTitle: true,
          ),

          body: RefreshIndicator(
            onRefresh: () async {
              await _loadCurrentAccount();
              await _loadProfilePhoto();
            },
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  // ======================================================
                  // PROFILE HEADER
                  // ======================================================
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: cardColor,
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Column(
                      children: [
                        GestureDetector(
                          onTap: _showPhotoOptions,
                          child: Stack(
                            alignment: Alignment.bottomRight,
                            children: [
                              CircleAvatar(
                                radius: 55,
                                backgroundColor: scheme.primaryContainer,
                                backgroundImage: profilePhotoPath != null
                                    ? MemoryImage(
                                        base64Decode(
                                          profilePhotoPath!.split(',').last,
                                        ),
                                      )
                                    : null,
                                child: profilePhotoPath == null
                                    ? Icon(
                                        Icons.person,
                                        size: 60,
                                        color: scheme.primary,
                                      )
                                    : null,
                              ),
                              Container(
                                padding: const EdgeInsets.all(9),
                                decoration: BoxDecoration(
                                  color: scheme.primary,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: cardColor,
                                    width: 3,
                                  ),
                                ),
                                child: Icon(
                                  Icons.camera_alt,
                                  size: 18,
                                  color: scheme.onPrimary,
                                ),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 18),

                        Text(
                          name,
                          textAlign: TextAlign.center,
                          style: appFont(
                            language,
                            fontSize: 23,
                            fontWeight: FontWeight.bold,
                          ),
                        ),

                        const SizedBox(height: 6),

                        Text(
                          email.isNotEmpty ? email : AppText.get('no_email'),
                          textAlign: TextAlign.center,
                          style: appFont(
                            language,
                            fontSize: 14,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),

                        if (accountNumber.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 7,
                            ),
                            decoration: BoxDecoration(
                              color: scheme.primaryContainer,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              accountNumber,
                              style: appFont(
                                language,
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: scheme.onPrimaryContainer,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  // ======================================================
                  // PERSONAL INFORMATION
                  // ======================================================
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      AppText.get('personal_information'),
                      style: appFont(
                        language,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),

                  const SizedBox(height: 12),

                  Container(
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: cardColor,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Column(
                      children: [
                        // ==================================================
                        // FULL NAME
                        // ==================================================
                        _editableInfoTile(
                          context,
                          language,
                          icon: Icons.person_outline,
                          title: AppText.get('full_name'),
                          controller: _nameController,
                          editing: _editingName,
                          saving: _savingName,
                          onEdit: () {
                            setState(() {
                              _editingName = true;
                            });
                          },
                          onSave: _saveName,
                          onCancel: _cancelNameEdit,
                        ),

                        const Divider(height: 1),

                        // ==================================================
                        // EMAIL
                        // ==================================================
                        _emailInfoTile(context, language, email: email),

                        const Divider(height: 1),

                        // ==================================================
                        // PHONE
                        // ==================================================
                        _editableInfoTile(
                          context,
                          language,
                          icon: Icons.phone_outlined,
                          title: AppText.get('phone'),
                          controller: _phoneController,
                          editing: _editingPhone,
                          saving: _savingPhone,
                          keyboardType: TextInputType.phone,
                          onEdit: () {
                            setState(() {
                              _editingPhone = true;
                            });
                          },
                          onSave: _savePhone,
                          onCancel: _cancelPhoneEdit,
                        ),

                        // ==================================================
                        // ACCOUNT NUMBER
                        // ==================================================
                        if (accountNumber.isNotEmpty) ...[
                          const Divider(height: 1),

                          _profileInfoTile(
                            context,
                            language,
                            icon: Icons.account_balance_wallet_outlined,
                            title: AppText.get('account_number'),
                            value: accountNumber,
                          ),
                        ],
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  // ======================================================
                  // BOSS ACCESS
                  // ======================================================
                  StreamBuilder<Map<String, dynamic>?>(
                    stream: BossRequestService.watchMyRequest(),
                    builder: (context, snapshot) {
                      final requestStatus =
                          snapshot.data?['status']?.toString() ?? '';

                      final isPending = requestStatus == 'pending';
                      final isApproved = requestStatus == 'approved';
                      final isRejected = requestStatus == 'rejected';

                      return Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: cardColor,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  Icons.business_center_rounded,
                                  color: scheme.primary,
                                  size: 25,
                                ),
                                const SizedBox(width: 10),
                                Text(
                                  AppText.get('boss_access'),
                                  style: appFont(
                                    language,
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Text(
                              AppText.get('boss_access_description'),
                              style: appFont(
                                language,
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: 16),

                            if (snapshot.hasError)
                              Text(
                                snapshot.error.toString(),
                                style: appFont(language, color: scheme.error),
                              )
                            else if (snapshot.connectionState ==
                                    ConnectionState.waiting &&
                                !snapshot.hasData)
                              const Center(child: CircularProgressIndicator())
                            else if (isPending)
                              Row(
                                children: [
                                  const Icon(
                                    Icons.hourglass_top_rounded,
                                    color: Colors.orange,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      '${AppText.get('status')}: '
                                      '${AppText.get('pending')}',
                                      style: appFont(
                                        language,
                                        color: Colors.orange,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ],
                              )
                            else if (isApproved)
                              FutureBuilder<Map<String, dynamic>>(
                                future: _businessStatusFuture,
                                builder: (context, businessSnapshot) {
                                  if (businessSnapshot.connectionState ==
                                      ConnectionState.waiting) {
                                    return const Center(
                                      child: CircularProgressIndicator(),
                                    );
                                  }

                                  if (businessSnapshot.hasError) {
                                    return Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        const Text(
                                          'Unable to check business status.',
                                        ),
                                        TextButton(
                                          onPressed: () {
                                            setState(() {
                                              _businessStatusFuture =
                                                  BossRequestService.getMyBusiness();
                                            });
                                          },
                                          child: const Text('Try Again'),
                                        ),
                                      ],
                                    );
                                  }

                                  final businessData = businessSnapshot.data;
                                  final hasBusiness =
                                      businessData?['exists'] == true;

                                  if (hasBusiness) {
                                    return Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      children: [
                                        Text(
                                          'Business: ${businessData?['businessName'] ?? 'Your business'}',
                                          style: appFont(
                                            language,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        const SizedBox(height: 12),
                                        FilledButton.icon(
                                          onPressed: () {
                                            Navigator.push(
                                              context,
                                              MaterialPageRoute(
                                                builder: (_) =>
                                                    const StaffManagementScreen(),
                                              ),
                                            );
                                          },
                                          icon: const Icon(
                                            Icons.groups_rounded,
                                          ),
                                          label: Text(
                                            AppText.get('manage_staff'),
                                          ),
                                        ),
                                      ],
                                    );
                                  }

                                  return SizedBox(
                                    width: double.infinity,
                                    child: FilledButton.icon(
                                      onPressed: () async {
                                        final result =
                                            await Navigator.push<bool>(
                                              context,
                                              MaterialPageRoute(
                                                builder: (_) =>
                                                    const CreateBusinessScreen(),
                                              ),
                                            );

                                        if (result == true && mounted) {
                                          setState(() {
                                            _businessStatusFuture =
                                                BossRequestService.getMyBusiness();
                                          });

                                          _showMessage(
                                            'Business created successfully.',
                                          );
                                        }
                                      },
                                      icon: const Icon(
                                        Icons.add_business_rounded,
                                      ),
                                      label: const Text('Create Business'),
                                    ),
                                  );
                                },
                              )
                            else ...[
                              if (isRejected) ...[
                                Text(
                                  AppText.get('boss_request_rejected'),
                                  style: appFont(language, color: scheme.error),
                                ),
                                const SizedBox(height: 12),
                              ],
                              SizedBox(
                                width: double.infinity,
                                child: FilledButton.icon(
                                  onPressed: _submittingBossRequest
                                      ? null
                                      : _submitBossRequest,
                                  icon: _submittingBossRequest
                                      ? const SizedBox(
                                          width: 18,
                                          height: 18,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                          ),
                                        )
                                      : const Icon(Icons.send_rounded),
                                  label: Text(
                                    AppText.get('submit_request'),
                                    style: appFont(language),
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      );
                    },
                  ),

                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  // ============================================================
  // EDITABLE INFO TILE
  // ============================================================

  Widget _editableInfoTile(
    BuildContext context,
    String language, {
    required IconData icon,
    required String title,
    required TextEditingController controller,
    required bool editing,
    required bool saving,
    required VoidCallback onEdit,
    required VoidCallback onSave,
    required VoidCallback onCancel,
    TextInputType keyboardType = TextInputType.text,
  }) {
    final scheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: scheme.primaryContainer,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: scheme.primary, size: 22),
          ),

          const SizedBox(width: 14),

          Expanded(
            child: editing
                ? TextField(
                    controller: controller,
                    autofocus: true,
                    keyboardType: keyboardType,
                    style: appFont(
                      language,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                    decoration: InputDecoration(
                      labelText: title,
                      labelStyle: appFont(language, fontSize: 13),
                      isDense: true,
                      border: const OutlineInputBorder(),
                    ),
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: appFont(
                          language,
                          fontSize: 13,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        controller.text.isNotEmpty ? controller.text : '-',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: appFont(
                          language,
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
          ),

          const SizedBox(width: 8),

          if (editing) ...[
            IconButton(
              tooltip: AppText.get('save'),
              onPressed: saving ? null : onSave,
              icon: saving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Icon(Icons.check, color: scheme.primary),
            ),
            IconButton(
              tooltip: AppText.get('cancel'),
              onPressed: saving ? null : onCancel,
              icon: const Icon(Icons.close),
            ),
          ] else
            IconButton(
              tooltip: AppText.get('edit_profile'),
              onPressed: onEdit,
              icon: Icon(Icons.edit_outlined, size: 20, color: scheme.primary),
            ),
        ],
      ),
    );
  }

  // ============================================================
  // EMAIL INFO TILE
  // ============================================================

  Widget _emailInfoTile(
    BuildContext context,
    String language, {
    required String email,
  }) {
    final scheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: scheme.primaryContainer,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(Icons.email_outlined, color: scheme.primary, size: 22),
          ),

          const SizedBox(width: 14),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppText.get('email'),
                  style: appFont(
                    language,
                    fontSize: 13,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  email.isNotEmpty ? email : AppText.get('no_email'),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: appFont(
                    language,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(width: 8),

          IconButton(
            tooltip: AppText.get('change_email'),
            onPressed: _changingEmail ? null : _changeEmail,
            icon: _changingEmail
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Icon(Icons.edit_outlined, size: 20, color: scheme.primary),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // NORMAL INFO TILE
  // ============================================================

  Widget _profileInfoTile(
    BuildContext context,
    String language, {
    required IconData icon,
    required String title,
    required String value,
  }) {
    final scheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: scheme.primaryContainer,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: scheme.primary, size: 22),
          ),

          const SizedBox(width: 14),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: appFont(
                    language,
                    fontSize: 13,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: appFont(
                    language,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
