import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:image_picker/image_picker.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/models/user_model.dart';
import '../../../services/profile_service.dart';
import '../../../services/user_service.dart';
import '../auth/login_screen.dart';
import '../cart/cart_screen.dart';
import '../home/main_shell.dart';
import '../orders/order_history_screen.dart';
import '../product/product_listing_screen.dart';
import '../wishlist/wishlist_screen.dart';
import 'address_book_screen.dart';
import 'feedback_screen.dart';
import 'help_support_screen.dart';
import 'messages_screen.dart';
import 'payment_methods_screen.dart';
import 'settings_screen.dart';

class ProfileScreen extends StatefulWidget {
  static const routeName = '/profile';

  final bool fromShell;

  const ProfileScreen({super.key, this.fromShell = false});
  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final UserService _userService = UserService();
  final ProfileService _profileService = ProfileService();
  final ImagePicker _imagePicker = ImagePicker();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _addressController = TextEditingController();
  late final String _uid;
  bool _isEditing = false;
  bool _isSaving = false;
  bool _isUploadingImage = false;
  String? _loadedProfileUid;

  @override
  void initState() {
    super.initState();
    final currentUser = FirebaseAuth.instance.currentUser;
    _uid = currentUser?.uid ?? '';
    if (_uid.isNotEmpty) {
      _ensureProfileDocument();
    }
  }

