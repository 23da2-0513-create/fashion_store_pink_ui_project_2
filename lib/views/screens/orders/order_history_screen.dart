import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_theme.dart';
import '../../../data/models/cart_item_model.dart';
import '../../../data/models/order_model.dart';
import '../../../viewmodels/shop_viewmodel.dart';
import '../../widgets/common/app_button.dart';
import '../home/main_shell.dart';

class OrderHistoryScreen extends StatelessWidget {
  static const String routeName = '/orderHistory';

  const OrderHistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final shopViewModel = context.watch<ShopViewModel>();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('My Orders')),
      body: StreamBuilder<List<OrderModel>>(
        stream: shopViewModel.orderHistoryStream(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            final error = snapshot.error;
            final message = error is FirebaseException
                ? 'Load orders failed: ${error.code} - ${error.message ?? 'Missing or insufficient permissions'}'
                : 'Load orders failed: $error';
            debugPrint(message);
            return Center(child: Text(message));
          }

          final orders = List<OrderModel>.from(snapshot.data ?? [])
            ..sort((a, b) {
              final aDate = a.createdAt;
              final bDate = b.createdAt;
              return bDate.compareTo(aDate);
            });

          if (orders.isEmpty) {
            return const _EmptyOrdersState();
          }

          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 900),
              child: ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
                itemCount: orders.length,
                separatorBuilder: (_, __) => const SizedBox(height: 14),
                itemBuilder: (context, index) {
                  return _OrderCard(order: orders[index]);
                },
              ),
            ),
          );
        },
      ),
    );
  }
}

class _EmptyOrdersState extends StatelessWidget {
  const _EmptyOrdersState();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 360),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 74,
                height: 74,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white,
                ),
                child: const Icon(
                  Icons.shopping_bag_outlined,
                  color: AppColors.primary,
                  size: 34,
                ),
              ),
              const SizedBox(height: 18),
              Text(
                'No orders yet',
                style: Theme.of(context).textTheme.titleLarge,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              AppButton(
                label: 'Start shopping',
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                onPressed: () {
                  Navigator.pushAndRemoveUntil(
                    context,
                    MaterialPageRoute(builder: (_) => const MainShell()),
                    (_) => false,
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OrderCard extends StatelessWidget {
  const _OrderCard({required this.order});

  final OrderModel order;

  @override
  Widget build(BuildContext context) {
    final dateText = _formatDate(order.createdAt);
    final orderIdShort = order.orderId.length > 8
        ? order.orderId.substring(order.orderId.length - 8)
        : order.orderId;
    final address = order.address.trim().isEmpty
        ? 'No address saved'
        : _shorten(order.address.trim(), 96);
    final name = order.deliveryName.trim().isNotEmpty
        ? order.deliveryName.trim()
        : order.customerName.trim();
    final canCancel = _canCancel(order.status);
    final isCancelling = context.watch<ShopViewModel>().isCancellingOrder;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.75)),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.08),
            blurRadius: 22,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Order #$orderIdShort',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 5),
                    Text(
                      dateText,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              _StatusChip(status: order.status),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _ThumbnailRow(items: order.items),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _InfoLine(
                      icon: Icons.person_outline,
                      text: name.isEmpty ? 'Customer' : name,
                    ),
                    const SizedBox(height: 7),
                    _InfoLine(
                      icon: Icons.phone_outlined,
                      text: order.phone.trim().isEmpty
                          ? 'No phone saved'
                          : order.phone.trim(),
                    ),
                    const SizedBox(height: 7),
                    _InfoLine(
                      icon: Icons.location_on_outlined,
                      text: address,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Divider(height: 1, color: AppColors.border),
          const SizedBox(height: 14),
          Wrap(
            spacing: 12,
            runSpacing: 10,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _Metric(
                label: 'Items',
                value: '${order.items.length}',
              ),
              _Metric(
                label: 'Payment',
                value: order.paymentMethod.isEmpty
                    ? 'Cash on Delivery'
                    : order.paymentMethod,
              ),
              _Metric(
                label: 'Total',
                value: 'Rs. ${order.total.toStringAsFixed(0)}',
                isStrong: true,
              ),
            ],
          ),
          if (canCancel) ...[
            const SizedBox(height: 14),
            Align(
              alignment: Alignment.centerRight,
              child: Tooltip(
                message: 'Cancel this order',
                child: OutlinedButton.icon(
                  onPressed: isCancelling
                      ? null
                      : () => _confirmCancelOrder(context, order.orderId),
                  icon: isCancelling
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.cancel_outlined, size: 18),
                  label: Text(isCancelling ? 'Cancelling...' : 'Cancel Order'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFFD32F2F),
                    side: const BorderSide(color: Color(0xFFFFC7C7)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  bool _canCancel(String status) {
    final normalized = status.toLowerCase();
    return normalized == 'pending' ||
        normalized == 'confirmed' ||
        normalized == 'processing';
  }

  Future<void> _confirmCancelOrder(
    BuildContext context,
    String orderId,
  ) async {
    final shouldCancel = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Cancel Order'),
          content:
              const Text('Are you sure you want to cancel this order?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('No'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFFD32F2F),
                foregroundColor: Colors.white,
              ),
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Yes, Cancel'),
            ),
          ],
        );
      },
    );

    if (shouldCancel != true || !context.mounted) return;

    try {
      await context.read<ShopViewModel>().cancelOrder(orderId);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Order cancelled successfully')),
      );
    } catch (error) {
      debugPrint('Cancel failed: $error');
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Cancel failed: $error')),
      );
    }
  }

  String _formatDate(DateTime? date) {
    if (date == null) return 'Date pending';
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    final year = date.year.toString();
    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');
    return '$day/$month/$year at $hour:$minute';
  }

  String _shorten(String value, int maxLength) {
    if (value.length <= maxLength) return value;
    return '${value.substring(0, maxLength - 3)}...';
  }
}

