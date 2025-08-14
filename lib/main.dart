import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:async';

void main() {
  runApp(const DetectorApp());
}

class DetectorApp extends StatelessWidget {
  const DetectorApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      title: 'Detector de calidad de conexión',
      home: DetectorHome(),
      debugShowCheckedModeBanner: false,
    );
  }
}

class DetectorHome extends StatefulWidget {
  const DetectorHome({super.key});

  @override
  State<DetectorHome> createState() => _DetectorHomeState();
}

class _DetectorHomeState extends State<DetectorHome> {
  bool _cargando = true;
  String _resumen = 'Realizando prueba...';
  final String _url = 'https://www.etecsa.cu';
  double _promedioMs = 0;
  double _medianaMs = 0;
  double _tasaFallos = 0;

  Future<void> _probarMultiplesConexiones() async {
    const int intentos = 10;
    List<double> tiemposRespuesta = [];
    int exitosos = 0;
    int fallidos = 0;

    setState(() {
      _cargando = true;
      _resumen = 'Realizando prueba...';
    });

    for (int i = 0; i < intentos; i++) {
      final stopwatch = Stopwatch()..start();
      try {
        final response =
            await http.get(Uri.parse(_url)).timeout(const Duration(seconds: 5));
        stopwatch.stop();

        if (response.statusCode >= 100 && response.statusCode < 400) {
          exitosos++;
          tiemposRespuesta.add(stopwatch.elapsedMicroseconds / 1000.0); // en ms
        } else {
          fallidos++;
        }
      } on TimeoutException {
        fallidos++;
      } catch (_) {
        fallidos++;
      }

      if (i < intentos - 1) {
        await Future.delayed(const Duration(seconds: 1));
      }
    }

    if (exitosos == 0) {
      setState(() {
        _resumen = 'Todas las pruebas fallaron';
        _cargando = false;
        _promedioMs = 10000; // un promedio alto porque fallaron los httping
      });
      return;
    }

    // Calcular estadísticas
    double min = tiemposRespuesta.reduce(minFunc);
    double max = tiemposRespuesta.reduce(maxFunc);
    double avg =
        tiemposRespuesta.reduce((a, b) => a + b) / tiemposRespuesta.length;

    List<double> sorted = [...tiemposRespuesta]..sort();
    double med = _mediana(sorted);
    double p90 = _percentil(sorted, 90);
    double p75 = _percentil(sorted, 75);
    double p50 = _percentil(sorted, 50);
    double p25 = _percentil(sorted, 25);
    double tasaFallos = (fallidos / intentos) * 100;

    setState(() {
      _resumen = '''
* Resultados de conexión:
- Intentos: $intentos
- Exitosos: $exitosos
- Fallidos: $fallidos (${tasaFallos.toStringAsFixed(1)}%)

* Tiempos (ms):
- Mín: ${min.toStringAsFixed(2)}
- Máx: ${max.toStringAsFixed(2)}
- Promedio: ${avg.toStringAsFixed(2)}
- Mediana: ${med.toStringAsFixed(2)}

* Percentiles:
- P90: ${p90.toStringAsFixed(2)}
- P75: ${p75.toStringAsFixed(2)}
- P50: ${p50.toStringAsFixed(2)}
- P25: ${p25.toStringAsFixed(2)}
''';
      _cargando = false;
      _promedioMs = avg;
      _medianaMs = med;
      _tasaFallos = tasaFallos;
    });
  }

  double _mediana(List<double> data) {
    int n = data.length;
    if (n % 2 == 1) {
      return data[n ~/ 2];
    } else {
      return (data[n ~/ 2 - 1] + data[n ~/ 2]) / 2.0;
    }
  }

  double _percentil(List<double> data, int p) {
    if (data.isEmpty) return 0;
    double rank = (p / 100.0) * (data.length - 1);
    int lower = rank.floor();
    int upper = rank.ceil();
    if (lower == upper) return data[lower];
    return data[lower] + (data[upper] - data[lower]) * (rank - lower);
  }

  double minFunc(double a, double b) => a < b ? a : b;
  double maxFunc(double a, double b) => a > b ? a : b;

  Widget _construirDeduccion() {
    final avg = _promedioMs;
    final med = _medianaMs;
    final tasaFallos = _tasaFallos;

    String mensaje;
    Color backgroundColor;

    // Obtener hora local actual
    final now = DateTime.now();
    final hora = now.hour;

    // Definir condición de horario bueno (1 AM a 7 AM)
    final enHorarioBueno = hora >= 1 && hora < 7;

    if (tasaFallos > 50) {
      mensaje = '✗ Conexión lenta, mucha tasa de fallos';
      backgroundColor = Colors.red;
    } else if (avg < 900) {
      mensaje = '✓ Conexión buena';
      backgroundColor = Colors.green;
    } else if (avg >= 1200) {
      mensaje = '✗ Conexión lenta';
      backgroundColor = Colors.red;
    } else {
      // Rango dudoso: usar mediana y horario como desempate
      if (med < 900) {
        mensaje = '✓ Conexión buena (según mediana)';
        backgroundColor = Colors.green;
      } else if (med >= 1200) {
        mensaje = '✗ Conexión lenta (según mediana)';
        backgroundColor = Colors.red;
      } else if (enHorarioBueno) {
        mensaje = '⧖ Conexión dudosa \n(pero estás en un horario bueno)';
        backgroundColor = Colors.orange;
      } else {
        mensaje = '⧖ Conexión dudosa (repetir prueba)';
        backgroundColor = Colors.orange;
      }
    }

    return Card(
      color: backgroundColor.withOpacity(0.6),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      margin: const EdgeInsets.only(top: 16),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Text(
              mensaje,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 4),
            Text(
              'Promedio: ${avg.toStringAsFixed(0)} ms, Mediana: ${med.toStringAsFixed(0)} ms',
              style: const TextStyle(
                fontSize: 14,
                color: Colors.black54,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _mostrarAyuda() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('¿Cómo funciona esta app?'),
        content: const Text(
            'La aplicación realiza 10 peticiones HTTP a https://www.etecsa.cu '
            'y mide el tiempo promedio de respuesta (ping). '
            'Si el promedio es bajo, se considera una buena conexión. '
            'Si es alto, tienes mala conexión y es probable que el circuito esté apagado. '
            'En caso de duda, se usa la mediana como desempate.\n\n'
            'Se utiliza https://www.etecsa.cu porque no consume datos móviles '
            'en Cuba cuando se usa una línea de ETECSA.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cerrar'),
          ),
        ],
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    _probarMultiplesConexiones();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Detector de calidad de conexión')),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: _cargando
            ? const Center(child: CircularProgressIndicator())
            : SingleChildScrollView(
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Card(
                        elevation: 4,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 8),
                          child: Text(
                            _resumen,
                            style: const TextStyle(fontSize: 16),
                          ),
                        ),
                      ),
                      _construirDeduccion(),
                    ],
                  ),
                ),
              ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      floatingActionButton: Padding(
        padding:
            const EdgeInsets.symmetric(horizontal: 24), // margen visual lateral
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            FloatingActionButton(
              heroTag: 'ayuda',
              onPressed: _mostrarAyuda,
              tooltip: '¿Qué hace esta app?',
              child: const Icon(Icons.help_outline),
            ),
            FloatingActionButton(
              heroTag: 'recargar',
              onPressed: _probarMultiplesConexiones,
              tooltip: "Volver a probar la conexión",
              child: const Icon(Icons.refresh),
            ),
          ],
        ),
      ),
    );
  }
}
