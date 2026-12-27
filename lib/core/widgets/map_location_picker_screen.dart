import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:kurly_saloon/core/theme/app_colors.dart';
import 'package:kurly_saloon/core/utils/location_link_parser.dart';
import 'package:kurly_saloon/core/widgets/app_snackbar.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';

class PickedLocationResult {
  const PickedLocationResult({
    required this.latitude,
    required this.longitude,
    this.addressLine,
    this.city,
    this.state,
    this.pincode,
  });

  final double latitude;
  final double longitude;
  final String? addressLine;
  final String? city;
  final String? state;
  final String? pincode;
}

class MapLocationPickerScreen extends StatefulWidget {
  const MapLocationPickerScreen({
    super.key,
    this.initialLatitude,
    this.initialLongitude,
    this.initialQuery,
  });

  final double? initialLatitude;
  final double? initialLongitude;
  final String? initialQuery;

  @override
  State<MapLocationPickerScreen> createState() =>
      _MapLocationPickerScreenState();
}

class _MapLocationPickerScreenState extends State<MapLocationPickerScreen> {
  late final WebViewController _webController;
  final TextEditingController _searchCtrl = TextEditingController();

  late double _lat;
  late double _lng;
  bool _mapReady = false;
  bool _mapLoadFailed = false;
  bool _busy = false;
  String? _resolvedLabel;
  Placemark? _placemark;