class _ThumbnailRow extends StatelessWidget {
  const _ThumbnailRow({required this.items});

  final List<CartItemModel> items;

  @override
  Widget build(BuildContext context) {
    final visibleItems = items.take(3).toList();
    if (visibleItems.isEmpty) {
      return const _ProductThumb(item: null);
    }

    return SizedBox(
      width: 62,
      height: 58,
      child: Stack(
        children: [
          for (var i = 0; i < visibleItems.length; i++)
            Positioned(
              left: i * 8,
              child: _ProductThumb(item: visibleItems[i]),
            ),
        ],
      ),
    );
  }
}

class _ProductThumb extends StatelessWidget {
  const _ProductThumb({required this.item});

  final CartItemModel? item;

  @override
  Widget build(BuildContext context) {
    final imageUrl = item?.product.image.trim() ?? '';
    final assetPath = item?.assetPath.trim() ?? '';
    final hasNetwork = imageUrl.startsWith('http://') ||
        imageUrl.startsWith('https://');
    final hasAsset = assetPath.isNotEmpty || imageUrl.isNotEmpty;

    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: AppColors.softPink.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white, width: 2),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: hasNetwork
            ? Image.network(
                imageUrl,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => const _ThumbFallback(),
              )
            : hasAsset
                ? Image.asset(
                    assetPath.isNotEmpty ? assetPath : imageUrl,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => const _ThumbFallback(),
                  )
                : const _ThumbFallback(),
      ),
    );
  }
}

class _ThumbFallback extends StatelessWidget {
  const _ThumbFallback();

  @override
  Widget build(BuildContext context) {
    return const ColoredBox(
      color: Color(0xFFFFF4F9),
      child: Icon(
        Icons.checkroom_outlined,
        size: 20,
        color: AppColors.primary,
      ),
    );
  }
}

class _InfoLine extends StatelessWidget {
  const _InfoLine({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 16, color: AppColors.muted),
        const SizedBox(width: 7),
        Expanded(
          child: Text(
            text,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppColors.text,
                  height: 1.25,
                ),
          ),
        ),
      ],
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric({
    required this.label,
    required this.value,
    this.isStrong = false,
  });

  final String label;
  final String value;
  final bool isStrong;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minWidth: 116),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 4),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  fontWeight: isStrong ? FontWeight.w800 : FontWeight.w700,
                  color: isStrong ? AppColors.primaryDark : AppColors.text,
                ),
          ),
        ],
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final colors = _colorsForStatus(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
      decoration: BoxDecoration(
        color: colors.background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        status.isEmpty ? 'Pending' : status,
        style: TextStyle(
          color: colors.foreground,
          fontSize: 12,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }

  _ChipColors _colorsForStatus(String status) {
    switch (status.toLowerCase()) {
      case 'confirmed':
        return const _ChipColors(Color(0xFFEAF2FF), Color(0xFF2367C7));
      case 'processing':
        return const _ChipColors(Color(0xFFF2E8FF), Color(0xFF7E3EC8));
      case 'delivered':
        return const _ChipColors(Color(0xFFEAF8EE), Color(0xFF1F8E43));
      case 'cancelled':
        return const _ChipColors(Color(0xFFFFECEC), Color(0xFFD32F2F));
      case 'pending':
      default:
        return const _ChipColors(Color(0xFFFFF4D8), Color(0xFFB46B00));
    }
  }
}

class _ChipColors {
  const _ChipColors(this.background, this.foreground);

  final Color background;
  final Color foreground;
}