  Future<void> _ensureProfileDocument() async {
    try {
      await _userService.getCurrentUserProfile();
    } catch (error) {
      debugPrint('Profile document ensure failed: $error');
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  void _syncControllers(UserModel profile) {
    if (_isEditing && _loadedProfileUid == profile.uid) return;
    _loadedProfileUid = profile.uid;
    _nameController.text = profile.name;
    _phoneController.text = profile.phone;
    _addressController.text = profile.address;
  }

  Future<void> _signOut() async {
    await FirebaseAuth.instance.signOut();
    if (!mounted) return;
    Navigator.pushNamedAndRemoveUntil(
        context, LoginScreen.routeName, (_) => false);
  }

  void _openProfileMenuItem(String item) {
    final routeName = switch (item) {
      'My Orders' => OrderHistoryScreen.routeName,
      'Wishlist' => WishlistScreen.routeName,
      'Address Book' => AddressBookScreen.routeName,
      'Payment Methods' => PaymentMethodsScreen.routeName,
      'Settings' => SettingsScreen.routeName,
      'Help & Support' => HelpSupportScreen.routeName,
      'Messages' => MessagesScreen.routeName,
      'Feedback' => FeedbackScreen.routeName,
      _ => '',
    };

    if (routeName.isNotEmpty) {
      Navigator.pushNamed(context, routeName);
    }
  }

  Future<void> _showProfileImageSheet(String currentImageUrl) async {
    if (_isUploadingImage) return;
    final action = await showModalBottomSheet<_ProfileImageAction>(
      context: context,
      showDragHandle: true,
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ListTile(
                  leading: const Icon(Icons.photo_camera_outlined),
                  title: const Text('Camera'),
                  onTap: () => Navigator.pop(
                    context,
                    const _ProfileImageAction.camera(),
                  ),
                ),
                ListTile(
                  leading: const Icon(Icons.photo_library_outlined),
                  title: const Text('Gallery'),
                  onTap: () => Navigator.pop(
                    context,
                    const _ProfileImageAction.gallery(),
                  ),
                ),
                if (currentImageUrl.trim().isNotEmpty)
                  ListTile(
                    leading: const Icon(
                      Icons.delete_outline,
                      color: Colors.red,
                    ),
                    title: const Text('Remove Photo'),
                    onTap: () => Navigator.pop(
                      context,
                      const _ProfileImageAction.remove(),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );

    if (!mounted) return;
    if (action == null) return;
    if (action.remove) {
      await _removeProfileImage();
      return;
    }
    await _pickAndUploadProfileImage(action.source!);
  }

  Future<void> _pickAndUploadProfileImage(ImageSource source) async {
    try {
      debugPrint('Starting profile image upload...');
      debugPrint('Current uid: $_uid');
      debugPrint('Starting profile image picker for source: $source');

      final pickedFile = await _imagePicker.pickImage(
        source: source,
        imageQuality: 85,
        maxWidth: 900,
      );
      if (pickedFile == null) {
        debugPrint('Profile image picker cancelled by user.');
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No image selected')),
        );
        return;
      }

      debugPrint('Image picked: ${pickedFile.name}');
      final croppedFile = await _cropProfileImage(pickedFile.path);
      if (croppedFile == null) {
        debugPrint('Profile image crop cancelled by user.');
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Image crop cancelled')),
        );
        return;
      }

      debugPrint('Image cropped');
      final bytes = await croppedFile.readAsBytes();
      if (bytes.isEmpty) {
        throw Exception('Cropped image is empty');
      }

      if (!mounted) return;
      setState(() => _isUploadingImage = true);
      debugPrint('Uploading to Storage path: profile_images/$_uid/profile.jpg');

      final downloadUrl = await _profileService.uploadProfileImageBytes(
        bytes: bytes,
        uid: _uid,
        fileName: 'profile.jpg',
        mimeType: 'image/jpeg',
      );

      debugPrint('Download URL: $downloadUrl');
      debugPrint('Firestore profileImageUrl updated successfully');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profile image updated successfully.')),
      );
    } on FirebaseException catch (error) {
      debugPrint(
        'Firebase upload error: ${error.code} - ${error.message}',
      );
      if (!mounted) return;
      final message =
          error.code == 'permission-denied' || error.code == 'unauthorized'
              ? 'Permission denied. Please check Firebase Storage rules.'
              : 'Image upload failed: ${error.message ?? error.code}';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message)),
      );
    } catch (error, stackTrace) {
      debugPrint('Profile image upload failed: $error');
      debugPrintStack(stackTrace: stackTrace);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Image upload failed: $error')),
      );
    } finally {
      if (mounted) {
        debugPrint('Profile image upload stopped. isUploadingImage=false');
        setState(() => _isUploadingImage = false);
      }
    }
  }

  Future<CroppedFile?> _cropProfileImage(String sourcePath) {
    final screenSize = MediaQuery.of(context).size;
    final cropperSide = screenSize.height < 700 ? 260 : 300;
    final minCropBoxSide = screenSize.height < 700 ? 210.0 : 240.0;

    return ImageCropper().cropImage(
      sourcePath: sourcePath,
      compressFormat: ImageCompressFormat.jpg,
      compressQuality: 85,
      aspectRatio: const CropAspectRatio(ratioX: 1, ratioY: 1),
      uiSettings: [
        WebUiSettings(
          context: context,
          presentStyle: WebPresentStyle.dialog,
          size: CropperSize(width: cropperSide, height: cropperSide),
          initialAspectRatio: 1,
          viewwMode: WebViewMode.mode_1,
          zoomable: true,
          scalable: true,
          movable: true,
          cropBoxMovable: true,
          cropBoxResizable: false,
          minCropBoxWidth: minCropBoxSide,
          minCropBoxHeight: minCropBoxSide,
          customDialogBuilder: (cropper, initCropper, crop, rotate, scale) {
            return _ProfileCropDialog(
              cropper: cropper,
              initCropper: initCropper,
              crop: crop,
              rotate: rotate,
              scale: scale,
            );
          },
          translations: const WebTranslations(
            title: 'Crop Profile Image',
            rotateLeftTooltip: 'Rotate left',
            rotateRightTooltip: 'Rotate right',
            cancelButton: 'Cancel',
            cropButton: 'Save',
          ),
        ),
        AndroidUiSettings(
          toolbarTitle: 'Crop Profile Image',
          toolbarColor: const Color(0xFFE91E63),
          toolbarWidgetColor: Colors.white,
          lockAspectRatio: true,
          cropStyle: CropStyle.circle,
          initAspectRatio: CropAspectRatioPreset.square,
          aspectRatioPresets: const [CropAspectRatioPreset.square],
        ),
        IOSUiSettings(
          title: 'Crop Profile Image',
          aspectRatioLockEnabled: true,
          cropStyle: CropStyle.circle,
          aspectRatioPresets: const [CropAspectRatioPreset.square],
        ),
      ],
    );
  }

  Future<void> _removeProfileImage() async {
    try {
      setState(() => _isUploadingImage = true);
      await _profileService.removeProfileImage();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profile image removed.')),
      );
    } on FirebaseException catch (error) {
      debugPrint('Profile image remove failed: $error');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Remove failed: ${error.message ?? error.code}')),
      );
    } catch (error) {
      debugPrint('Profile image remove failed: $error');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Remove failed: $error')),
      );
    } finally {
      if (mounted) setState(() => _isUploadingImage = false);
    }
  }

  Future<void> _saveProfile() async {
    try {
      setState(() => _isSaving = true);
      await _userService.updateUserProfile(
        name: _nameController.text,
        phone: _phoneController.text,
        address: _addressController.text,
      );
      if (!mounted) return;
      setState(() => _isEditing = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profile updated successfully.')),
      );
    } on FirebaseException catch (error) {
      debugPrint('Profile update failed: $error');
      if (!mounted) return;
      final message = error.code == 'permission-denied'
          ? 'Permission denied. Please check Firestore rules.'
          : 'Profile update failed: ${error.message ?? error.code}';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message)),
      );
    } catch (error) {
      debugPrint('Profile update failed: $error');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Profile update failed: $error')),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final items = [
      'My Orders',
      'Wishlist',
      'Address Book',
      'Payment Methods',
      'Settings',
      'Help & Support',
      'Messages',
      'Feedback'
    ];
    if (_uid.isEmpty) {
      return const Center(child: Text('No user signed in'));
    }

    return StreamBuilder<UserModel>(
      stream: _userService.streamCurrentUserProfile(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          debugPrint('Profile stream failed: ${snapshot.error}');
          return const Center(child: Text('Unable to load profile.'));
        }
        final profile = snapshot.data ??
            UserModel(
              uid: _uid,
              name: FirebaseAuth.instance.currentUser?.displayName ?? '',
              email: FirebaseAuth.instance.currentUser?.email ?? '',
              phone: '',
              address: '',
              profileImageUrl: '',
            );
        _syncControllers(profile);

        return Scaffold(
          backgroundColor: AppColors.background,
          bottomNavigationBar:
              widget.fromShell ? null : const _ProfileBottomNavigation(),
          body: SafeArea(
              child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 20),
            child: Column(children: [
            _ProfileHeader(showBackButton: !widget.fromShell),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.75),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.border)),
              child: Column(
                children: [
                  Row(children: [
                    _ProfileAvatar(
                      imageUrl: profile.profileImageUrl,
                      updatedAt: profile.updatedAt,
                      isUploading: _isUploadingImage,
                      onTap: _isUploadingImage
                          ? null
                          : () => _showProfileImageSheet(
                                profile.profileImageUrl,
                              ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            profile.name.isEmpty ? 'My Profile' : profile.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            profile.email,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: AppColors.muted),
                          ),
                          if (profile.phone.isNotEmpty) ...[
                            const SizedBox(height: 2),
                            Text(
                              profile.phone,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: AppColors.muted,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    Tooltip(
                      message: 'Edit profile details',
                      child: TextButton.icon(
                        onPressed: () => setState(() => _isEditing = true),
                        icon: const Icon(Icons.edit_outlined, size: 18),
                        label: const Text('Edit'),
                      ),
                    ),
                  ]),
                  const SizedBox(height: 14),
                  _ProfileTextField(
                    controller: _nameController,
                    label: 'Name',
                    icon: Icons.person_outline_rounded,
                    enabled: _isEditing,
                  ),
                  const SizedBox(height: 10),
                  _ProfileTextField(
                    controller: _phoneController,
                    label: 'Phone',
                    icon: Icons.phone_outlined,
                    enabled: _isEditing,
                    keyboardType: TextInputType.phone,
                  ),
                  const SizedBox(height: 10),
                  _ProfileTextField(
                    controller: _addressController,
                    label: 'Address',
                    icon: Icons.location_on_outlined,
                    enabled: _isEditing,
                    maxLines: 2,
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: _isEditing && !_isSaving
                              ? () {
                                  setState(() => _isEditing = false);
                                  _syncControllers(profile);
                                }
                              : null,
                          child: const Text('Cancel'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Tooltip(
                          message: 'Save profile changes',
                          child: FilledButton(
                            onPressed:
                                _isEditing && !_isSaving ? _saveProfile : null,
                            child: _isSaving
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Text('Save'),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                  color: AppColors.success,
                  borderRadius: BorderRadius.circular(10)),
              child: Row(children: [
                Expanded(
                    child: Text('You have 120 points',
                        style: Theme.of(context)
                            .textTheme
                            .titleMedium
                            ?.copyWith(color: Colors.white))),
                OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: const BorderSide(color: Colors.white70)),
                    onPressed: () {},
                    icon: const Icon(Icons.camera_alt_outlined),
                    label: const Text('Track My Order')),
              ]),
            ),
            const SizedBox(height: 14),
            Container(
              decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.border)),
              child: Column(
                  children: items
                      .map((item) => Tooltip(
                            message: _tooltipForProfileItem(item),
                            child: ListTile(
                                leading: const Icon(Icons.chevron_right),
                                title: Text(item),
                                trailing: const Icon(Icons.chevron_right),
                                onTap: () => _openProfileMenuItem(item)),
                          ))
                      .toList()),
            ),
            const SizedBox(height: 18),
            Tooltip(
              message: 'Logout from your account',
              child: FilledButton(
                style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primaryDark,
                    minimumSize: const Size(double.infinity, 50)),
                onPressed: _signOut,
                child: const Text('Log Out'),
              ),
            ),
            const SizedBox(height: 12),
            TextButton(
                onPressed: () {}, child: const Text('Return & Refund Policy')),
          ]),
          )),
        );
      },
    );
  }

  String _tooltipForProfileItem(String item) {
    return switch (item) {
      'My Orders' => 'View your order history',
      'Wishlist' => 'View your wishlist',
      'Address Book' => 'Manage delivery address',
      'Payment Methods' => 'Manage payment methods',
      'Settings' => 'Open settings',
      'Help & Support' => 'Get help and support',
      'Messages' => 'View your messages',
      'Feedback' => 'Send feedback',
      _ => item,
    };
  }
}

