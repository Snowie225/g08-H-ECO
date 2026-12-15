import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../app/app_colors.dart';
import '../services/api_service.dart';

class QrScannerScreen extends StatefulWidget {
  const QrScannerScreen({super.key});

  @override
  State<QrScannerScreen> createState() => _QrScannerScreenState();
}

class _QrScannerScreenState extends State<QrScannerScreen> {
  final _controlador = MobileScannerController(
    cameraResolution: const Size(1280, 720),
    formats: const [BarcodeFormat.qrCode],
  );
  final _codigoController = TextEditingController();
  final _padrao = RegExp(r'HECO-\d{4,}', caseSensitive: false);
  bool _aProcurar = false;
  String? _erro;
  String? _ultimoCodigo;

  @override
  void dispose() {
    _controlador.dispose();
    _codigoController.dispose();
    super.dispose();
  }

  Future<void> _procurar(String texto) async {
    if (_aProcurar) return;
    final encontrado = _padrao.firstMatch(texto);
    if (encontrado == null) {
      setState(() => _erro = 'Este código não é de um contentor H-eco.');
      return;
    }
    setState(() {
      _aProcurar = true;
      _erro = null;
    });
    try {
      final contentor = await Api.contentorPorCodigo(encontrado.group(0)!);
      if (mounted) Navigator.of(context).pop(contentor);
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _erro = e.mensagem;
          _aProcurar = false;
        });
      }
    }
  }

  void _detetado(BarcodeCapture captura) {
    if (_aProcurar) return;

    for (final codigo in captura.barcodes) {
      final valor = codigo.rawValue;

      if (valor == null || valor.isEmpty || valor == _ultimoCodigo) {
        continue;
      }

      _ultimoCodigo = valor;

      if (!_padrao.hasMatch(valor)) {
        setState(() {
          _erro = 'Este código não é de um contentor H-eco.';
        });
        return;
      }

      _procurar(valor);
      return;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Ler QR do contentor')),
      body: Column(
        children: [
          Expanded(
            child: Stack(
              alignment: Alignment.center,
              children: [
                MobileScanner(controller: _controlador, onDetect: _detetado),
                Container(
                  width: 240,
                  height: 240,
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.white, width: 3),
                    borderRadius: BorderRadius.circular(20),
                  ),
                ),
                if (_aProcurar) const CircularProgressIndicator(),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Aponte para o QR do contentor ou escreva o código.',
                  style: TextStyle(color: AppColors.textSecondary),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _codigoController,
                        textCapitalization: TextCapitalization.characters,
                        decoration: InputDecoration(
                          hintText: 'HECO-0001',
                          filled: true,
                          fillColor: Colors.white,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onSubmitted: _procurar,
                      ),
                    ),
                    const SizedBox(width: 12),
                    FilledButton(
                      onPressed: _aProcurar
                          ? null
                          : () => _procurar(_codigoController.text),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        minimumSize: const Size(64, 52),
                      ),
                      child: const Text('Abrir'),
                    ),
                  ],
                ),
                if (_erro != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    _erro!,
                    style: const TextStyle(color: Color(0xFFD6554F)),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
