import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../core/theme/app_theme.dart';
import '../core/utils/responsive.dart';
import '../models/user_profile.dart';
import '../providers/account_state.dart';

class ProfilesScreen extends StatefulWidget {
  final void Function(UserProfile profile)? onProfileSelected;
  final bool showAppBar;

  const ProfilesScreen({
    super.key,
    this.onProfileSelected,
    this.showAppBar = true,
  });

  @override
  State<ProfilesScreen> createState() => _ProfilesScreenState();
}

class _ProfilesScreenState extends State<ProfilesScreen> {
  bool _editMode = false;

  Future<void> _onTapProfile(UserProfile profile) async {
    if (_editMode) {
      await _showProfileSheet(existing: profile);
      return;
    }

    final account = context.read<AccountState>();
    if (profile.hasPin) {
      final ok = await _showPinDialog(profile);
      if (!ok || !mounted) return;
    }

    await account.selectProfile(profile.id);
    if (!mounted) return;

    if (widget.onProfileSelected != null) {
      widget.onProfileSelected!(profile);
    } else if (Navigator.canPop(context)) {
      Navigator.pop(context, profile);
    }
  }

  Future<bool> _showPinDialog(UserProfile profile) async {
    final controller = TextEditingController();
    String? error;

    final result = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (dialogCtx, setDialogState) => AlertDialog(
          backgroundColor: AppTheme.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          title: Row(
            children: [
              const Icon(Icons.lock_rounded, color: AppTheme.primaryRed),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Code PIN — ${profile.name}',
                  style: const TextStyle(fontSize: 18),
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Saisissez le code PIN à 4 chiffres pour accéder à ce profil.',
                style: TextStyle(color: AppTheme.textSecondary, fontSize: 13),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: controller,
                autofocus: true,
                obscureText: true,
                keyboardType: TextInputType.number,
                maxLength: 4,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 22,
                  letterSpacing: 12,
                  fontWeight: FontWeight.bold,
                ),
                decoration: InputDecoration(
                  hintText: '••••',
                  errorText: error,
                  counterText: '',
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogCtx, false),
              child: const Text('Annuler'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: AppTheme.primaryRed,
              ),
              onPressed: () {
                final valid = context
                    .read<AccountState>()
                    .verifyPin(profile, controller.text);
                if (valid) {
                  Navigator.pop(dialogCtx, true);
                } else {
                  setDialogState(() => error = 'Code PIN incorrect.');
                }
              },
              child: const Text('Valider'),
            ),
          ],
        ),
      ),
    );

    controller.dispose();
    return result ?? false;
  }

  Future<void> _showProfileSheet({UserProfile? existing}) async {
    final account = context.read<AccountState>();
    final nameController = TextEditingController(text: existing?.name ?? '');
    final pinController = TextEditingController(text: existing?.pinCode ?? '');

    int selectedColor =
        existing?.avatarColorValue ?? UserProfile.availableColorValues.first;
    int selectedIconCode =
        existing?.avatarIconCode ?? UserProfile.availableIcons.first.codePoint;
    bool isKids = existing?.isKids ?? false;
    String maturityRating = existing?.maturityRating ?? '18+';
    bool usePin = existing?.hasPin ?? false;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) => StatefulBuilder(
        builder: (sheetCtx, setSheetState) {
          final bottomInset = MediaQuery.of(sheetCtx).viewInsets.bottom;
          return Padding(
            padding: EdgeInsets.fromLTRB(20, 16, 20, 20 + bottomInset),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: AppTheme.divider,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Text(
                        existing == null
                            ? 'Nouveau profil'
                            : 'Modifier le profil',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const Spacer(),
                      if (existing != null && account.profiles.length > 1)
                        IconButton(
                          tooltip: 'Supprimer le profil',
                          icon: const Icon(
                            Icons.delete_outline_rounded,
                            color: AppTheme.primaryRed,
                          ),
                          onPressed: () async {
                            await account.deleteProfile(existing.id);
                            if (sheetCtx.mounted) Navigator.pop(sheetCtx);
                          },
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  // Preview avatar
                  Center(
                    child: Container(
                      width: 78,
                      height: 78,
                      decoration: BoxDecoration(
                        color: Color(selectedColor),
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Icon(
                        UserProfile.iconFromCode(selectedIconCode),
                        color: Colors.white,
                        size: 40,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: nameController,
                    decoration: const InputDecoration(
                      labelText: 'Nom du profil',
                      hintText: 'Ex : Alex, Famille...',
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Couleur de l’avatar',
                    style: TextStyle(
                      color: AppTheme.textSecondary,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: UserProfile.availableColorValues.map((val) {
                      final active = val == selectedColor;
                      return GestureDetector(
                        onTap: () => setSheetState(() => selectedColor = val),
                        child: Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: Color(val),
                            shape: BoxShape.circle,
                            border: active
                                ? Border.all(color: Colors.white, width: 2.5)
                                : null,
                          ),
                          child: active
                              ? const Icon(
                                  Icons.check_rounded,
                                  color: Colors.white,
                                  size: 18,
                                )
                              : null,
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Icône',
                    style: TextStyle(
                      color: AppTheme.textSecondary,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: UserProfile.availableIcons.map((icon) {
                      final active = icon.codePoint == selectedIconCode;
                      return GestureDetector(
                        onTap: () => setSheetState(
                          () => selectedIconCode = icon.codePoint,
                        ),
                        child: Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: active
                                ? AppTheme.primaryRed
                                : AppTheme.surfaceElevated,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(icon, color: Colors.white, size: 22),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 14),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Profil Enfants'),
                    subtitle: const Text(
                      'Contenus adaptés aux plus jeunes (7+)',
                      style: TextStyle(
                        color: AppTheme.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                    value: isKids,
                    activeThumbColor: AppTheme.primaryRed,
                    onChanged: (v) => setSheetState(() {
                      isKids = v;
                      if (v) maturityRating = '7+';
                    }),
                  ),
                  const SizedBox(height: 6),
                  DropdownButtonFormField<String>(
                    initialValue: maturityRating,
                    dropdownColor: AppTheme.surfaceElevated,
                    decoration: const InputDecoration(
                      labelText: 'Classification maximale',
                    ),
                    items: UserProfile.maturityRatings
                        .map(
                          (r) => DropdownMenuItem(value: r, child: Text(r)),
                        )
                        .toList(),
                    onChanged: isKids
                        ? null
                        : (v) {
                            if (v != null) {
                              setSheetState(() => maturityRating = v);
                            }
                          },
                  ),
                  const SizedBox(height: 8),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Verrouiller par code PIN'),
                    subtitle: const Text(
                      'Code à 4 chiffres requis à l’ouverture',
                      style: TextStyle(
                        color: AppTheme.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                    value: usePin,
                    activeThumbColor: AppTheme.primaryRed,
                    onChanged: (v) => setSheetState(() => usePin = v),
                  ),
                  if (usePin) ...[
                    TextField(
                      controller: pinController,
                      obscureText: true,
                      keyboardType: TextInputType.number,
                      maxLength: 4,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: const InputDecoration(
                        labelText: 'Code PIN (4 chiffres)',
                        counterText: '',
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 48,
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: AppTheme.primaryRed,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: () async {
                        final rawName = nameController.text.trim();
                        if (rawName.isEmpty) return;

                        final pin = (usePin && pinController.text.length == 4)
                            ? pinController.text
                            : null;

                        if (existing == null) {
                          await account.addProfile(
                            name: rawName,
                            avatarColorValue: selectedColor,
                            avatarIconCode: selectedIconCode,
                            isKids: isKids,
                            maturityRating: maturityRating,
                            pinCode: pin,
                          );
                        } else {
                          await account.updateProfile(
                            existing.copyWith(
                              name: rawName,
                              avatarColorValue: selectedColor,
                              avatarIconCode: selectedIconCode,
                              isKids: isKids,
                              maturityRating: isKids ? '7+' : maturityRating,
                              pinCode: pin,
                              clearPin: !usePin || pin == null,
                            ),
                          );
                        }
                        if (sheetCtx.mounted) Navigator.pop(sheetCtx);
                      },
                      child: Text(
                        existing == null ? 'Créer le profil' : 'Enregistrer',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );

    nameController.dispose();
    pinController.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final account = context.watch<AccountState>();
    final profiles = account.profiles;
    final activeId = account.activeProfile.id;
    final isMobile = Responsive.isMobile(context);
    final crossAxisCount = isMobile
        ? 2
        : (Responsive.isTablet(context) ? 3 : 4);

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: widget.showAppBar
          ? AppBar(
              title: const Text('Profils'),
              actions: [
                TextButton.icon(
                  onPressed: () => setState(() => _editMode = !_editMode),
                  icon: Icon(
                    _editMode ? Icons.check_rounded : Icons.edit_outlined,
                    size: 18,
                    color: AppTheme.textPrimary,
                  ),
                  label: Text(
                    _editMode ? 'Terminer' : 'Gérer',
                    style: const TextStyle(color: AppTheme.textPrimary),
                  ),
                ),
                const SizedBox(width: 8),
              ],
            )
          : null,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 820),
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: Responsive.horizontalPadding(context),
                vertical: 20,
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    _editMode ? 'Gérer les profils' : 'Qui regarde ?',
                    style: Theme.of(context).textTheme.headlineMedium,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _editMode
                        ? 'Touchez un profil pour modifier son avatar, son mode Enfants ou son code PIN.'
                        : 'Sélectionnez un profil pour personnaliser vos recommandations.',
                    style: const TextStyle(
                      color: AppTheme.textSecondary,
                      fontSize: 13,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 28),
                  Flexible(
                    child: GridView.builder(
                      shrinkWrap: true,
                      itemCount:
                          profiles.length + (profiles.length < 5 ? 1 : 0),
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: crossAxisCount,
                        crossAxisSpacing: 18,
                        mainAxisSpacing: 20,
                        childAspectRatio: 0.85,
                      ),
                      itemBuilder: (context, index) {
                        if (index == profiles.length) {
                          return _AddProfileTile(
                            onTap: () => _showProfileSheet(),
                          );
                        }
                        final profile = profiles[index];
                        return _ProfileTile(
                          profile: profile,
                          isActive: profile.id == activeId,
                          editMode: _editMode,
                          onTap: () => _onTapProfile(profile),
                        );
                      },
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

class _ProfileTile extends StatelessWidget {
  final UserProfile profile;
  final bool isActive;
  final bool editMode;
  final VoidCallback onTap;

  const _ProfileTile({
    required this.profile,
    required this.isActive,
    required this.editMode,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Stack(
            alignment: Alignment.center,
            children: [
              Container(
                width: 96,
                height: 96,
                decoration: BoxDecoration(
                  color: profile.avatarColor,
                  borderRadius: BorderRadius.circular(20),
                  border: isActive && !editMode
                      ? Border.all(color: Colors.white, width: 2.5)
                      : null,
                ),
                child: Icon(
                  profile.avatarIcon,
                  color: Colors.white,
                  size: 46,
                ),
              ),
              if (editMode)
                Container(
                  width: 96,
                  height: 96,
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.5),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Icon(
                    Icons.edit_rounded,
                    color: Colors.white,
                    size: 32,
                  ),
                ),
              if (profile.hasPin && !editMode)
                Positioned(
                  right: 6,
                  bottom: 6,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.7),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.lock_rounded,
                      color: Colors.white,
                      size: 14,
                    ),
                  ),
                ),
              if (profile.isKids)
                Positioned(
                  left: 6,
                  top: 6,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.65),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Text(
                      'KIDS',
                      style: TextStyle(
                        color: AppTheme.gold,
                        fontSize: 9,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            profile.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: isActive ? AppTheme.textPrimary : AppTheme.textSecondary,
              fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }
}

class _AddProfileTile extends StatelessWidget {
  final VoidCallback onTap;

  const _AddProfileTile({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 96,
            height: 96,
            decoration: BoxDecoration(
              color: AppTheme.surfaceElevated,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppTheme.divider, width: 1.5),
            ),
            child: const Icon(
              Icons.add_rounded,
              color: AppTheme.textSecondary,
              size: 42,
            ),
          ),
          const SizedBox(height: 10),
          const Text(
            'Ajouter',
            style: TextStyle(
              color: AppTheme.textSecondary,
              fontWeight: FontWeight.w500,
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }
}