class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader({required this.showBackButton});

  final bool showBackButton;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(
          width: 46,
          height: 46,
          child: showBackButton && Navigator.canPop(context)
              ? IconButton(
                  tooltip: 'Go back',
                  onPressed: () {
                    if (Navigator.canPop(context)) {
                      Navigator.pop(context);
                    } else {
                      Navigator.pushReplacementNamed(
                        context,
                        MainShell.routeName,
                      );
                    }
                  },
                  style: IconButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: AppColors.primaryDark,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(15),
                      side: const BorderSide(color: AppColors.border),
                    ),
                  ),
                  icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
                )
              : const SizedBox.shrink(),
        ),
        Expanded(
          child: Text(
            'My Profile',
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w900,
                ),
          ),
        ),
        const SizedBox(width: 46, height: 46),
      ],
    );
  }
}

class _ProfileBottomNavigation extends StatelessWidget {
  const _ProfileBottomNavigation();

  @override
  Widget build(BuildContext context) {
    return NavigationBarTheme(
      data: NavigationBarThemeData(
        backgroundColor: Colors.white,
        indicatorColor: AppColors.primary.withValues(alpha: 0.12),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => TextStyle(
            color: states.contains(WidgetState.selected)
                ? AppColors.primary
                : AppColors.text,
            fontWeight: FontWeight.w800,
            fontSize: 12,
          ),
        ),
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            color: states.contains(WidgetState.selected)
                ? AppColors.primary
                : AppColors.text,
            size: 28,
          ),
        ),
      ),
      child: NavigationBar(
        height: 74,
        selectedIndex: 3,
        onDestinationSelected: (index) => _openTab(context, index),
        destinations: const [
          NavigationDestination(
            icon: Tooltip(message: 'Go home', child: Icon(Icons.home_filled)),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Tooltip(
              message: 'Browse categories',
              child: Icon(Icons.grid_view_rounded),
            ),
            label: 'Categories',
          ),
          NavigationDestination(
            icon: Tooltip(
              message: 'View cart',
              child: Icon(Icons.shopping_cart_rounded),
            ),
            label: 'Cart',
          ),
          NavigationDestination(
            icon: Tooltip(
              message: 'View profile',
              child: Icon(Icons.person),
            ),
            label: 'Profile',
          ),
        ],
      ),
    );
  }

  void _openTab(BuildContext context, int index) {
    switch (index) {
      case 0:
        Navigator.pushReplacementNamed(context, MainShell.routeName);
        break;
      case 1:
        Navigator.pushReplacementNamed(context, ProductListingScreen.routeName);
        break;
      case 2:
        Navigator.pushReplacementNamed(context, CartScreen.routeName);
        break;
      case 3:
        break;
    }
  }
}

