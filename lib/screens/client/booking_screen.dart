import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../models/service_model.dart';
import '../../services/data_service.dart';
import '../../services/api_service.dart';

class BookingScreen extends StatefulWidget {
  final Service service;

  const BookingScreen({super.key, required this.service});

  @override
  State<BookingScreen> createState() => _BookingScreenState();
}

class _BookingScreenState extends State<BookingScreen> {
  final _formKey = GlobalKey<FormState>();
  final _locationController = TextEditingController();
  final _latController = TextEditingController();
  final _lngController = TextEditingController();
  DateTime? _selectedDate;
  TimeOfDay? _selectedTime;
  bool _isLoading = false;
  bool _isGeocoding = false;
  final DataService _dataService = DataService();
  final ApiService _api = ApiService();

  // Default to a central location (e.g., Bogota)
  LatLng _pickedLocation = const LatLng(4.6097, -74.0817); 
  final MapController _mapController = MapController();
  bool _isDelivery = true; // Default, will update in initState

  @override
  void initState() {
    super.initState();
    // Initialize logic based on service type
    if (widget.service.locationType == 'onsite') {
      _isDelivery = false;
    } else if (widget.service.locationType == 'delivery') {
      _isDelivery = true;
    } else {
      _isDelivery = true; // Default for 'both' until user chooses
    }
  }

