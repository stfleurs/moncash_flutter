import 'package:flutter/material.dart';
import 'package:moncash_flutter/moncash_flutter.dart';
import 'package:app_links/app_links.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'MonCash Demo',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo, brightness: Brightness.dark),
        useMaterial3: true,
      ),
      home: const MyHomePage(),
    );
  }
}

class MyHomePage extends StatefulWidget {
  const MyHomePage({super.key});

  @override
  State<MyHomePage> createState() => _MyHomePageState();
}

class _MyHomePageState extends State<MyHomePage> {
  // Initialize with a sandbox key for demo
  final moncash = MoncashClient(
    projectKey: 'pk_sandbox_demo_key',
    environment: MoncashEnvironment.sandbox,
  );

  final _appLinks = AppLinks();
  String _status = 'Idle';

  @override
  void initState() {
    super.initState();
    _initDeepLinks();
  }

  void _initDeepLinks() {
    _appLinks.uriLinkStream.listen((uri) async {
      final txId = MoncashRedirectHandler.extractTransactionId(uri);
      if (txId != null) {
        setState(() => _status = 'Verifying payment $txId...');
        try {
          final details = await moncash.getPaymentByTransactionId(txId);
          setState(() => _status = 'Payment ${details.message}: ${details.cost} HTG');
        } catch (e) {
          setState(() => _status = 'Error: $e');
        }
      }
    });
  }

  Future<void> _startPayment() async {
    setState(() => _status = 'Creating payment...');
    try {
      final result = await moncash.createPayment(
        amount: 150,
        orderId: 'ORDER_${DateTime.now().millisecondsSinceEpoch}',
      );
      setState(() => _status = 'Redirecting to MonCash...');
      await MoncashRedirectHandler.launch(result.redirectUrl);
    } catch (e) {
      setState(() => _status = 'Error: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('MonCash Flutter SDK')),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('Status: $_status', textAlign: TextAlign.center),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: _startPayment,
              child: const Text('Pay 150 HTG'),
            ),
          ],
        ),
      ),
    );
  }
}
