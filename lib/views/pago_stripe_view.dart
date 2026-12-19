import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_stripe/flutter_stripe.dart';
import 'package:url_launcher/url_launcher.dart';

import '../services/notificaciones_app.dart';
import '../services/pagos_stripe_service.dart';

/// Compra de una entrada física para un evento de prueba.
class PagoStripeView extends StatefulWidget {
  const PagoStripeView({super.key});

  @override
  State<PagoStripeView> createState() => _PagoStripeViewState();

  /// Abre el pedido al volver de Stripe Checkout después de Splash.
  static void abrirRetornoWeb() {
    if (!kIsWeb) return;
    final parametros = Uri.base.queryParameters;
    final estado = parametros['pago'];
    final id = parametros['pedido'];
    if ((estado != 'regreso' && estado != 'cancelado') || id == null ||
        !RegExp(r'^[a-f0-9]{64}$').hasMatch(id)) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      NotificacionesApp.instance.navigatorKey.currentState?.push(
        MaterialPageRoute(builder: (_) => EstadoPedidoView(id: id)),
      );
    });
  }
}

class _PagoStripeViewState extends State<PagoStripeView> {
  static const _clavePublica = String.fromEnvironment(
    'STRIPE_PUBLISHABLE_KEY',
  );
  String _operacion = PagosStripeService.nuevaOperacion();
  bool _cargando = false;
  String? _error;

  Future<void> _pagar() async {
    if (_cargando) return;
    setState(() { _cargando = true; _error = null; });
    try {
      final pago = await PagosStripeService().crearPago(_operacion, web: kIsWeb);
      final id = pago['pedido_id'] as String;
      if (kIsWeb) {
        final url = Uri.parse(pago['url'] as String);
        if (url.scheme != 'https' || url.host != 'checkout.stripe.com') {
          throw StateError('La dirección de Checkout no es válida.');
        }
        if (!await launchUrl(url, webOnlyWindowName: '_self')) {
          throw StateError('No se pudo abrir Checkout.');
        }
      } else {
        if (!_clavePublica.startsWith('pk_test_')) {
          throw StateError('Configura STRIPE_PUBLISHABLE_KEY de prueba.');
        }
        Stripe.publishableKey = _clavePublica;
        Stripe.urlScheme = 'proyecto1';
        await Stripe.instance.applySettings();
        await Stripe.instance.initPaymentSheet(paymentSheetParameters: SetupPaymentSheetParameters(
          merchantDisplayName: 'Evento cultural',
          paymentIntentClientSecret: pago['client_secret'] as String,
          returnURL: 'proyecto1://stripe-redirect',
        ));
        await Stripe.instance.presentPaymentSheet();
        if (!mounted) return;
        _operacion = PagosStripeService.nuevaOperacion();
        Navigator.of(context).push(MaterialPageRoute(builder: (_) => EstadoPedidoView(id: id)));
      }
    } on StripeException {
      if (mounted) setState(() => _error = 'Pago cancelado o no completado.');
    } catch (error) {
      if (mounted) setState(() => _error = 'No se pudo iniciar el pago. $error');
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Evento cultural')),
        body: Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Text('Entrada al evento cultural · 5,00 €'),
          const SizedBox(height: 16),
          FilledButton(onPressed: _cargando ? null : _pagar,
              child: Text(_cargando ? 'Preparando…' : 'Pagar en modo prueba')),
          if (_error != null) Padding(padding: const EdgeInsets.all(16), child: Text(_error!)),
        ])),
      );
}

/// El estado procede de Firestore, actualizado únicamente por el webhook.
class EstadoPedidoView extends StatelessWidget {
  final String id;
  const EstadoPedidoView({super.key, required this.id});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Estado del pedido')),
        body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance.collection('pedidos_stripe').doc(id).snapshots(),
          builder: (context, snapshot) {
            if (snapshot.hasError) return const Center(child: Text('No se pudo consultar el pedido.'));
            if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
            final estado = snapshot.data!.data()?['estado'];
            final mensaje = switch (estado) {
              'pagado' => 'Pago confirmado. Entrada registrada.',
              'fallido' => 'El pago fue rechazado.',
              'pendiente' => 'Pago pendiente de confirmación.',
              _ => 'Pedido no encontrado.',
            };
            return Center(child: Text(mensaje));
          },
        ),
      );
}
