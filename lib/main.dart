import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

void main() {
  runApp(const RotaFacilApp());
}

class RotaFacilApp extends StatelessWidget {
  const RotaFacilApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'RotaFácil Entregas',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepOrange),
        useMaterial3: true,
      ),
      home: const MainNavigation(),
    );
  }
}

class MainNavigation extends StatefulWidget {
  const MainNavigation({super.key});

  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation> {
  int _selectedIndex = 0;

  final List<Widget> _screens = const [
    CepScreen(),
    WeatherScreen(),
    CostsScreen(),
  ];

  static const _titles = ['Endereços', 'Clima da Rota', 'Custos & Câmbio'];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_titles[_selectedIndex]),
        centerTitle: true,
      ),
      body: IndexedStack(index: _selectedIndex, children: _screens),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) {
          setState(() => _selectedIndex = index);
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.location_on_outlined),
            selectedIcon: Icon(Icons.location_on),
            label: 'Endereços',
          ),
          NavigationDestination(
            icon: Icon(Icons.cloud_outlined),
            selectedIcon: Icon(Icons.cloud),
            label: 'Clima',
          ),
          NavigationDestination(
            icon: Icon(Icons.attach_money),
            label: 'Custos',
          ),
        ],
      ),
    );
  }
}

class CepScreen extends StatefulWidget {
  const CepScreen({super.key});

  @override
  State<CepScreen> createState() => _CepScreenState();
}

class _CepScreenState extends State<CepScreen> {
  final _cepController = TextEditingController();
  bool _isLoading = false;
  String? _error;
  Map<String, dynamic>? _address;

  @override
  void dispose() {
    _cepController.dispose();
    super.dispose();
  }

