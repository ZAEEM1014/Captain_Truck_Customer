import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import '../../constants/app_colors.dart';
import '../../widgets/custom_animation.dart';
import '../../widgets/form_section_title.dart';
import '../../widgets/custom_dropdown_field.dart';
import '../../widgets/custom_selectable_field.dart';
import '../../widgets/gradient_button.dart';
import '../../widgets/success_popup.dart';
import '../../widgets/address_autocomplete_field.dart';
import '../../widgets/custom_popup.dart';
import '../../services/location_service.dart';
import '../../services/trip_service.dart';
import '../../services/auth_user_service.dart';
import '../../models/trip_model.dart';
import '../active_trips/active_trips_screen.dart';

class DispatchRequestScreen extends StatefulWidget {
  const DispatchRequestScreen({super.key});

  @override
  State<DispatchRequestScreen> createState() => _DispatchRequestScreenState();
}

class _DispatchRequestScreenState extends State<DispatchRequestScreen> {
  final TextEditingController _weightController = TextEditingController();
  final TextEditingController _numberOfTrucksController =
      TextEditingController();
  final TextEditingController _pickupAddressController =
      TextEditingController();
  final TextEditingController _dropOffAddressController =
      TextEditingController();
  final TextEditingController _additionalNotesController =
      TextEditingController();

  String selectedTruckType = 'Select Truck Type';
  bool _isLoading = false;
  bool _locationPermissionChecked = false;

  DateTime? _selectedDate;

