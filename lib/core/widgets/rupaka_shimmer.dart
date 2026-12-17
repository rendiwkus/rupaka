import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

/// Shimmer loading terpusat (1250ms linear gradient sweep) yang otomatis adaptif
/// terhadap Light/Dark Mode dan menghormati `MediaQuery.disableAnimationsOf(context)`.
class RupakaShimmer extends StatefulWidget {
  const RupakaShimmer({
    super.key,
    required this.child,
  });

  final Widget child;

  @override
  State<RupakaShimmer> createState() => _RupakaShimmerState();
}

class _RupakaShimmerState extends State<RupakaShimmer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1250),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      if (_controller.isAnimating) _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.rupakaColors;
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    if (disableAnimations) {
      return widget.child;
    }

    return AnimatedBuilder(
      animation: _controller,
      child: widget.child,
      builder: (context, child) {
        final slide = (_controller.value * 2.4) - 1.2;
        return ShaderMask(
          blendMode: BlendMode.srcATop,
          shaderCallback: (bounds) {
            return LinearGradient(
              begin: Alignment(-1.0 + slide, -0.2),
              end: Alignment(1.0 + slide, 0.2),
              colors: [
                colors.shimmerBase,
                colors.shimmerHighlight,
                colors.shimmerBase,
              ],
              stops: const [0.15, 0.5, 0.85],
            ).createShader(bounds);
          },
          child: child,
        );
      },
    );
  }
}

/// Blok skeleton dasar untuk menyusun placeholder halaman.
class RupakaShimmerBox extends StatelessWidget {
  const RupakaShimmerBox({
    super.key,
    this.width = double.infinity,
    required this.height,
    this.radius = AppTheme.radiusChip,
  });

  final double width;
  final double height;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final colors = context.rupakaColors;
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: colors.shimmerBase,
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }
}

/// Skeleton grid 2 kolom untuk layar Explore (`ExploreScreen`).
class ExploreGridSkeleton extends StatelessWidget {
  const ExploreGridSkeleton({
    super.key,
    this.itemCount = 6,
    this.padding = const EdgeInsets.all(16),
  });

  final int itemCount;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final colors = context.rupakaColors;

    return RupakaShimmer(
      child: GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        padding: padding,
        itemCount: itemCount,
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: 0.72,
        ),
        itemBuilder: (context, _) {
          return Container(
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: BorderRadius.circular(AppTheme.radiusCard),
              border: Border.all(color: colors.border),
            ),
            clipBehavior: Clip.antiAlias,
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AspectRatio(
                  aspectRatio: 4 / 3,
                  child: RupakaShimmerBox(height: 120, radius: 0),
                ),
                Padding(
                  padding: EdgeInsets.all(10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      RupakaShimmerBox(width: 68, height: 18),
                      SizedBox(height: 8),
                      RupakaShimmerBox(height: 14),
                      SizedBox(height: 6),
                      RupakaShimmerBox(width: 96, height: 12),
                      SizedBox(height: 10),
                      RupakaShimmerBox(width: 82, height: 15),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// Skeleton layar Detail Karya (`ArtworkDetailScreen`).
class DetailSkeleton extends StatelessWidget {
  const DetailSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.rupakaColors;

    return RupakaShimmer(
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const AspectRatio(
            aspectRatio: 4 / 3,
            child: RupakaShimmerBox(height: 240, radius: AppTheme.radiusCard),
          ),
          const SizedBox(height: 16),
          const RupakaShimmerBox(width: 96, height: 22),
          const SizedBox(height: 10),
          const RupakaShimmerBox(height: 22),
          const SizedBox(height: 8),
          const RupakaShimmerBox(width: 140, height: 20),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: BorderRadius.circular(AppTheme.radiusCard),
              border: Border.all(color: colors.border),
            ),
            child: const Row(
              children: [
                RupakaShimmerBox(width: 44, height: 44, radius: 22),
                SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      RupakaShimmerBox(width: 130, height: 14),
                      SizedBox(height: 6),
                      RupakaShimmerBox(width: 90, height: 12),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const RupakaShimmerBox(height: 14),
          const SizedBox(height: 8),
          const RupakaShimmerBox(height: 14),
          const SizedBox(height: 8),
          const RupakaShimmerBox(width: 210, height: 14),
        ],
      ),
    );
  }
}

/// Skeleton daftar baris untuk Pesanan Masuk, Koleksi Saya, dan Karyaku.
class OrderListSkeleton extends StatelessWidget {
  const OrderListSkeleton({
    super.key,
    this.itemCount = 4,
    this.padding = const EdgeInsets.all(16),
  });

  final int itemCount;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final colors = context.rupakaColors;

    return RupakaShimmer(
      child: ListView.separated(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        padding: padding,
        itemCount: itemCount,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (context, _) {
          return Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: BorderRadius.circular(AppTheme.radiusCard),
              border: Border.all(color: colors.border),
            ),
            child: const Row(
              children: [
                RupakaShimmerBox(
                  width: 64,
                  height: 64,
                  radius: AppTheme.radiusChip,
                ),
                SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      RupakaShimmerBox(height: 15),
                      SizedBox(height: 8),
                      RupakaShimmerBox(width: 140, height: 12),
                      SizedBox(height: 8),
                      RupakaShimmerBox(width: 88, height: 14),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
