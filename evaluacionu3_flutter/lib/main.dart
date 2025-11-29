import 'dart:convert'; // Para convertir datos JSON (API)
import 'dart:async';   // Para manejo de procesos asíncronos (Future)
import 'dart:typed_data'; // Para manejar los bytes de la foto
import 'package:flutter/foundation.dart'; // Para detectar si es Web o Móvil
import 'package:flutter/material.dart'; // Componentes visuales de Flutter
import 'package:http/http.dart' as http; // Para realizar peticiones HTTP (API)
import 'package:geolocator/geolocator.dart'; // Para obtener GPS
import 'package:image_picker/image_picker.dart'; // Para abrir la cámara
import 'package:google_maps_flutter/google_maps_flutter.dart'; // Para mostrar el mapa
import 'package:geocoding/geocoding.dart'; // Para convertir dirección texto a coordenadas

// ==================================================================
// 1. SERVICIOS (LÓGICA DE CONEXIÓN CON EL SERVIDOR)
// ==================================================================
class ApiService {
  // Define la URL base dependiendo de dónde se ejecuta la app
  static String get baseUrl {
    if (kIsWeb) {
      return "http://127.0.0.1:8000"; // Localhost para Web
    } else {
      return "http://10.0.2.2:8000"; // Localhost especial para Emulador Android
      // NOTA: Si usas un celular real, cambia esto por tu IP: "http://192.168.1.X:8000"
    }
  }

  // --- FUNCIÓN: LOGIN ---
  // Envía usuario y contraseña al backend para obtener el ID del repartidor
  static Future<Map<String, dynamic>> login(String usuario, String password) async {
    try {
      final res = await http.post(
        Uri.parse("$baseUrl/api/auth"),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({"usuario": usuario, "password": password}),
      );
      if (res.statusCode == 200) return jsonDecode(res.body);
    } catch (e) { print("Error Login: $e"); }
    return {};
  }

  // --- FUNCIÓN: ASISTENCIA ---
  // Obtiene GPS actual y lo envía para marcar entrada
  static Future<bool> sendAttendance(int uid) async {
    try {
      Position pos = await _determinePosition(); // Pide permiso y obtiene lat/lon
      final res = await http.post(
        Uri.parse("$baseUrl/api/asistencia"),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({"uid": uid, "lat": pos.latitude, "lon": pos.longitude}),
      );
      return res.statusCode == 200;
    } catch (e) { return false; }
  }

  // --- FUNCIÓN: LISTAR PAQUETES ---
  // Descarga la lista de paquetes asignados al ID del repartidor
  static Future<List<dynamic>> getPackages(int uid) async {
    try {
      final res = await http.get(Uri.parse("$baseUrl/api/paquetes/$uid"));
      return (res.statusCode == 200) ? jsonDecode(res.body) : [];
    } catch (e) { return []; }
  }

  // Helper para pedir permisos de GPS y obtener ubicación
  static Future<Position> _determinePosition() async {
    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    return await Geolocator.getCurrentPosition(desiredAccuracy: LocationAccuracy.high);
  }
}

// ==================================================================
// 2. CONFIGURACIÓN INICIAL DE LA APP
// ==================================================================
void main() => runApp(const LogiTrackApp());

class LogiTrackApp extends StatelessWidget {
  const LogiTrackApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Paquexpress',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF3F51B5)), // Color índigo
        appBarTheme: const AppBarTheme(
          centerTitle: true,
          backgroundColor: Color(0xFF3F51B5),
          foregroundColor: Colors.white,
        ),
      ),
      home: const LoginScreen(), // Pantalla inicial
    );
  }
}

// ==================================================================
// 3. PANTALLAS (INTERFAZ DE USUARIO)
// ==================================================================

// --- PANTALLA: LOGIN ---
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}
class _LoginScreenState extends State<LoginScreen> {
  final _userCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  bool _loading = false;