  Future<void> _getCurrentLocation() async {
    bool serviceEnabled;
    LocationPermission permission;

    setState(() => _isLoading = true);

    try {
      serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        throw 'Los servicios de ubicación están desactivados.';
      }

      permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          throw 'Permisos de ubicación denegados';
        }
      }

      if (permission == LocationPermission.deniedForever) {
        throw 'Permisos de ubicación denegados permanentemente.';
      }

      Position position = await Geolocator.getCurrentPosition();
      setState(() {
        _pickedLocation = LatLng(position.latitude, position.longitude);
        _mapController.move(_pickedLocation, 15.0);
      });
      
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('¡Ubicación actualizada!')),
      );

    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _searchAddress() async {
    final query = _locationController.text.trim();
    if (query.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
         const SnackBar(content: Text('Ingresa una dirección primero')),
      );
      return;
    }

    setState(() => _isGeocoding = true);
    
    try {
      final dynamic response = await _api.get('geocode?q=$query');
      final List data = response as List;

      if (data.isNotEmpty) {
           final lat = double.parse(data[0]['lat']);
           final lon = double.parse(data[0]['lon']);
           
           setState(() {
             _pickedLocation = LatLng(lat, lon);
           });
           
           _mapController.move(_pickedLocation, 15.0);
           
           ScaffoldMessenger.of(context).showSnackBar(
             const SnackBar(content: Text('Ubicación encontrada')),
           );
      } else {
           ScaffoldMessenger.of(context).showSnackBar(
             const SnackBar(content: Text('No se encontraron resultados')),
           );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error buscando dirección: $e')),
      );
    } finally {
      setState(() => _isGeocoding = false);
    }
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: now.add(const Duration(days: 1)),
      firstDate: now,
      lastDate: now.add(const Duration(days: 30)),
    );
    if (picked != null) {
      setState(() => _selectedDate = picked);
    }
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: const TimeOfDay(hour: 9, minute: 0),
    );
    if (picked != null) {
      setState(() => _selectedTime = picked);
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedDate == null || _selectedTime == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Por favor seleccione fecha y hora')),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final dateTime = DateTime(
        _selectedDate!.year,
        _selectedDate!.month,
        _selectedDate!.day,
        _selectedTime!.hour,
        _selectedTime!.minute,
      );

      String finalLocation = _locationController.text;
      String finalLat = _pickedLocation.latitude.toString();
      String finalLng = _pickedLocation.longitude.toString();

      // Fix Logic: If NOT delivery (On-site), ignore user input and map
      if (!_isDelivery) {
        finalLocation = 'Sede Principal'; // Or use Company Address if available
        finalLat = '0'; // Indicates not relevant
        finalLng = '0';
      }

      await _dataService.createAppointment(
        serviceId: widget.service.id,
        date: dateTime,
        location: finalLocation,
        latitude: finalLat,
        longitude: finalLng,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('¡Cita reservada con éxito!')),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: ${e.toString()}')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Reservar ${widget.service.name}')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: ListView(
            children: [
              Text(widget.service.detail),
              const SizedBox(height: 20),
              ListTile(
                title: Text(_selectedDate == null
                    ? 'Seleccionar Fecha'
                    : DateFormat('yyyy-MM-dd').format(_selectedDate!)),
                trailing: const Icon(Icons.calendar_today),
                onTap: _pickDate,
              ),
              ListTile(
                title: Text(_selectedTime == null
                    ? 'Seleccionar Hora'
                    : _selectedTime!.format(context)),
                trailing: const Icon(Icons.access_time),
                onTap: _pickTime,
              ),
              const SizedBox(height: 16),
              const SizedBox(height: 16),
              
              // Location Type Selector (Only if 'both')
              if (widget.service.locationType == 'both')
                SwitchListTile(
                  title: Text(_isDelivery ? 'Servicio a Domicilio' : 'Servicio en Sede'),
                  subtitle: const Text('Activa para servicio a domicilio'),
                  value: _isDelivery,
                  onChanged: (val) => setState(() => _isDelivery = val),
                ),

              if (_isDelivery) ...[
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _locationController,
                        decoration: const InputDecoration(
                          labelText: 'Dirección/Punto de Referencia',
                          prefixIcon: Icon(Icons.location_on_outlined),
                        ),
                        validator: (v) => _isDelivery && (v == null || v.isEmpty) ? 'Requerido para domicilio' : null,
                      ),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton(
                      onPressed: _isGeocoding ? null : _searchAddress,
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      ),
                      child: _isGeocoding 
                        ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)) 
                        : const Icon(Icons.search),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Toque en el mapa para seleccionar ubicación precisa:', style: TextStyle(fontWeight: FontWeight.bold)),
                    TextButton.icon(
                      onPressed: _getCurrentLocation,
                      icon: const Icon(Icons.my_location),
                      label: const Text('Usar GPS'),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                SizedBox(
                  height: 300,
                  child: FlutterMap(
                    mapController: _mapController,
                    options: MapOptions(
                      initialCenter: _pickedLocation,
                      initialZoom: 13.0,
                      // Fix map scrolling: Disable interactions
                      interactionOptions: const InteractionOptions(
                         flags: InteractiveFlag.none,
                      ),
                      onTap: (tapPosition, point) {
                        setState(() {
                          _pickedLocation = point;
                        });
                      },
                    ),
                    children: [
                      TileLayer(
                        urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                        userAgentPackageName: 'com.example.agendamientos',
                      ),
                      MarkerLayer(
                        markers: [
                          Marker(
                            point: _pickedLocation,
                            width: 80,
                            height: 80,
                            child: const Icon(
                              Icons.location_on,
                              color: Colors.red,
                              size: 40,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8.0),
                  child: Text('Seleccionado: ${_pickedLocation.latitude.toStringAsFixed(4)}, ${_pickedLocation.longitude.toStringAsFixed(4)}', 
                    style: const TextStyle(color: Colors.grey)),
                ),
              ] else ...[
                 // On-site UI
                 const Card(
                   child: Padding(
                     padding: EdgeInsets.all(16.0),
                     child: Column(
                       children: [
                         Icon(Icons.store, size: 50, color: Colors.blue),
                         SizedBox(height: 10),
                         Text('Servicio en Sede', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                         Text('Por favor acércate a nuestras instalaciones.'),
                         // TODO: Show dynamic company address here eventually
                       ],
                     ),
                   ),
                 ),
              ],
              
              const SizedBox(height: 24),
              _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : ElevatedButton(
                      onPressed: _submit,
                      child: const Text('Confirmar Reserva'),
                    ),
            ],
          ),
        ),
      ),
    );
  }
}
