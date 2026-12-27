import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:kurly_saloon/core/utils/validators.dart';
import 'package:kurly_saloon/core/widgets/app_snackbar.dart';
import 'package:kurly_saloon/core/widgets/map_location_picker_screen.dart';

class LocationPickerFields extends StatefulWidget {
  const LocationPickerFields({
    super.key,
    required this.latController,
    required this.lngController,
    this.addressController,
    this.cityController,
    this.stateController,
    this.pincodeController,
    this.requiredCoordinates = true,
  });

  final TextEditingController latController;
  final TextEditingController lngController;
  final TextEditingController? addressController;
  final TextEditingController? cityController;
  final TextEditingController? stateController;
  final TextEditingController? pincodeController;
  final bool requiredCoordinates;

  @override
  State<LocationPickerFields> createState() => _LocationPickerFieldsState();
}

class _LocationPickerFieldsState extends State<LocationPickerFields> {
  bool _detectingGps = false;

  Future<void> _fillGps() async {
    setState(() => _detectingGps = true);
    try {
      final enabled = await Geolocator.isLocationServiceEnabled();
      if (!enabled) {
        if (mounted) {
          AppSnackbar.showInfo(
            context,
            'GPS is turned off — tap Choose on Map or enter coordinates.',
          );
        }
        return;
      }
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.denied ||
          perm == LocationPermission.deniedForever) {
        if (mounted) {
          AppSnackbar.showInfo(
            context,
            'Location permission denied — tap Choose on Map.',
          );
        }
        return;
      }
      final pos = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
        timeLimit: const Duration(seconds: 8),
      );
      widget.latController.text = pos.latitude.toStringAsFixed(6);
      widget.lngController.text = pos.longitude.toStringAsFixed(6);
    } catch (e) {
      if (mounted) AppSnackbar.showError(context, e);
    } finally {
      if (mounted) setState(() => _detectingGps = false);
    }
  }

  Future<void> _openMapPicker() async {
    final initialLat = double.tryParse(widget.latController.text.trim());
    final initialLng = double.tryParse(widget.lngController.text.trim());
    final initialQuery = [
      widget.addressController?.text.trim(),
      widget.cityController?.text.trim(),
      widget.stateController?.text.trim(),
      widget.pincodeController?.text.trim(),
    ].where((s) => s != null && s.isNotEmpty).join(', ');

    final picked = await Navigator.of(context).push<PickedLocationResult>(
      MaterialPageRoute<PickedLocationResult>(
        builder: (_) => MapLocationPickerScreen(
          initialLatitude: initialLat,
          initialLongitude: initialLng,
          initialQuery: initialQuery,
        ),
      ),
    );
    if (picked == null || !mounted) return;

    widget.latController.text = picked.latitude.toStringAsFixed(6);
    widget.lngController.text = picked.longitude.toStringAsFixed(6);

    // Fill blank address fields automatically from reverse geocoding
    if (widget.addressController != null &&
        widget.addressController!.text.trim().isEmpty &&
        picked.addressLine != null) {
      widget.addressController!.text = picked.addressLine!;
    }
    if (widget.cityController != null &&
        widget.cityController!.text.trim().isEmpty &&
        picked.city != null) {
      widget.cityController!.text = picked.city!;
    }
    if (widget.stateController != null &&
        widget.stateController!.text.trim().isEmpty &&
        picked.state != null) {
      widget.stateController!.text = picked.state!;
    }
    if (widget.pincodeController != null &&
        widget.pincodeController!.text.trim().isEmpty &&
        picked.pincode != null &&
        Validators.pincode(picked.pincode) == null) {
      widget.pincodeController!.text = picked.pincode!;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: TextFormField(
                controller: widget.latController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                  signed: true,
                ),
                validator: (v) => Validators.latitude(
                  v,
                  allowEmpty: !widget.requiredCoordinates,
                ),
                decoration: const InputDecoration(
                  labelText: 'Latitude (-90..90)',
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: TextFormField(
                controller: widget.lngController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                  signed: true,
                ),
                validator: (v) => Validators.longitude(
                  v,
                  allowEmpty: !widget.requiredCoordinates,
                ),
                decoration: const InputDecoration(
                  labelText: 'Longitude (-180..180)',
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: [
            FilledButton.tonalIcon(
              onPressed: _openMapPicker,
              icon: const Icon(Icons.map_rounded, size: 17),
              label: const Text('Choose on Map / Google Maps'),
            ),
            OutlinedButton.icon(
              onPressed: _detectingGps ? null : _fillGps,
              icon: _detectingGps
                  ? const SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.my_location_rounded, size: 17),
              label: const Text('Use GPS'),
            ),
          ],
        ),
      ],
    );
  }
}
