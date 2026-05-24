import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/models/cart_item_model.dart';
import '../../../viewmodels/shop_viewmodel.dart';
import '../../widgets/common/app_button.dart';
import '../../widgets/product/product_image.dart';
import '../orders/order_history_screen.dart';

class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  bool _isPlacingOrder = false;
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _deliveryNameController =
      TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _addressController = TextEditingController();

  @override
  void dispose() {
    _deliveryNameController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  Future<void> _placeOrder() async {
    if (_isPlacingOrder) return;
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() => _isPlacingOrder = true);
    try {
      await context.read<ShopViewModel>().placeOrder(
            deliveryName: _deliveryNameController.text,
            phone: _phoneController.text,
            address: _addressController.text,
            paymentMethod: 'Cash on Delivery',
          );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Order placed successfully')),
      );
      Navigator.pushReplacementNamed(context, OrderHistoryScreen.routeName);
    } on FirebaseException catch (error) {
      debugPrint('Place order failed: $error');
      if (!mounted) return;
      final message = error.code == 'permission-denied'
          ? 'Order failed: ${error.code} - Missing or insufficient permissions'
          : 'Order failed: ${error.message ?? error.code}';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message)),
      );
    } on StateError catch (error) {
      debugPrint('Place order failed: $error');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.message)),
      );
    } catch (error) {
      debugPrint('Place order failed: $error');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Order failed: $error')),
      );
    } finally {
      if (mounted) setState(() => _isPlacingOrder = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ShopViewModel>();
    final checkoutItems =
        vm.checkoutItems.isNotEmpty ? vm.checkoutItems : vm.selectedItems;
    final checkoutSubtotal =
        checkoutItems.fold(0.0, (sum, item) => sum + item.total);
    final checkoutDelivery = checkoutItems.isEmpty ? 0.0 : 150.0;
    final checkoutDiscount = checkoutSubtotal > 5000 ? 250.0 : 0.0;
    final checkoutTotal =
        checkoutSubtotal + checkoutDelivery - checkoutDiscount;

    return Scaffold(
      appBar: AppBar(title: const Text('Checkout')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 22),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Step 2 of 3 - Payment',
              style: Theme.of(context)
                  .textTheme
                  .bodyMedium
                  ?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 10),
          _CardSection(
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Delivery Details',
                      style: Theme.of(context)
                          .textTheme
                          .titleMedium
                          ?.copyWith(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _deliveryNameController,
                    decoration: const InputDecoration(
                      labelText: 'Delivery Name',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _phoneController,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                      labelText: 'Phone Number',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _addressController,
                    minLines: 2,
                    maxLines: 4,
                    decoration: const InputDecoration(
                      labelText: 'Delivery Address',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          _CardSection(
            child: _CheckoutItemsList(items: checkoutItems),
          ),
          const SizedBox(height: 10),
          _CardSection(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Text('Order Summary',
                    style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 12),
                _SummaryRow(
                    label: 'Items Total',
                    value: 'Rs.${checkoutSubtotal.toStringAsFixed(0)}'),
                _SummaryRow(
                    label: 'Shipping Charge',
                    value: 'Rs.${checkoutDelivery.toStringAsFixed(0)}'),
                _SummaryRow(
                    label: 'Discount',
                    value: '-Rs.${checkoutDiscount.toStringAsFixed(0)}',
                    valueColor: Colors.red),
                const Divider(),
                _SummaryRow(
                    label: 'Grand Total',
                    value: 'Rs.${checkoutTotal.toStringAsFixed(0)}'),
              ])),
          const SizedBox(height: 10),
          const _CardSection(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Text('Delivery Instructions',
                    style: TextStyle(fontWeight: FontWeight.w700)),
                SizedBox(height: 8),
                TextField(
                    decoration:
                        InputDecoration(hintText: 'Add note for courier')),
              ])),
          const SizedBox(height: 14),
          Text('Payment Method',
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 10),
          const Row(children: [
            _PaymentBadge(label: 'VISA'),
            SizedBox(width: 8),
            _PaymentBadge(label: 'Mastercard'),
            SizedBox(width: 8),
            _PaymentBadge(label: 'G Pay'),
            SizedBox(width: 8),
            _PaymentBadge(label: 'UPI')
          ]),
          const SizedBox(height: 26),
          Tooltip(
            message: 'Place your order',
            child: AppButton(
                label: _isPlacingOrder ? 'Placing Order...' : 'Place Order',
                onPressed: _placeOrder,
                backgroundColor: AppColors.orange,
                foregroundColor: Colors.white),
          ),
          const SizedBox(height: 14),
          const Center(
              child: Text(
                  'Secure Payment   |   SSL Protected   |   Verified Seller',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 11, color: AppColors.muted))),
        ]),
      ),
    );
  }
}

class _CardSection extends StatelessWidget {
  final Widget child;
  const _CardSection({required this.child});
  @override
  Widget build(BuildContext context) => Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border)),
      child: child);
}

class _SummaryRow extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;
  const _SummaryRow(
      {required this.label, required this.value, this.valueColor});
  @override
  Widget build(BuildContext context) => Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(children: [
        Expanded(child: Text(label)),
        Text(value,
            style: TextStyle(fontWeight: FontWeight.w700, color: valueColor))
      ]));
}

class _CheckoutItemsList extends StatelessWidget {
  const _CheckoutItemsList({required this.items});

  final List<CartItemModel> items;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Selected Items',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 12),
        if (items.isEmpty)
          const Text(
            'No products selected',
            style: TextStyle(color: AppColors.muted),
          )
        else
          ...items.map(
            (item) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _CheckoutItemRow(item: item),
            ),
          ),
      ],
    );
  }
}

class _CheckoutItemRow extends StatelessWidget {
  const _CheckoutItemRow({required this.item});

  final CartItemModel item;

  @override
  Widget build(BuildContext context) {
    final productImage = item.product.image.trim();
    final isNetworkImage =
        productImage.startsWith('http://') || productImage.startsWith('https://');
    final assetPath = item.assetPath.isNotEmpty
        ? item.assetPath
        : item.product.assetPath.isNotEmpty
            ? item.product.assetPath
            : isNetworkImage
                ? ''
                : productImage;

    return Row(
      children: [
        Container(
          width: 48,
          height: 48,
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: const Color(0xFFFFEEF6),
            borderRadius: BorderRadius.circular(12),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(9),
            child: ProductImage(
              imageUrl: isNetworkImage ? productImage : '',
              assetPath: assetPath,
              fit: BoxFit.contain,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                item.product.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 3),
              Text(
                'Qty ${item.quantity}',
                style: const TextStyle(
                  color: AppColors.muted,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
        Text(
          'Rs.${item.total.toStringAsFixed(0)}',
          style: const TextStyle(
            color: AppColors.primaryDark,
            fontWeight: FontWeight.w900,
          ),
        ),
      ],
    );
  }
}

class _PaymentBadge extends StatelessWidget {
  final String label;
  const _PaymentBadge({required this.label});
  @override
  Widget build(BuildContext context) => Expanded(
      child: Container(
          height: 34,
          alignment: Alignment.center,
          decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppColors.border)),
          child: Text(label,
              style:
                  const TextStyle(fontSize: 12, fontWeight: FontWeight.w700))));
}
