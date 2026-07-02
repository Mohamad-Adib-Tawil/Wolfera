import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:wolfera/core/config/routing/router.dart';
import 'package:wolfera/core/config/theme/colors_app.dart';
import 'package:wolfera/core/responsive/breakpoints.dart';
import 'package:wolfera/core/utils/extensions/build_context.dart';
import 'package:wolfera/core/utils/responsive_padding.dart';
import 'package:wolfera/features/app/presentation/widgets/animated_dialog.dart';
import 'package:wolfera/features/app/presentation/widgets/app_elvated_button.dart';
import 'package:wolfera/features/app/presentation/widgets/app_svg_picture.dart';
import 'package:wolfera/features/app/presentation/widgets/app_text.dart';
import 'package:wolfera/features/app/presentation/widgets/app_text_button.dart';
import 'package:wolfera/features/app/presentation/widgets/custom_navigation_bar.dart';
import 'package:wolfera/generated/assets.dart';
import 'package:wolfera/generated/locale_keys.g.dart';
import 'package:wolfera/services/supabase_service.dart';

import '../widgets/app_scaffold.dart';

class BasePage extends StatefulWidget {
  const BasePage({
    super.key,
    required this.child,
  });

  final StatefulNavigationShell child;

  static final GlobalKey<ScaffoldState> _scaffoldKey =
      GlobalKey<ScaffoldState>();

  static GlobalKey<ScaffoldState> get scaffoldKey => _scaffoldKey;

  static void openEndDrawer() => _scaffoldKey.currentState!.openEndDrawer();

  @override
  State<BasePage> createState() => _BasePageState();
}

class _BasePageState extends State<BasePage> {
  static bool _didAnimateBottomOnce = false;
  late final bool _shouldAnimateBottom;
  bool _isAdmin = false;

  @override
  void initState() {
    _shouldAnimateBottom = !_didAnimateBottomOnce;
    _didAnimateBottomOnce = true;
    _loadAdminState();
    super.initState();
  }

  Future<void> _loadAdminState() async {
    final isAdmin = await SupabaseService.isCurrentUserAdmin();
    if (mounted) setState(() => _isAdmin = isAdmin);
  }

  @override
  Widget build(BuildContext context) {
    final isDesktop = context.isDesktop;

    return PopScope(
      onPopInvokedWithResult: (didPop, result) {
        if (widget.child.currentIndex != 0) {
          widget.child.goBranch(0);
        } else {
          _showExitDialog(context);
        }
      },
      canPop: false,
      child: isDesktop
          ? _buildDesktopLayout(context)
          : _buildMobileLayout(context),
    );
  }

  // ── Mobile layout (unchanged) ─────────────────────────────────────
  Widget _buildMobileLayout(BuildContext context) {
    return AppScaffold(
      backgroundColor: AppColors.blackLight,
      scaffoldKey: BasePage._scaffoldKey,
      body: Stack(children: [
        Padding(
          padding: HWEdgeInsets.only(bottom: 68),
          child: widget.child,
        ),
        Positioned(
          bottom: 0,
          left: 0,
          right: 0,
          child: SafeArea(
            top: false,
            left: false,
            right: false,
            bottom: true,
            child: _AnimatedBottomOnce(
              animate: _shouldAnimateBottom,
              child: CustomNavigationBar(child: widget.child),
            ),
          ),
        ),
      ]),
      resizeToAvoidBottomInset: false,
    );
  }

  // ── Desktop/Web layout: side NavigationRail ───────────────────────
  Widget _buildDesktopLayout(BuildContext context) {
    return AppScaffold(
      backgroundColor: AppColors.blackLight,
      scaffoldKey: BasePage._scaffoldKey,
      body: Row(
        children: [
          _DesktopRail(
            shell: widget.child,
            isAdmin: _isAdmin,
          ),
          const VerticalDivider(thickness: 1, width: 1),
          Expanded(child: widget.child),
        ],
      ),
      resizeToAvoidBottomInset: false,
    );
  }