  void _doLogin() async {
    setState(() => _loading = true); // Muestra spinner de carga
    
    // LLAMADA A LA API PARA LOGIN
    var data = await ApiService.login(_userCtrl.text, _passCtrl.text);
    
    setState(() => _loading = false);

    if (data.containsKey('user_id')) {
      if (!mounted) return;
      // Si es correcto, ir al Home pasando el ID y Nombre
      Navigator.pushReplacement(context, MaterialPageRoute(
        builder: (_) => HomeScreen(uid: data['user_id'], name: data['nombre'])
      ));
    } else {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text("Credenciales incorrectas"), 
        backgroundColor: Colors.red
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(30),
          child: Column(
            children: [
              const Icon(Icons.local_shipping, size: 80, color: Color(0xFF3F51B5)),
              const SizedBox(height: 20),
              const Text("Bienvenido a Paquexpress", style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
              const SizedBox(height: 40),
              TextField(controller: _userCtrl, decoration: const InputDecoration(border: OutlineInputBorder(), labelText: "Usuario", prefixIcon: Icon(Icons.person))),
              const SizedBox(height: 20),
              TextField(controller: _passCtrl, obscureText: true, decoration: const InputDecoration(border: OutlineInputBorder(), labelText: "Contraseña", prefixIcon: Icon(Icons.lock))),
              const SizedBox(height: 30),
              SizedBox(width: double.infinity, height: 50, child: _loading ? const Center(child: CircularProgressIndicator()) : ElevatedButton(onPressed: _doLogin, style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF3F51B5), foregroundColor: Colors.white), child: const Text("INICIAR SESIÓN"))),
            ],
          ),
        ),
      ),
    );
  }
}

// --- PANTALLA: HOME (LISTA DE PAQUETES) ---
class HomeScreen extends StatefulWidget {
  final int uid;
  final String name;
  const HomeScreen({super.key, required this.uid, required this.name});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}
class _HomeScreenState extends State<HomeScreen> {
  late Future<List<dynamic>> _loader; // Variable para almacenar la promesa de datos

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  void _refresh() {
    setState(() {
      // LLAMADA A LA API: Obtener paquetes al iniciar
      _loader = ApiService.getPackages(widget.uid);
    });
  }

