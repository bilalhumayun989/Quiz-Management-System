import 'package:flutter/material.dart';
import 'package:in_app_purchase/in_app_purchase.dart';

import '../theme/app_theme.dart';
import 'purchase_products.dart';
import 'purchase_service.dart';

class GoPremiumPage extends StatefulWidget {
  const GoPremiumPage({super.key});

  @override
  State<GoPremiumPage> createState() => _GoPremiumPageState();
}

class _GoPremiumPageState extends State<GoPremiumPage> {
  final PurchaseService _purchases = PurchaseService.instance;
  bool _handledPurchaseSuccess = false;

  @override
  void initState() {
    super.initState();
    _purchases.addListener(_onUpdate);
    _purchases.initialize();
  }

  void _onUpdate() {
    if (!mounted) return;
    setState(() {});
    final message = _purchases.message;
    if (!_handledPurchaseSuccess && message != null && message.contains('Premium is active')) {
      _handledPurchaseSuccess = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
        Navigator.of(context).maybePop();
      });
    }
  }

  @override
  void dispose() {
    _purchases.removeListener(_onUpdate);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: canvas,
        appBar: AppBar(title: const Text('Go Premium')),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(color: const Color(0xFFC5A3FF), border: Border.all(color: ink, width: 1.5), borderRadius: BorderRadius.circular(16)),
              child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Make every study day count', style: TextStyle(color: ink, fontSize: 20, fontWeight: FontWeight.w900)),
                SizedBox(height: 12),
                _Benefit(icon: Icons.bolt_rounded, text: '125 tokens refill every day (free plan: 50)'),
                _Benefit(icon: Icons.block_rounded, text: 'No banner ads'),
                _Benefit(icon: Icons.redeem_rounded, text: 'Keep earning 16 tokens from rewarded ads'),
                _Benefit(icon: Icons.sync_rounded, text: 'Premium follows your account across devices'),
              ]),
            ),
            const SizedBox(height: 16),
            if (_purchases.initialized && !_purchases.available)
              const Padding(padding: EdgeInsets.all(12), child: Text('Google Play billing is not available. Open this screen in the installed Play Store app on an Android device.')),
            if (!_purchases.initialized || (_purchases.products.isEmpty && _purchases.available))
              const Padding(padding: EdgeInsets.all(12), child: Center(child: CircularProgressIndicator())),
            for (final product in _sortedProducts(_purchases.products)) _ProductCard(product: product, busy: _purchases.busy, onBuy: () => _purchases.buy(product)),
            if (_purchases.message case final message?)
              Padding(padding: const EdgeInsets.symmetric(vertical: 8), child: Text(message, style: const TextStyle(color: ink))),
            OutlinedButton(onPressed: _purchases.busy ? null : _purchases.restore, child: const Text('Restore purchases')),
            if (_purchases.busy) const Padding(padding: EdgeInsets.only(top: 12), child: Center(child: CircularProgressIndicator())),
          ],
        ),
      );

  List<ProductDetails> _sortedProducts(List<ProductDetails> products) {
    const order = [PurchaseProducts.monthly, PurchaseProducts.yearly, PurchaseProducts.lifetime];
    products.sort((a, b) => order.indexOf(a.id).compareTo(order.indexOf(b.id)));
    return products;
  }
}

class _Benefit extends StatelessWidget {
  const _Benefit({required this.icon, required this.text});
  final IconData icon;
  final String text;
  @override
  Widget build(BuildContext context) => Padding(padding: const EdgeInsets.only(top: 7), child: Row(children: [Icon(icon, color: ink, size: 18), const SizedBox(width: 8), Expanded(child: Text(text, style: const TextStyle(color: ink, fontWeight: FontWeight.w600)))]));
}

class _ProductCard extends StatelessWidget {
  const _ProductCard({required this.product, required this.busy, required this.onBuy});
  final ProductDetails product;
  final bool busy;
  final VoidCallback onBuy;
  @override
  Widget build(BuildContext context) => Card(
        color: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: const BorderSide(color: ink, width: 1.2)),
        child: ListTile(
          title: Text(product.title, style: const TextStyle(color: ink, fontWeight: FontWeight.w800)),
          subtitle: Text(product.description.isEmpty ? product.id : product.description),
          trailing: FilledButton(onPressed: busy ? null : onBuy, child: Text(product.price)),
        ),
      );
}