  Future<void> _lookupAddress() async {
    final cep = _cepController.text.trim();
    if (!RegExp(r'^\d{8}$').hasMatch(cep)) {
      setState(() {
        _error = 'Digite um CEP válido com 8 números.';
        _address = null;
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _error = null;
      _address = null;
    });

    try {
      final response = await http
          .get(Uri.https('viacep.com.br', '/ws/$cep/json/'))
          .timeout(const Duration(seconds: 15));
      if (response.statusCode != 200) {
        throw const FormatException('Não foi possível consultar o CEP.');
      }

      final data = jsonDecode(response.body) as Map<String, dynamic>;
      if (data['erro'] == true) {
        if (!mounted) return;
        setState(() => _error = 'CEP não encontrado. Confira os números.');
      } else {
        if (!mounted) return;
        setState(() => _address = data);
      }
    } on FormatException catch (error) {
      if (!mounted) return;
      setState(() => _error = error.message);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Falha ao consultar o endereço. Verifique sua conexão.';
      });
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        TextField(
          controller: _cepController,
          keyboardType: TextInputType.number,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(8),
          ],
          decoration: const InputDecoration(
            labelText: 'CEP',
            hintText: 'Ex.: 09510120',
            prefixIcon: Icon(Icons.markunread_mailbox_outlined),
            border: OutlineInputBorder(),
          ),
          onSubmitted: (_) => _lookupAddress(),
        ),
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: _isLoading ? null : _lookupAddress,
          icon: const Icon(Icons.search),
          label: const Text('Consultar Endereço'),
        ),
        if (_isLoading) ...[
          const SizedBox(height: 24),
          const Center(child: CircularProgressIndicator()),
        ],
        if (_error != null) ...[
          const SizedBox(height: 16),
          _ErrorMessage(message: _error!),
        ],
        if (_address != null) ...[
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Endereço encontrado',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 12),
                  _DetailRow(
                    label: 'Logradouro',
                    value: _address!['logradouro'],
                  ),
                  _DetailRow(label: 'Bairro', value: _address!['bairro']),
                  _DetailRow(
                    label: 'Localidade',
                    value: _address!['localidade'],
                  ),
                  _DetailRow(label: 'UF', value: _address!['uf']),
                  _DetailRow(label: 'DDD', value: _address!['ddd']),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class RouteCity {
  const RouteCity(this.name, this.latitude, this.longitude);

  final String name;
  final double latitude;
  final double longitude;
}

class WeatherScreen extends StatefulWidget {
  const WeatherScreen({super.key});

  @override
  State<WeatherScreen> createState() => _WeatherScreenState();
}

class _WeatherScreenState extends State<WeatherScreen> {
  static const _cities = [
    RouteCity('São Caetano do Sul - SP', -23.6229, -46.5548),
    RouteCity('Mauá - SP', -23.6677, -46.4613),
    RouteCity('Santo André - SP', -23.6639, -46.5383),
    RouteCity('São Bernardo do Campo - SP', -23.6914, -46.5646),
    RouteCity('São Paulo (Centro) - SP', -23.5505, -46.6333),
  ];

  RouteCity _selectedCity = _cities.first;
  bool _isLoading = false;
  String? _error;
  Map<String, dynamic>? _weather;

  Future<void> _checkWeather() async {
    setState(() {
      _isLoading = true;
      _error = null;
      _weather = null;
    });

    try {
      final response = await http
          .get(
            Uri.https('api.open-meteo.com', '/v1/forecast', {
              'latitude': _selectedCity.latitude.toString(),
              'longitude': _selectedCity.longitude.toString(),
              'current_weather': 'true',
            }),
          )
          .timeout(const Duration(seconds: 15));
      if (response.statusCode != 200) {
        throw const FormatException('Não foi possível consultar o clima.');
      }

      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final currentWeather = data['current_weather'];
      if (currentWeather is! Map<String, dynamic>) {
        throw const FormatException('A resposta do clima está incompleta.');
      }
      if (!mounted) return;
      setState(() => _weather = currentWeather);
    } on FormatException catch (error) {
      if (!mounted) return;
      setState(() => _error = error.message);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Falha ao consultar o clima. Verifique sua conexão.';
      });
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  String _weatherDescription(int code) {
    if (code == 0) return 'Céu limpo';
    if (code <= 2) return 'Parcialmente nublado';
    if (code == 3) return 'Nublado';
    if (code == 45 || code == 48) return 'Neblina';
    if (code >= 51 && code <= 57) return 'Chuva leve';
    if ((code >= 61 && code <= 67) || (code >= 80 && code <= 82)) {
      return 'Chuva moderada';
    }
    if (code >= 95) return 'Tempestade — risco alto';
    return 'Condição variável';
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        DropdownButtonFormField<RouteCity>(
          initialValue: _selectedCity,
          decoration: const InputDecoration(
            labelText: 'Cidade da rota',
            prefixIcon: Icon(Icons.location_city),
            border: OutlineInputBorder(),
          ),
          items: _cities
              .map(
                (city) => DropdownMenuItem(
                  value: city,
                  child: Text(city.name),
                ),
              )
              .toList(),
          onChanged: (city) {
            if (city != null) {
              setState(() {
                _selectedCity = city;
                _weather = null;
                _error = null;
              });
            }
          },
        ),
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: _isLoading ? null : _checkWeather,
          icon: const Icon(Icons.wb_sunny_outlined),
          label: const Text('Verificar Clima Agora'),
        ),
        if (_isLoading) ...[
          const SizedBox(height: 24),
          const Center(child: CircularProgressIndicator()),
        ],
        if (_error != null) ...[
          const SizedBox(height: 16),
          _ErrorMessage(message: _error!),
        ],
        if (_weather != null) ...[
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _selectedCity.name,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 12),
                  _DetailRow(
                    label: 'Condição',
                    value: _weatherDescription(
                      (_weather!['weathercode'] as num).toInt(),
                    ),
                  ),
                  _DetailRow(
                    label: 'Temperatura',
                    value: '${_weather!['temperature']} °C',
                  ),
                  _DetailRow(
                    label: 'Velocidade do vento',
                    value: '${_weather!['windspeed']} km/h',
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class CostsScreen extends StatefulWidget {
  const CostsScreen({super.key});

  @override
  State<CostsScreen> createState() => _CostsScreenState();
}

class _CostsScreenState extends State<CostsScreen> {
  final _distanceController = TextEditingController();
  final _consumptionController = TextEditingController(text: '35');
  final _fuelPriceController = TextEditingController(text: '5.95');
  bool _isLoadingExchange = false;
  String? _exchangeError;
  double? _dollarRate;
  String? _calculationError;
  double? _estimatedCost;

  @override
  void initState() {
    super.initState();
    _loadExchangeRate();
  }

  @override
  void dispose() {
    _distanceController.dispose();
    _consumptionController.dispose();
    _fuelPriceController.dispose();
    super.dispose();
  }

  Future<void> _loadExchangeRate() async {
    setState(() {
      _isLoadingExchange = true;
      _exchangeError = null;
      _dollarRate = null;
    });

    try {
      final response = await http
          .get(Uri.https('economia.awesomeapi.com.br', '/json/last/USD-BRL'))
          .timeout(const Duration(seconds: 15));
      if (response.statusCode != 200) {
        throw const FormatException('Não foi possível consultar o câmbio.');
      }

      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final usdBrl = data['USDBRL'];
      if (usdBrl is! Map<String, dynamic> || usdBrl['bid'] == null) {
        throw const FormatException('A resposta do câmbio está incompleta.');
      }
      final rate = double.tryParse(usdBrl['bid'].toString());
      if (rate == null) {
        throw const FormatException('A cotação recebida é inválida.');
      }
      if (!mounted) return;
      setState(() => _dollarRate = rate);
    } on FormatException catch (error) {
      if (!mounted) return;
      setState(() => _exchangeError = error.message);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _exchangeError = 'Falha ao consultar o câmbio. Verifique sua conexão.';
      });
    } finally {
      if (mounted) setState(() => _isLoadingExchange = false);
    }
  }

  void _calculateCost() {
    double? parseNumber(String value) =>
        double.tryParse(value.trim().replaceAll(',', '.'));

    final distance = parseNumber(_distanceController.text);
    final consumption = parseNumber(_consumptionController.text);
    final fuelPrice = parseNumber(_fuelPriceController.text);
    if (distance == null ||
        consumption == null ||
        fuelPrice == null ||
        distance <= 0 ||
        consumption <= 0 ||
        fuelPrice < 0) {
      setState(() {
        _calculationError =
            'Informe uma distância e um consumo maiores que zero e um preço válido.';
        _estimatedCost = null;
      });
      return;
    }

    setState(() {
      _calculationError = null;
      _estimatedCost = (distance / consumption) * fuelPrice;
    });
  }

  String _brl(double value) =>
      'R\$ ${value.toStringAsFixed(2).replaceAll('.', ',')}';

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          color: Theme.of(context).colorScheme.primaryContainer,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Dólar comercial (USD/BRL)',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                if (_isLoadingExchange)
                  const Center(child: CircularProgressIndicator())
                else if (_dollarRate != null)
                  Text(
                    _brl(_dollarRate!),
                    style: Theme.of(context).textTheme.headlineMedium,
                  )
                else if (_exchangeError != null)
                  Text(
                    _exchangeError!,
                    style: TextStyle(color: Theme.of(context).colorScheme.error),
                  ),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    onPressed: _isLoadingExchange ? null : _loadExchangeRate,
                    icon: const Icon(Icons.refresh),
                    label: const Text('Atualizar cotação'),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'Calculadora de combustível',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 12),
        _NumberField(
          controller: _distanceController,
          label: 'Distância total prevista (km)',
          icon: Icons.route,
        ),
        const SizedBox(height: 12),
        _NumberField(
          controller: _consumptionController,
          label: 'Consumo médio do veículo (km/L)',
          icon: Icons.speed,
        ),
        const SizedBox(height: 12),
        _NumberField(
          controller: _fuelPriceController,
          label: 'Preço do combustível (R\$/L)',
          icon: Icons.local_gas_station,
        ),
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: _calculateCost,
          icon: const Icon(Icons.calculate_outlined),
          label: const Text('Calcular Custo da Entrega'),
        ),
        if (_calculationError != null) ...[
          const SizedBox(height: 12),
          _ErrorMessage(message: _calculationError!),
        ],
        if (_estimatedCost != null) ...[
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Gasto estimado',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _brl(_estimatedCost!),
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                          color: Theme.of(context).colorScheme.primary,
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _NumberField extends StatelessWidget {
  const _NumberField({
    required this.controller,
    required this.label,
    required this.icon,
  });

  final TextEditingController controller;
  final String label;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: [
        FilteringTextInputFormatter.allow(RegExp(r'[\d,.]')),
      ],
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon),
        border: const OutlineInputBorder(),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});

  final String label;
  final Object? value;

  @override
  Widget build(BuildContext context) {
    final displayValue = value?.toString().trim();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 112,
            child: Text(
              label,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
          Expanded(
            child: Text(
              displayValue == null || displayValue.isEmpty
                  ? 'Não informado'
                  : displayValue,
            ),
          ),
        ],
      ),
    );
  }
}

class _ErrorMessage extends StatelessWidget {
  const _ErrorMessage({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Theme.of(context).colorScheme.errorContainer,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Text(
          message,
          style: TextStyle(color: Theme.of(context).colorScheme.onErrorContainer),
        ),
      ),
    );
  }
}