  @override
  void initState() {
    super.initState();
    // Request location permission when the screen loads
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkLocationPermission();
    });
  }

  Future<void> _checkLocationPermission() async {
    if (_locationPermissionChecked) return;

    final result = await LocationService.checkLocationStatus();

    setState(() {
      _locationPermissionChecked = true;
    });

    if (!mounted) return;

    if (result['success']) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text(
            'Location access granted! You\'ll get better address suggestions.',
            style: TextStyle(fontFamily: 'Poppins'),
          ),
          backgroundColor: AppColors.success,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          duration: const Duration(seconds: 3),
        ),
      );
    } else if (result['needsPermissionRequest'] == true) {
      _showLocationPermissionDialog();
    } else if (result['needsSettings'] == true) {
      _showLocationSettingsDialog();
    } else if (result['needsServiceEnable'] == true) {
      _showLocationServiceDialog();
    }
  }

  void _showLocationPermissionDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Icon(Icons.location_on, color: AppColors.primary),
            SizedBox(width: 8),
            Text('Location Permission'),
          ],
        ),
        content: Text(
          'This app needs location access to provide better address suggestions and calculate accurate distances for your trips.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(
              'Skip',
              style: TextStyle(color: AppColors.textSecondary),
            ),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.of(context).pop();
              await _checkLocationPermission();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
            ),
            child: Text('Grant Permission'),
          ),
        ],
      ),
    );
  }

  void _showLocationSettingsDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('Location Permission'),
        content: Text(
          'Location permissions are permanently denied. Please enable them in app settings to get better address suggestions.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.of(context).pop();
              await LocationService.openAppSettings();
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
            child: Text('Open Settings'),
          ),
        ],
      ),
    );
  }

  void _showLocationServiceDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('Location Services'),
        content: Text(
          'Location services are disabled. Please enable them to get better address suggestions.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.of(context).pop();
              await LocationService.openLocationSettings();
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
            child: Text('Open Settings'),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _weightController.dispose();
    _numberOfTrucksController.dispose();
    _pickupAddressController.dispose();
    _dropOffAddressController.dispose();
    _additionalNotesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        elevation: 4,
        shadowColor: AppColors.primary.withOpacity(0.3),
        leading: IconButton(
          onPressed: () => Navigator.pop(context),
          icon: Container(
            margin: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              FontAwesomeIcons.arrowLeft,
              color: Colors.white,
              size: 18,
            ),
          ),
        ),
        title: const Text(
          'New Trip Request',
          style: TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 20,
            color: Colors.white,
            fontFamily: 'Poppins',
          ),
        ),
        centerTitle: true,
        actions: [
          Container(
            margin: const EdgeInsets.all(8),
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              FontAwesomeIcons.truck,
              color: Colors.white,
              size: 18,
            ),
          ),
        ],
      ),
      body: GestureDetector(
        onTap: () {
          // Dismiss keyboard and any active suggestions when tapping outside
          FocusScope.of(context).unfocus();
        },
        child: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20.0),
                  child: FadeSlideAnimation(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 10),
                        _buildFormSection(),
                        const SizedBox(height: 30),
                        GradientButton(
                          text: _isLoading
                              ? 'Creating Trip...'
                              : 'Create Trip Request',
                          onTap: _isLoading ? () {} : _handleCreateTrip,
                        ),
                        const SizedBox(height: 20), // Extra space at bottom
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFormSection() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(25),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 25,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Weight Field
          const FormSectionTitle(title: 'Weight (kg) *'),
          const SizedBox(height: 12),
          TextField(
            controller: _weightController,
            keyboardType: TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              hintText: 'Enter weight in kg (e.g., 2500)',
              prefixIcon: Icon(
                FontAwesomeIcons.weightScale,
                color: AppColors.textTertiary,
                size: 18,
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 16,
              ),
              filled: true,
              fillColor: AppColors.fieldBackground,
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Color(0xFFE0E0E0)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(
                  color: AppColors.primary,
                  width: 2,
                ),
              ),
            ),
            style: const TextStyle(fontSize: 16, color: AppColors.textPrimary),
          ),

          const SizedBox(height: 24),
          const FormSectionTitle(title: 'Trip Date *'),
          const SizedBox(height: 12),
          GestureDetector(
            onTap: () async {
              final now = DateTime.now();
              final picked = await showDatePicker(
                context: context,
                initialDate: now,
                firstDate: now,
                lastDate: now.add(const Duration(days: 365)),
                builder: (context, child) {
                  return Theme(
                    data: Theme.of(context).copyWith(
                      colorScheme: ColorScheme.light(
                        primary: AppColors.primary,
                        onPrimary: Colors.white,
                        onSurface: AppColors.textPrimary,
                      ),
                    ),
                    child: child!,
                  );
                },
              );
              if (picked != null) {
                setState(() {
                  _selectedDate = picked;
                });
              }
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
              decoration: BoxDecoration(
                color: AppColors.fieldBackground,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Color(0xFFE0E0E0)),
              ),
              child: Row(
                children: [
                  Icon(
                    FontAwesomeIcons.calendar,
                    color: AppColors.primary,
                    size: 18,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      _selectedDate == null
                          ? 'Select trip date'
                          : '${_selectedDate!.day.toString().padLeft(2, '0')}-${_selectedDate!.month.toString().padLeft(2, '0')}-${_selectedDate!.year}',
                      style: TextStyle(
                        fontSize: 16,
                        color: _selectedDate == null
                            ? AppColors.textSecondary
                            : AppColors.textPrimary,
                        fontFamily: 'Poppins',
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          const FormSectionTitle(title: 'Truck Type *'),
          const SizedBox(height: 12),
          CustomSelectableField(
            value: selectedTruckType == 'Select Truck Type'
                ? ''
                : selectedTruckType,
            hint: 'Select Truck Type',
            onTap: _showTruckTypeSelector,
          ),

          const SizedBox(height: 24),
          const FormSectionTitle(title: 'Number of Trucks *'),
          const SizedBox(height: 12),
          CustomDropdownField(
            value: _numberOfTrucksController.text,
            hint: 'Select number of trucks',
            items: ['1', '2', '3', '4', '5', '6', '7', '8', '9', '10+'],
            onChanged: (value) {
              setState(() {
                _numberOfTrucksController.text = value ?? '';
              });
            },
          ),

          const SizedBox(height: 24),
          const FormSectionTitle(title: 'Pickup Address *'),
          const SizedBox(height: 8),
          Text(
            'Start typing your address and select from suggestions',
            style: TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
              fontFamily: 'Poppins',
            ),
          ),
          const SizedBox(height: 8),
          AddressAutocompleteField(
            controller: _pickupAddressController,
            hint: 'Enter pickup location (e.g., DHA Phase 2, Karachi)',
            prefixIcon: FontAwesomeIcons.locationDot,
            onAddressSelected: (address) {
              // Address is already set in the controller
            },
          ),

          const SizedBox(height: 24),
          const FormSectionTitle(title: 'Drop-off Address *'),
          const SizedBox(height: 8),
          Text(
            'Start typing your destination and select from suggestions',
            style: TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
              fontFamily: 'Poppins',
            ),
          ),
          const SizedBox(height: 8),
          AddressAutocompleteField(
            controller: _dropOffAddressController,
            hint:
                'Enter destination location (e.g., Gulshan Block 15, Karachi)',
            prefixIcon: FontAwesomeIcons.locationPin,
            onAddressSelected: (address) {
              // Address is already set in the controller
            },
          ),

          const SizedBox(height: 24),
          const FormSectionTitle(title: 'Additional Notes'),
          const SizedBox(height: 12),
          TextField(
            controller: _additionalNotesController,
            maxLines: 4,
            decoration: InputDecoration(
              hintText: 'Describe your cargo, special requirements, etc.',
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 16,
              ),
              filled: true,
              fillColor: AppColors.fieldBackground,
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Color(0xFFE0E0E0)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(
                  color: AppColors.primary,
                  width: 2,
                ),
              ),
            ),
            style: const TextStyle(fontSize: 16, color: AppColors.textPrimary),
          ),

          const SizedBox(height: 16),
          Container(
            padding: EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.primary.withOpacity(0.05),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppColors.primary.withOpacity(0.2)),
            ),
            child: Row(
              children: [
                Icon(
                  FontAwesomeIcons.circleInfo,
                  color: AppColors.primary,
                  size: 16,
                ),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Distance will be calculated automatically. Trip ID and timestamp will be generated upon submission.',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.primary,
                      fontFamily: 'Poppins',
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showTruckTypeSelector() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
      ),
      builder: (context) {
        return Container(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Select Truck Type',
                style: TextStyle(
                  fontSize: 18,
                  color: AppColors.textPrimary,
                  fontFamily: 'Poppins',
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 20),
              ...TruckType.allTypes.map((type) {
                return ListTile(
                  title: Text(
                    type,
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  leading: Icon(
                    FontAwesomeIcons.truck,
                    color: AppColors.primary,
                    size: 18,
                  ),
                  onTap: () {
                    setState(() {
                      selectedTruckType = type;
                    });
                    Navigator.pop(context);
                  },
                );
              }),
            ],
          ),
        );
      },
    );
  }

  Future<void> _handleCreateTrip() async {
    if (!_validateForm()) return;

    setState(() => _isLoading = true);

    try {
      // Validate user is logged in
      if (!AuthUserService.isLoggedIn) {
        CustomPopup.showError(
          context,
          'Authentication Required',
          'Please log in to create a trip request.',
        );
        return;
      }

      // Validate weight input
      final weightText = _weightController.text.trim();
      if (weightText.isEmpty) {
        CustomPopup.showError(
          context,
          'Invalid Weight',
          'Please enter a valid weight in kg.',
        );
        return;
      }

      // Parse number of trucks
      String numberOfTrucksText = _numberOfTrucksController.text;
      int numberOfTrucks = 1;

      if (numberOfTrucksText.endsWith('+')) {
        numberOfTrucks =
            int.tryParse(
              numberOfTrucksText.substring(0, numberOfTrucksText.length - 1),
            ) ??
            1;
      } else {
        numberOfTrucks = int.tryParse(numberOfTrucksText) ?? 1;
      }

      // Validate date
      if (_selectedDate == null) {
        CustomPopup.showError(
          context,
          'Trip Date Required',
          'Please select a valid trip date.',
        );
        setState(() => _isLoading = false);
        return;
      }

      // Create trip request
      final result = await TripService.createTrip(
        weight: weightText,
        truckType: selectedTruckType,
        numberOfTrucks: numberOfTrucks,
        pickupAddress: _pickupAddressController.text.trim(),
        dropoffAddress: _dropOffAddressController.text.trim(),
        note: _additionalNotesController.text.trim().isEmpty
            ? null
            : _additionalNotesController.text.trim(),
        tripDate: _selectedDate,
      );

      if (!mounted) return;

      if (result['success']) {
        final trip = result['trip'] as TripModel;
        _showSuccessPopup(trip);
      } else {
        // Show specific error message from the service
        String errorMessage =
            result['message'] ??
            'An error occurred while creating your trip request.';

        // Provide helpful tips for common errors
        if (errorMessage.contains('pickup address coordinates')) {
          errorMessage +=
              '\n\nTip: Try selecting an address from the suggestions or be more specific with your location.';
        } else if (errorMessage.contains('drop-off address coordinates')) {
          errorMessage +=
              '\n\nTip: Try selecting an address from the suggestions or be more specific with your location.';
        } else if (errorMessage.contains('internet connection')) {
          errorMessage +=
              '\n\nTip: Please check your internet connection and try again.';
        }

        CustomPopup.showError(context, 'Failed to Create Trip', errorMessage);
      }
    } catch (e) {
      if (mounted) {
        CustomPopup.showError(
          context,
          'Error',
          'An unexpected error occurred. Please try again.',
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  bool _validateForm() {
    // Check weight
    final weightText = _weightController.text.trim();
    if (weightText.isEmpty) {
      showCustomPopup(
        context,
        graphic: Icon(
          FontAwesomeIcons.triangleExclamation,
          color: AppColors.error,
          size: 48,
        ),
        mainText: 'Weight Required',
        subText: 'Please enter a valid weight in kg',
      );
      return false;
    }

    // Check truck type
    if (selectedTruckType == 'Select Truck Type') {
      showCustomPopup(
        context,
        graphic: Icon(
          FontAwesomeIcons.triangleExclamation,
          color: AppColors.error,
          size: 48,
        ),
        mainText: 'Truck Type Required',
        subText: 'Please select a truck type',
      );
      return false;
    }

    // Check number of trucks
    if (_numberOfTrucksController.text.isEmpty) {
      showCustomPopup(
        context,
        graphic: Icon(
          FontAwesomeIcons.triangleExclamation,
          color: AppColors.error,
          size: 48,
        ),
        mainText: 'Number of Trucks Required',
        subText: 'Please select the number of trucks needed',
      );
      return false;
    }

    // Check pickup address
    final pickupAddress = _pickupAddressController.text.trim();
    if (pickupAddress.isEmpty) {
      showCustomPopup(
        context,
        graphic: Icon(
          FontAwesomeIcons.triangleExclamation,
          color: AppColors.error,
          size: 48,
        ),
        mainText: 'Pickup Address Required',
        subText: 'Please enter the pickup address',
      );
      return false;
    }

    // Validate pickup address format
    if (pickupAddress.length < 5) {
      showCustomPopup(
        context,
        graphic: Icon(
          FontAwesomeIcons.triangleExclamation,
          color: AppColors.error,
          size: 48,
        ),
        mainText: 'Invalid Pickup Address',
        subText:
            'Please enter a more specific pickup address with area/city name',
      );
      return false;
    }

    // Check dropoff address
    final dropoffAddress = _dropOffAddressController.text.trim();
    if (dropoffAddress.isEmpty) {
      showCustomPopup(
        context,
        graphic: Icon(
          FontAwesomeIcons.triangleExclamation,
          color: AppColors.error,
          size: 48,
        ),
        mainText: 'Drop-off Address Required',
        subText: 'Please enter the drop-off address',
      );
      return false;
    }

    // Validate dropoff address format
    if (dropoffAddress.length < 5) {
      showCustomPopup(
        context,
        graphic: Icon(
          FontAwesomeIcons.triangleExclamation,
          color: AppColors.error,
          size: 48,
        ),
        mainText: 'Invalid Drop-off Address',
        subText:
            'Please enter a more specific drop-off address with area/city name',
      );
      return false;
    }

    // Check if pickup and dropoff are different
    if (pickupAddress.toLowerCase() == dropoffAddress.toLowerCase()) {
      showCustomPopup(
        context,
        graphic: Icon(
          FontAwesomeIcons.triangleExclamation,
          color: AppColors.error,
          size: 48,
        ),
        mainText: 'Different Addresses Required',
        subText: 'Pickup and drop-off addresses must be different',
      );
      return false;
    }

    return true;
  }

  void _showSuccessPopup(TripModel trip) {
    SuccessPopup.show(
      context,
      title: 'Trip Request Created!',
      subtitle:
          'Your trip request ${trip.tripId} has been submitted successfully.\n\nDistance: ${trip.formattedDistance}\nStatus: Pending\n\nYou will be notified once a driver is assigned.',
      logoPath: 'assets/images/logo.png',
      icon: FontAwesomeIcons.truck,
      onOkPressed: () {
        Navigator.of(context).pop(); // Close success dialog
        Navigator.of(context).pop(); // Return to previous screen

        // Navigate to Active Trips screen to show the new request
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const ActiveTripsScreen()),
        );
      },
    );
  }
}