  void _showExitDialog(BuildContext context) {
    AnimatedDialog.show(
      context,
      barrierDismissible: true,
      barrierLabel: 'ExitDialog',
      child: Padding(
        padding: HWEdgeInsets.all(20.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            10.verticalSpace,
            Center(child: AppSvgPicture(Assets.svgLogout, height: 50.r)),
            25.verticalSpace,
            AppText(
              LocaleKeys.doYouWantLeave,
              style: context.textTheme.titleMedium,
            ),
            15.verticalSpace,
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                AppTextButton(
                  text: LocaleKeys.noIdoNotWant,
                  onPressed: () => GRouter.router.pop(),
                ),
                AppTextButton(
                  text: LocaleKeys.yesAmSure,
                  appButtonStyle: AppButtonStyle.secondary,
                  onPressed: () {
                    GRouter.router.pop();
                    SystemNavigator.pop();
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ── Desktop Navigation Rail ──────────────────────────────────────────
class _DesktopRail extends StatefulWidget {
  const _DesktopRail({required this.shell, required this.isAdmin});
  final StatefulNavigationShell shell;
  final bool isAdmin;

  @override
  State<_DesktopRail> createState() => _DesktopRailState();
}

class _DesktopRailState extends State<_DesktopRail> {
  @override
  Widget build(BuildContext context) {
    final items = _buildItems(context);
    final currentIndex = widget.shell.currentIndex;

    return NavigationRail(
      backgroundColor: AppColors.blackLight,
      selectedIndex: currentIndex.clamp(0, items.length - 1),
      onDestinationSelected: (index) {
        widget.shell.goBranch(index);
      },
      extended: context.screenWidth > 1200,
      minWidth: 72,
      minExtendedWidth: 180,
      leading: Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: SvgPicture.asset(
          Assets.svgNavHome,
          width: 28,
          height: 28,
          colorFilter: const ColorFilter.mode(AppColors.orange, BlendMode.srcIn),
        ),
      ),
      selectedIconTheme: const IconThemeData(color: AppColors.orange),
      unselectedIconTheme:
          IconThemeData(color: AppColors.white.withValues(alpha: 0.5)),
      selectedLabelTextStyle:
          TextStyle(color: AppColors.orange, fontSize: 12.sp),
      unselectedLabelTextStyle: TextStyle(
          color: AppColors.white.withValues(alpha: 0.5), fontSize: 12.sp),
      destinations: items,
    );
  }

  List<NavigationRailDestination> _buildItems(BuildContext context) {
    final base = <NavigationRailDestination>[
      _dest(Assets.svgNavHome, LocaleKeys.home.tr()),
      _dest(Assets.svgNavSearch, LocaleKeys.search.tr()),
      _dest('assets/svg/nav_my_cars.svg', 'nav_my_cars_short'.tr()),
      _dest('assets/svg/nav_store.svg', 'car_stores'.tr()),
      _dest(Assets.svgNavFavorite, 'nav_favorite_short'.tr()),
      _dest(Assets.svgNavChat, LocaleKeys.chat.tr()),
    ];
    if (widget.isAdmin) {
      base.add(_dest('assets/svg/check-circle.svg', 'car_approval_nav'.tr()));
    }
    return base;
  }

  NavigationRailDestination _dest(String svgAsset, String label) {
    return NavigationRailDestination(
      icon: SvgPicture.asset(
        svgAsset,
        width: 22,
        height: 22,
        colorFilter: ColorFilter.mode(
            AppColors.white.withValues(alpha: 0.5), BlendMode.srcIn),
      ),
      selectedIcon: SvgPicture.asset(
        svgAsset,
        width: 22,
        height: 22,
        colorFilter:
            const ColorFilter.mode(AppColors.orange, BlendMode.srcIn),
      ),
      label: Text(label),
    );
  }
}

// ── Animated Bottom Bar (mobile only) ───────────────────────────────
class _AnimatedBottomOnce extends StatefulWidget {
  const _AnimatedBottomOnce({required this.child, required this.animate});
  final Widget child;
  final bool animate;

  @override
  State<_AnimatedBottomOnce> createState() => _AnimatedBottomOnceState();
}

class _AnimatedBottomOnceState extends State<_AnimatedBottomOnce> {
  bool _visible = false;

  @override
  void initState() {
    super.initState();
    if (widget.animate) {
      Future.delayed(const Duration(milliseconds: 30), () {
        if (mounted) setState(() => _visible = true);
      });
    } else {
      _visible = true;
    }
  }

  @override
  Widget build(BuildContext context) {
    const kDuration = Duration(milliseconds: 1000);
    return AnimatedOpacity(
      duration: kDuration,
      curve: Curves.easeOutCubic,
      opacity: _visible ? 1 : 0,
      child: AnimatedSlide(
        duration: kDuration,
        curve: Curves.easeOutCubic,
        offset: _visible ? Offset.zero : const Offset(0, 0.26),
        child: widget.child,
      ),
    );
  }
}