class _ProfileCropDialog extends StatefulWidget {
  const _ProfileCropDialog({
    required this.cropper,
    required this.initCropper,
    required this.crop,
    required this.rotate,
    required this.scale,
  });

  final Widget cropper;
  final VoidCallback initCropper;
  final Future<String?> Function() crop;
  final void Function(RotationAngle angle) rotate;
  final void Function(num scale) scale;

  @override
  State<_ProfileCropDialog> createState() => _ProfileCropDialogState();
}

class _ProfileCropDialogState extends State<_ProfileCropDialog> {
  double _zoom = 0;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.initCropper();
    });
  }

  Future<void> _saveCrop() async {
    if (_isSaving) return;
    setState(() => _isSaving = true);
    final result = await widget.crop();
    if (!mounted) return;
    Navigator.of(context).pop(result);
  }

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 560,
          maxHeight: screenHeight * 0.88,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 14, 10, 10),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Crop Profile Image',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w900,
                          ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Close',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Flexible(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: ColoredBox(
                    color: const Color(0xFFFFEEF6),
                    child: SizedBox.expand(child: widget.cropper),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Row(
                children: [
                  IconButton(
                    tooltip: 'Rotate left',
                    onPressed: () =>
                        widget.rotate(RotationAngle.counterClockwise90),
                    icon: const Icon(Icons.rotate_left_rounded),
                  ),
                  IconButton(
                    tooltip: 'Rotate right',
                    onPressed: () => widget.rotate(RotationAngle.clockwise90),
                    icon: const Icon(Icons.rotate_right_rounded),
                  ),
                  Expanded(
                    child: Slider(
                      value: _zoom,
                      min: -1,
                      max: 1,
                      divisions: 20,
                      onChanged: (value) {
                        setState(() => _zoom = value);
                        widget.scale(value);
                      },
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: EdgeInsets.only(
                left: 16,
                right: 16,
                bottom: MediaQuery.of(context).viewInsets.bottom + 12,
                top: 4,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _isSaving
                          ? null
                          : () => Navigator.of(context).pop(),
                      child: const Text('Cancel'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      onPressed: _isSaving ? null : _saveCrop,
                      child: _isSaving
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Text('Save'),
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

class _ProfileAvatar extends StatelessWidget {
  const _ProfileAvatar({
    required this.imageUrl,
    required this.updatedAt,
    required this.isUploading,
    required this.onTap,
  });

  final String imageUrl;
  final Timestamp? updatedAt;
  final bool isUploading;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final displayImageUrl = _versionedImageUrl(imageUrl, updatedAt);

    return Tooltip(
      message: 'Change profile photo',
      child: Material(
        color: Colors.transparent,
        shape: const CircleBorder(),
        clipBehavior: Clip.none,
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              width: 74,
              height: 74,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.softPink,
                border: Border.all(color: Colors.white, width: 3),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.12),
                    blurRadius: 18,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              clipBehavior: Clip.antiAlias,
              child: displayImageUrl.isNotEmpty
                  ? CircleAvatar(
                      key: ValueKey(displayImageUrl),
                      radius: 37,
                      backgroundColor: AppColors.softPink,
                      backgroundImage: NetworkImage(displayImageUrl),
                      onBackgroundImageError: (_, __) {
                        debugPrint('Profile image failed to load.');
                      },
                    )
                  : const CircleAvatar(
                      radius: 37,
                      backgroundColor: AppColors.softPink,
                      child: Icon(
                        Icons.person,
                        size: 38,
                        color: AppColors.primaryDark,
                      ),
                    ),
            ),
            if (isUploading)
              const Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Color(0x66FFFFFF),
                  ),
                  child: Center(
                    child: SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  ),
                ),
              ),
            Positioned(
              right: -2,
              bottom: -2,
              child: Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2),
                ),
                child: const Icon(
                  Icons.camera_alt_rounded,
                  color: Colors.white,
                  size: 15,
                ),
              ),
            ),
          ],
          ),
        ),
      ),
    );
  }

  String _versionedImageUrl(String url, Timestamp? timestamp) {
    final trimmed = url.trim();
    if (trimmed.isEmpty) return '';
    final version = timestamp?.millisecondsSinceEpoch;
    if (version == null) return trimmed;
    final separator = trimmed.contains('?') ? '&' : '?';
    return '$trimmed${separator}v=$version';
  }
}

class _ProfileImageAction {
  const _ProfileImageAction._({this.source, this.remove = false});

  const _ProfileImageAction.camera()
      : this._(source: ImageSource.camera);

  const _ProfileImageAction.gallery()
      : this._(source: ImageSource.gallery);

  const _ProfileImageAction.remove() : this._(remove: true);

  final ImageSource? source;
  final bool remove;
}

class _ProfileTextField extends StatelessWidget {
  const _ProfileTextField({
    required this.controller,
    required this.label,
    required this.icon,
    required this.enabled,
    this.keyboardType,
    this.maxLines = 1,
  });

  final TextEditingController controller;
  final String label;
  final IconData icon;
  final bool enabled;
  final TextInputType? keyboardType;
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      enabled: enabled,
      keyboardType: keyboardType,
      maxLines: maxLines,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon),
        filled: true,
        fillColor: enabled ? Colors.white : const Color(0xFFFFF7FB),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        disabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.border),
        ),
      ),
    );
  }
}
