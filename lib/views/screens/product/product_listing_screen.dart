import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../viewmodels/shop_viewmodel.dart';
import '../../widgets/product/product_card.dart';

class ProductListingScreen extends StatelessWidget {
  static const routeName = '/listing';
  final bool fromShell;
  const ProductListingScreen({super.key, this.fromShell = false});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ShopViewModel>();
    return Scaffold(
      backgroundColor: const Color(0xFFFFEEF5),
      appBar: AppBar(
          automaticallyImplyLeading: !fromShell,
          title: const Text('Product Listing'),
          actions: [
            TextButton(onPressed: () {}, child: const Text('See All'))
          ]),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1200),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 14),
            child: Column(children: [
              Row(children: [
                Expanded(
                    child: TextField(
                        onChanged: vm.setSearchQuery,
                        decoration: const InputDecoration(
                            hintText: 'Search products...',
                            prefixIcon: Icon(Icons.search)))),
                const SizedBox(width: 8),
                const Icon(Icons.mic_none_rounded),
                const SizedBox(width: 8),
                const Icon(Icons.photo_camera_outlined),
              ]),
              const SizedBox(height: 10),
              SizedBox(
                height: 38,
                child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: vm.categories.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 8),
                    itemBuilder: (_, i) {
                      final c = vm.categories[i];
                      final selected = vm.selectedCategory == c.id;
                      return ChoiceChip(
                        label: Text(c.title),
                        selected: selected,
                        onSelected: (_) => vm.selectCategory(c.id),
                        selectedColor: AppColors.primary,
                        labelStyle: TextStyle(
                            color: selected ? Colors.white : Colors.black87,
                            fontWeight: FontWeight.w600),
                        side: BorderSide(
                            color: selected
                                ? AppColors.primary
                                : AppColors.border),
                        backgroundColor: Colors.white,
                      );
                    }),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: vm.isLoadingProducts
                    ? const Center(child: CircularProgressIndicator())
                    : vm.productsError != null
                        ? _EmptyProductsState(message: vm.productsError!)
                        : vm.filteredProducts.isEmpty
                            ? const _EmptyProductsState(
                                message: 'No products available')
                            : LayoutBuilder(
                                builder: (context, constraints) {
                                  final width = constraints.maxWidth;
                                  final crossAxisCount = width < 900 ? 2 : 4;
                                  final childAspectRatio =
                                      width < 900 ? 0.68 : 0.78;

                                  return GridView.builder(
                                    itemCount: vm.filteredProducts.length,
                                    gridDelegate:
                                        SliverGridDelegateWithFixedCrossAxisCount(
                                      crossAxisCount: crossAxisCount,
                                      crossAxisSpacing: 10,
                                      mainAxisSpacing: 12,
                                      childAspectRatio: childAspectRatio,
                                    ),
                                    itemBuilder: (_, i) => ProductCard(
                                      product: vm.filteredProducts[i],
                                    ),
                                  );
                                },
                              ),
              )
            ]),
          ),
        ),
      ),
    );
  }
}

class _EmptyProductsState extends StatelessWidget {
  const _EmptyProductsState({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) => Center(
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border)),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.inventory_2_outlined, color: AppColors.muted),
            const SizedBox(height: 8),
            const Text('No products found',
                style: TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            Text(message,
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.muted)),
          ]),
        ),
      );
}