  Future<void> _marcarAsistencia() async {
    // LLAMADA A LA API: Enviar lat/lon para asistencia
    bool ok = await ApiService.sendAttendance(widget.uid);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(ok ? "¡Jornada iniciada!" : "Error al registrar"), backgroundColor: ok ? Colors.green : Colors.red));
  }

  bool _esEntregado(dynamic p) => p['entregado'] == true || p['entregado'] == 1;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text("Hola, ${widget.name}"),
        actions: [
          IconButton(
            icon: const Icon(Icons.history_edu), 
            tooltip: "Ver entregados",
            onPressed: () async {
              // Filtra los paquetes entregados para ver el historial
              List<dynamic> todos = await ApiService.getPackages(widget.uid);
              List<dynamic> entregados = todos.where((p) => _esEntregado(p)).toList();
              if (mounted) {
                Navigator.push(context, MaterialPageRoute(builder: (_) => HistoryScreen(paquetes: entregados, uid: widget.uid)));
              }
            }
          ),
          IconButton(icon: const Icon(Icons.exit_to_app), onPressed: () => Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const LoginScreen()))),
        ],
      ),
      body: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            color: Colors.indigo.shade50,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text("Tus entregas de hoy:", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                ElevatedButton.icon(
                  icon: const Icon(Icons.timer),
                  label: const Text("MARCAR ENTRADA"),
                  onPressed: _marcarAsistencia,
                )
              ],
            ),
          ),
          Expanded(
            // CONSTRUCCIÓN DE LA LISTA DESDE LA API
            child: FutureBuilder<List<dynamic>>(
              future: _loader,
              builder: (ctx, snap) {
                if (!snap.hasData) return const Center(child: CircularProgressIndicator());
                
                var pendientes = snap.data!.where((p) => !_esEntregado(p)).toList();

                if (pendientes.isEmpty) return const Center(child: Text("¡Todo entregado! Revisa tu historial.", style: TextStyle(color: Colors.grey)));

                return ListView.separated(
                  padding: const EdgeInsets.all(10),
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemCount: pendientes.length,
                  itemBuilder: (_, i) {
                    var p = pendientes[i];
                    return Card(
                      elevation: 2,
                      child: ListTile(
                        leading: const CircleAvatar(backgroundColor: Colors.orange, child: Icon(Icons.local_shipping, color: Colors.white)),
                        title: Text("Paquete #${p['id']}"),
                        subtitle: Text(p['direccion_entrega'], maxLines: 2, overflow: TextOverflow.ellipsis),
                        trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                        onTap: () async {
                          // Navegar al detalle y refrescar lista al volver
                          await Navigator.push(context, MaterialPageRoute(builder: (_) => DetailScreen(paquete: p, uid: widget.uid)));
                          _refresh();
                        },
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

// --- PANTALLA: HISTORIAL ---
class HistoryScreen extends StatelessWidget {
  final List<dynamic> paquetes;
  final int uid;
  const HistoryScreen({super.key, required this.paquetes, required this.uid});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Historial de Entregas")),
      body: paquetes.isEmpty 
          ? const Center(child: Text("No hay entregas registradas"))
          : ListView.builder(
              padding: const EdgeInsets.all(10),
              itemCount: paquetes.length,
              itemBuilder: (_, i) {
                var p = paquetes[i];
                return Card(
                  color: Colors.green.shade50,
                  child: ListTile(
                    leading: const Icon(Icons.check_circle, color: Colors.green, size: 30),
                    title: Text("Paquete #${p['id']} - Entregado"),
                    subtitle: Text(p['direccion_entrega']),
                    trailing: const Icon(Icons.visibility, color: Colors.indigo),
                    onTap: () {
                      Navigator.push(context, MaterialPageRoute(builder: (_) => DetailScreen(paquete: p, uid: uid)));
                    },
                  ),
                );
              },
            ),
    );
  }
}

// --- PANTALLA: DETALLE Y ENTREGA (MAPA + FOTO) ---
class DetailScreen extends StatefulWidget {
  final dynamic paquete;
  final int uid;
  const DetailScreen({super.key, required this.paquete, required this.uid});
  @override
  State<DetailScreen> createState() => _DetailScreenState();
}

class _DetailScreenState extends State<DetailScreen> {
  final Completer<GoogleMapController> _controller = Completer();
  Set<Marker> _markers = {}; // Marcadores del mapa
  LatLng? _destino; // Coordenadas del destino
  bool _loadingMap = true;
  
  Uint8List? _fotoBytes; // Bytes de la foto tomada
  XFile? _archivoFoto;   // Archivo de la foto
  bool _enviando = false;

  @override
  void initState() {
    super.initState();
    _inicializarMapa();
  }

  bool _esEntregado() => widget.paquete['entregado'] == true || widget.paquete['entregado'] == 1;

  // LÓGICA DE GEOCODIFICACIÓN (Texto -> Lat/Lon)
  Future<void> _inicializarMapa() async {
    // 1. SI YA FUE ENTREGADO, USAMOS COORDENADAS GUARDADAS EN LA BASE DE DATOS
    if (_esEntregado() && widget.paquete['lat_real'] != null) {
      try {
        double lat = double.parse(widget.paquete['lat_real'].toString());
        double lon = double.parse(widget.paquete['lon_real'].toString());
        _setMapPosition(lat, lon, "Ubicación de entrega", BitmapDescriptor.hueGreen);
      } catch (e) { print("Error coords: $e"); }
      return;
    }

    // 2. SI ES PENDIENTE, BUSCAMOS LA DIRECCIÓN CON GEOCODING
    try {
      String direccion = widget.paquete['direccion_entrega'];
      // Pequeño truco: agregar el país para mejorar la precisión
      if (!direccion.toLowerCase().contains("méxico")) direccion += ", México";
      
      // Función de la librería 'geocoding': Busca coords basadas en texto
      List<Location> locations = await locationFromAddress(direccion);
      
      if (locations.isNotEmpty) {
        _setMapPosition(locations.first.latitude, locations.first.longitude, "Entregar aquí", BitmapDescriptor.hueRed);
      } else {
        throw Exception("No se encontraron coordenadas");
      }
    } catch (e) { 
      print("Error Geocoding: $e");
      
      // 3. FALLBACK: SI FALLA, PONEMOS UNA UBICACIÓN POR DEFECTO PARA QUE NO TRUENE
      _setMapPosition(20.5888, -100.3899, "Ubicación aprox (Error API)", BitmapDescriptor.hueOrange);
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text("No se pudo localizar exacto. Mostrando mapa general."),
          backgroundColor: Colors.orange,
        ));
      }
    }
  }

  // Configura el marcador y la cámara del mapa
  void _setMapPosition(double lat, double lon, String title, double color) async {
    if (!mounted) return;
    setState(() {
      _destino = LatLng(lat, lon);
      _markers = {
        Marker(
          markerId: const MarkerId("target"),
          position: _destino!,
          infoWindow: InfoWindow(title: title),
          icon: BitmapDescriptor.defaultMarkerWithHue(color),
        )
      };
      _loadingMap = false;
    });
    
    // Mover la cámara del mapa al punto encontrado
    try {
      final GoogleMapController controller = await _controller.future;
      controller.animateCamera(CameraUpdate.newLatLngZoom(_destino!, 15));
    } catch(e) { /* El mapa aún no estaba listo */ }
  }

  // LÓGICA DE CÁMARA
  Future<void> _tomarFoto() async {
    final picker = ImagePicker();
    // Abre cámara (o galería si cambias source)
    final XFile? foto = await picker.pickImage(source: ImageSource.camera, imageQuality: 30);
    if (foto != null) {
      final bytes = await foto.readAsBytes();
      setState(() { _archivoFoto = foto; _fotoBytes = bytes; });
    }
  }

  // LÓGICA DE ENVÍO DE EVIDENCIA (MULTIPART REQUEST)
  Future<void> _confirmarEntrega() async {
    if (_fotoBytes == null) return;
    setState(() => _enviando = true);
    try {
      // 1. Obtener GPS actual del repartidor
      Position pos = await Geolocator.getCurrentPosition();
      
      // 2. Preparar petición Multipart (para subir archivos)
      var req = http.MultipartRequest('POST', Uri.parse("${ApiService.baseUrl}/api/entrega"));
      
      // 3. Agregar campos de texto
      req.fields['id_paquete'] = widget.paquete['id'].toString();
      req.fields['id_repartidor'] = widget.uid.toString();
      req.fields['lat'] = pos.latitude.toString();
      req.fields['lon'] = pos.longitude.toString();
      
      // 4. Agregar el archivo de la foto
      req.files.add(http.MultipartFile.fromBytes('foto', _fotoBytes!, filename: _archivoFoto?.name ?? "evidencia.jpg"));

      // 5. Enviar
      var res = await req.send();
      if (res.statusCode == 200) {
        if (!mounted) return;
        Navigator.pop(context); // Volver al inicio si todo sale bien
      } else {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Error al subir")));
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Error conexión")));
    } finally {
      setState(() => _enviando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    bool entregado = _esEntregado();

    return Scaffold(
      appBar: AppBar(title: Text(entregado ? "Detalle Histórico" : "Realizar Entrega")),
      body: Column(
        children: [
          // --- SECCIÓN: MAPA ---
          Expanded(
            flex: 4,
            child: _loadingMap 
              ? const Center(child: CircularProgressIndicator()) 
              : _destino == null 
                  ? const Center(child: Text("Cargando mapa..."))
                  : GoogleMap(
                      initialCameraPosition: CameraPosition(target: _destino!, zoom: 15),
                      markers: _markers,
                      myLocationEnabled: !entregado, // Muestra punto azul de "Mi ubicación"
                      onMapCreated: (c) {
                        if (!_controller.isCompleted) {
                          _controller.complete(c);
                        }
                      },
                    ),
          ),
          // --- SECCIÓN: INFO Y ACCIONES ---
          Expanded(
            flex: 6,
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text("Dirección:", style: TextStyle(color: Colors.grey[600])),
                  Text(widget.paquete['direccion_entrega'], style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 10),
                  Text("Descripción:", style: TextStyle(color: Colors.grey[600])),
                  Text(widget.paquete['descripcion'], style: const TextStyle(fontSize: 16)),
                  const Divider(height: 30),

                  if (entregado) ...[
                    // VISTA: SI YA FUE ENTREGADO (VER EVIDENCIA)
                    const Text("Evidencia guardada:", style: TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 10),
                    Container(
                      height: 200,
                      decoration: BoxDecoration(border: Border.all(color: Colors.grey), borderRadius: BorderRadius.circular(10)),
                      child: widget.paquete['foto_ruta'] != null
                        ? Image.network(
                            // Carga la imagen desde el servidor
                            "${ApiService.baseUrl}/media/${widget.paquete['foto_ruta']}",
                            fit: BoxFit.cover,
                            errorBuilder: (c,e,s) => const Center(child: Icon(Icons.broken_image, size: 50, color: Colors.grey)),
                          )
                        : const Center(child: Text("Sin imagen")),
                    ),
                    const SizedBox(height: 20),
                    const Chip(label: Text("Entregado con éxito"), avatar: Icon(Icons.check, color: Colors.white), backgroundColor: Colors.green, labelStyle: TextStyle(color: Colors.white)),
                  ] else ...[
                    // VISTA: SI ESTÁ PENDIENTE (TOMAR EVIDENCIA)
                    const Text("Tomar evidencia:", style: TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 10),
                    InkWell(
                      onTap: _tomarFoto, // Abre la cámara
                      child: Container(
                        height: 150,
                        decoration: BoxDecoration(color: Colors.grey[200], borderRadius: BorderRadius.circular(10)),
                        child: _fotoBytes == null
                            ? const Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(Icons.camera_alt, size: 40), Text("Tocar para foto")]))
                            : Image.memory(_fotoBytes!, fit: BoxFit.cover), // Muestra previsualización
                      ),
                    ),
                    const SizedBox(height: 20),
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _fotoBytes == null ? Colors.grey : const Color(0xFF3F51B5),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 15)
                      ),
                      // Solo habilita el botón si hay foto y no se está enviando ya
                      onPressed: (_fotoBytes != null && !_enviando) ? _confirmarEntrega : null,
                      icon: _enviando ? const SizedBox() : const Icon(Icons.send),
                      label: Text(_enviando ? "Guardando..." : "CONFIRMAR ENTREGA"),
                    )
                  ]
                ],
              ),
            ),
          )
        ],
      ),
    );
  }
}