  @override
  void initState() {
    super.initState();
    _lat = widget.initialLatitude ?? 12.9716;
    _lng = widget.initialLongitude ?? 77.5946;
    if (widget.initialQuery != null && widget.initialQuery!.trim().isNotEmpty) {
      _searchCtrl.text = widget.initialQuery!.trim();
    }

    _webController = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..addJavaScriptChannel(
        'KurlyMapBridge',
        onMessageReceived: (msg) {
          try {
            final map = jsonDecode(msg.message);
            if (map is Map) {
              final lat = (map['lat'] as num?)?.toDouble();
              final lng = (map['lng'] as num?)?.toDouble();
              if (lat != null && lng != null && mounted) {
                setState(() {
                  _lat = lat;
                  _lng = lng;
                });
                _reverseGeocode(lat, lng);
              }
            }
          } catch (_) {}
        },
      )
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageFinished: (_) {
            if (mounted) {
              setState(() => _mapReady = true);
            }
          },
          onWebResourceError: (_) {
            if (mounted && !_mapReady) {
              setState(() => _mapLoadFailed = true);
            }
          },
        ),
      )
      ..loadHtmlString(_buildMapHtml(_lat, _lng));

    if (widget.initialLatitude == null && widget.initialLongitude == null) {
      if (_searchCtrl.text.isNotEmpty) {
        Future.microtask(() => _searchAddress(_searchCtrl.text, silent: true));
      } else {
        Future.microtask(() => _goToCurrentGps(silent: true));
      }
    } else {
      Future.microtask(() => _reverseGeocode(_lat, _lng));
    }
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  String _buildMapHtml(double lat, double lng) {
    return '''
<!DOCTYPE html>
<html>
<head>
  <meta name="viewport" content="width=device-width, initial-scale=1.0, maximum-scale=1.0, user-scalable=no" />
  <link rel="stylesheet" href="https://unpkg.com/leaflet@1.9.4/dist/leaflet.css" />
  <script src="https://unpkg.com/leaflet@1.9.4/dist/leaflet.js"></script>
  <style>
    html, body, #map { height: 100%; width: 100%; margin: 0; padding: 0; background: #efe9e3; }
    .hint {
      position: fixed; top: 10px; left: 50%; transform: translateX(-50%);
      z-index: 999; background: rgba(30,23,32,0.86); color: #fff;
      font-family: sans-serif; font-size: 12px; font-weight: 600;
      padding: 6px 12px; border-radius: 999px; white-space: nowrap;
      pointer-events: none;
    }
  </style>
</head>
<body>
  <div class="hint">Tap map or drag pin to exact salon location</div>
  <div id="map"></div>
  <script>
    var map = L.map('map', { zoomControl: true }).setView([$lat, $lng], 16);
    L.tileLayer('https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png', {
      maxZoom: 19,
      attribution: '&copy; OpenStreetMap'
    }).addTo(map);
    var marker = L.marker([$lat, $lng], { draggable: true }).addTo(map);
    function sendCoord(ll) {
      if (window.KurlyMapBridge) {
        KurlyMapBridge.postMessage(JSON.stringify({ lat: ll.lat, lng: ll.lng }));
      }
    }
    marker.on('dragend', function(e) { sendCoord(e.target.getLatLng()); });
    map.on('click', function(e) {
      marker.setLatLng(e.latlng);
      sendCoord(e.latlng);
    });
    window.moveToCoord = function(lat, lng, zoom) {
      marker.setLatLng([lat, lng]);
      map.setView([lat, lng], zoom || 16);
    };
  </script>
</body>
</html>
''';
  }

  Future<void> _moveMapTo(double lat, double lng) async {
    setState(() {
      _lat = lat;
      _lng = lng;
    });
    if (_mapReady) {
      try {
        await _webController.runJavaScript('window.moveToCoord($lat, $lng, 16);');
      } catch (_) {}
    }
    await _reverseGeocode(lat, lng);
  }

  Future<void> _reverseGeocode(double lat, double lng) async {
    try {
      final places = await placemarkFromCoordinates(lat, lng);
      if (!mounted || places.isEmpty) return;
      final p = places.first;
      final label = [
        p.street,
        p.subLocality,
        p.locality,
        p.administrativeArea,
        p.postalCode,
      ].where((e) => e != null && e.trim().isNotEmpty).join(', ');
      setState(() {
        _placemark = p;
        _resolvedLabel = label.isNotEmpty ? label : null;
      });
    } catch (_) {}
  }

  Future<void> _searchAddress(String query, {bool silent = false}) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return;

    // Also allow pasting coordinates or Google Maps URL directly in search box!
    final parsed = LocationLinkParser.tryParse(trimmed);
    if (parsed != null) {
      await _moveMapTo(parsed.latitude, parsed.longitude);
      return;
    }

    setState(() => _busy = true);
    try {
      final results = await locationFromAddress(trimmed);
      if (!mounted) return;
      if (results.isEmpty) {
        if (!silent) {
          AppSnackbar.showInfo(context, 'Location not found. Try a broader area.');
        }
      } else {
        await _moveMapTo(results.first.latitude, results.first.longitude);
      }
    } catch (e) {
      if (mounted && !silent) {
        AppSnackbar.showInfo(
          context,
          'Could not search address on device. Tap the map or use GPS.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _goToCurrentGps({bool silent = false}) async {
    setState(() => _busy = true);
    try {
      final enabled = await Geolocator.isLocationServiceEnabled();
      if (!enabled) {
        if (mounted && !silent) {
          AppSnackbar.showInfo(context, 'Please enable device GPS.');
        }
        return;
      }
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.denied ||
          perm == LocationPermission.deniedForever) {
        if (mounted && !silent) {
          AppSnackbar.showInfo(context, 'Location permission denied.');
        }
        return;
      }
      final pos = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
        timeLimit: const Duration(seconds: 8),
      );
      if (mounted) {
        await _moveMapTo(pos.latitude, pos.longitude);
      }
    } catch (e) {
      if (mounted && !silent) AppSnackbar.showError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _openGoogleMapsAndPaste() async {
    final pasteCtrl = TextEditingController();
    final parsed = await showDialog<LatLngPair>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Pick From Google Maps'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              '1. Open Google Maps, drop a pin on your salon & copy the link or coordinates.\n2. Paste it below to fill Latitude & Longitude.',
              style: TextStyle(fontSize: 13),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: () async {
                final uri = Uri.parse(
                  'https://www.google.com/maps/search/?api=1&query=$_lat,$_lng',
                );
                await launchUrl(uri, mode: LaunchMode.externalApplication);
              },
              icon: const Icon(Icons.map_outlined, size: 18),
              label: const Text('Open Google Maps App'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: pasteCtrl,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Paste Google Maps URL or "lat, lng"',
                hintText: 'https://maps.google.com/?q=12.9716,77.5946',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final coords = LocationLinkParser.tryParse(pasteCtrl.text);
              if (coords == null) {
                AppSnackbar.showError(
                  ctx,
                  'No valid coordinates found. Try "12.9716, 77.5946" or full Google Maps URL with coordinates.',
                );
                return;
              }
              Navigator.of(ctx).pop(coords);
            },
            child: const Text('Apply Coordinates'),
          ),
        ],
      ),
    );
    pasteCtrl.dispose();
    if (parsed != null) {
      await _moveMapTo(parsed.latitude, parsed.longitude);
    }
  }

  void _confirm() {
    final p = _placemark;
    final street = [p?.street, p?.subLocality]
        .where((e) => e != null && e.trim().isNotEmpty)
        .join(', ');
    Navigator.of(context).pop(
      PickedLocationResult(
        latitude: double.parse(_lat.toStringAsFixed(6)),
        longitude: double.parse(_lng.toStringAsFixed(6)),
        addressLine: street.isNotEmpty ? street : null,
        city: (p?.locality ?? '').trim().isNotEmpty ? p!.locality : null,
        state: (p?.administrativeArea ?? '').trim().isNotEmpty
            ? p!.administrativeArea
            : null,
        pincode: (p?.postalCode ?? '').trim().isNotEmpty ? p!.postalCode : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Choose Salon Location'),
        actions: [
          IconButton(
            tooltip: 'Google Maps Link',
            onPressed: _openGoogleMapsAndPaste,
            icon: const Icon(Icons.add_link_rounded),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 8, 14, 10),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchCtrl,
                    textInputAction: TextInputAction.search,
                    onSubmitted: _searchAddress,
                    decoration: InputDecoration(
                      hintText: 'Search address, area, city or paste lat,lng',
                      prefixIcon: const Icon(Icons.search_rounded),
                      suffixIcon: _busy
                          ? const Padding(
                              padding: EdgeInsets.all(12),
                              child: SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              ),
                            )
                          : IconButton(
                              onPressed: () => _searchAddress(_searchCtrl.text),
                              icon: const Icon(Icons.arrow_forward_rounded),
                            ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filledTonal(
                  tooltip: 'My GPS',
                  onPressed: _busy ? null : _goToCurrentGps,
                  icon: const Icon(Icons.my_location_rounded),
                ),
              ],
            ),
          ),
          Expanded(
            child: Stack(
              children: [
                if (_mapLoadFailed)
                  Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.map_outlined, size: 52),
                          const SizedBox(height: 12),
                          const Text(
                            'Interactive map tiles require internet access.\nYou can still search an address, use GPS, or pick coordinates via Google Maps.',
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 14),
                          Wrap(
                            spacing: 10,
                            runSpacing: 10,
                            alignment: WrapAlignment.center,
                            children: [
                              FilledButton.tonalIcon(
                                onPressed: _goToCurrentGps,
                                icon: const Icon(Icons.my_location_rounded),
                                label: const Text('Use GPS'),
                              ),
                              OutlinedButton.icon(
                                onPressed: _openGoogleMapsAndPaste,
                                icon: const Icon(Icons.map_rounded),
                                label: const Text('Google Maps'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  )
                else
                  WebViewWidget(controller: _webController),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 18),
            decoration: BoxDecoration(
              color: cs.surface,
              border: Border(top: BorderSide(color: cs.outlineVariant)),
            ),
            child: SafeArea(
              top: false,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.location_on_rounded,
                        color: AppColors.primary,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Lat: ${_lat.toStringAsFixed(6)}  •  Lng: ${_lng.toStringAsFixed(6)}',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            if (_resolvedLabel != null)
                              Text(
                                _resolvedLabel!,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                          ],
                        ),
                      ),
                      TextButton.icon(
                        onPressed: _openGoogleMapsAndPaste,
                        icon: const Icon(Icons.map_outlined, size: 17),
                        label: const Text('Google Maps'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  FilledButton.icon(
                    onPressed: _confirm,
                    icon: const Icon(Icons.check_rounded),
                    label: const Text('Use This Exact Location'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
