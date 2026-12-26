import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/format.dart';
import '../../core/app_localizations.dart';
import '../../core/validators.dart';
import '../../shared/app_routes.dart';
import '../cart/cart_cubit.dart';
import 'confirmation_page.dart';
import 'orders_cubit.dart';

class CheckoutPage extends StatefulWidget {
  const CheckoutPage({super.key});

  @override
  State<CheckoutPage> createState() => _CheckoutPageState();
}

class _CheckoutPageState extends State<CheckoutPage> {
  final _formKey = GlobalKey<FormState>();
  final _city = TextEditingController();
  final _line = TextEditingController();
  final _phone = TextEditingController();
  String _payment = 'cod';
  bool _busy = false;

  bool get _onlinePaymentSelected => _payment != 'cod';

  @override
  void dispose() {
    _city.dispose();
    _line.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final cart = context.read<CartCubit>();
    final orders = context.read<OrdersCubit>();
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);

    setState(() => _busy = true);
    final result = await orders.placeOrder(
      items: cart.state.items,
      city: _city.text.trim(),
      addressLine: _line.text.trim(),
      phone: _phone.text.trim(),
      paymentMethod: _payment,
    );
    if (!mounted) return;
    setState(() => _busy = false);

    if (result.orderId == null) {
      // Échec (stock, réseau...) : on garde le panier tel quel.
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(result.error ?? 'Erreur')));
      return;
    }

    await cart.clear();
    navigator.pushReplacement(
      appRoute(cart, orders, ConfirmationPage(orderId: result.orderId!)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cart = context.watch<CartCubit>().state;

    return Scaffold(
      appBar: AppBar(title: Text(tr(context, 'Commande'))),
      body: AbsorbPointer(
        absorbing: _busy,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(tr(context, 'Récapitulatif'), style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            for (final item in cart.items)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${item.qty} × ${item.title}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Text(formatPrice(item.lineTotal)),
                  ],
                ),
              ),
            const Divider(height: 24),
            Row(
              children: [
                Text(tr(context, 'Total'), style: theme.textTheme.titleMedium),
                const Spacer(),
                Text(
                  formatPrice(cart.subtotal),
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: theme.colorScheme.primary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            Text(tr(context, 'Livraison'), style: theme.textTheme.titleMedium),
            const SizedBox(height: 12),
            Form(
              key: _formKey,
              child: Column(
                children: [
                  TextFormField(
                    controller: _city,
                    textInputAction: TextInputAction.next,
                    decoration: InputDecoration(
                      labelText: tr(context, 'Ville'),
                      border: OutlineInputBorder(),
                    ),
                    validator: (v) => Validators.notEmpty(v, 'Ville'),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _line,
                    textInputAction: TextInputAction.next,
                    decoration: InputDecoration(
                      labelText: tr(context, 'Adresse (rue, numéro, quartier)'),
                      border: OutlineInputBorder(),
                    ),
                    validator: (v) => Validators.notEmpty(v, 'Adresse'),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _phone,
                    keyboardType: TextInputType.phone,
                    decoration: InputDecoration(
                      labelText: tr(context, 'Téléphone'),
                      border: OutlineInputBorder(),
                    ),
                    validator: Validators.phone,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            Text(tr(context, 'Paiement'), style: theme.textTheme.titleMedium),
            RadioGroup<String>(
              groupValue: _payment,
              onChanged: (v) => setState(() => _payment = v ?? 'cod'),
              child: Column(
                children: [
                  RadioListTile<String>(
                    value: 'cod',
                    title: Text(tr(context, 'Paiement à la livraison')),
                  ),
                  RadioListTile<String>(
                    value: 'cib',
                    title: Text(tr(context, 'Carte CIB')),
                    subtitle: Text(tr(context, 'Paiement sécurisé non configuré')),
                  ),
                  RadioListTile<String>(
                    value: 'edahabia',
                    title: Text(tr(context, 'Carte Edahabia')),
                    subtitle: Text(tr(context, 'Paiement sécurisé non configuré')),
                  ),
                ],
              ),
            ),
            if (_onlinePaymentSelected)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  tr(context, 'Le paiement par carte sera disponible après la configuration d’une passerelle bancaire sécurisée.'),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.error,
                  ),
                ),
              ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _busy || cart.isEmpty || _onlinePaymentSelected
                  ? null
                  : _submit,
              child: _busy
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(tr(context, 'Confirmer la commande')),
            ),
          ],
        ),
      ),
    );
  }
}
