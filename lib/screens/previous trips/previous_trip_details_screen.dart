import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../../constants/app_colors.dart';
import '../../models/trip_model.dart';
import '../../services/trip_service.dart';
import '../../services/driver_truck_service.dart';

class PreviousTripDetailsScreen extends StatefulWidget {
  final String tripId;

  const PreviousTripDetailsScreen({super.key, required this.tripId});

  @override
  State<PreviousTripDetailsScreen> createState() =>
      _PreviousTripDetailsScreenState();
}

class _PreviousTripDetailsScreenState extends State<PreviousTripDetailsScreen> {
  TripModel? trip;
  bool isLoading = true;

  // Store fetched driver and truck details
  Map<String, dynamic>? fetchedDriverDetails;
  Map<String, dynamic>? fetchedTruckDetails;

  @override
  void initState() {
    super.initState();
    _loadTripDetails();
  }

  Future<void> _loadTripDetails() async {
    try {
      final tripData = await TripService.getTripById(widget.tripId);

      // If trip has assigned IDs but no detailed info, fetch from Firebase
      Map<String, dynamic>? driverDetails;
      Map<String, dynamic>? truckDetails;

      // Fetch driver details if we have IDs but no driver name
      if (tripData?.assignedDriverIds != null &&
          tripData!.assignedDriverIds!.isNotEmpty &&
          tripData.driverName == null) {
        driverDetails = await DriverTruckService.getDriverDetails(
          tripData.assignedDriverIds!.first,
        );
      }

      // Fetch truck details if we have IDs but no truck number
      if (tripData?.assignedTruckIds != null &&
          tripData!.assignedTruckIds!.isNotEmpty &&
          tripData.truckNumber == null) {
        truckDetails = await DriverTruckService.getTruckDetails(
          tripData.assignedTruckIds!.first,
        );
      }

      setState(() {
        trip = tripData;
        fetchedDriverDetails = driverDetails;
        fetchedTruckDetails = truckDetails;
        isLoading = false;
      });
    } catch (e) {
      print('Error loading trip details: $e');
      setState(() {
        isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          backgroundColor: AppColors.primary,
          title: const Text(
            'Loading...',
            style: TextStyle(color: Colors.white),
          ),
        ),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (trip == null) {
      return Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          backgroundColor: AppColors.primary,
          title: const Text(
            'Trip Not Found',
            style: TextStyle(color: Colors.white),
          ),
        ),
        body: const Center(child: Text('Trip details could not be loaded.')),
      );
    }

    final pickup = trip!.pickupLat != null && trip!.pickupLng != null
        ? LatLng(trip!.pickupLat!, trip!.pickupLng!)
        : const LatLng(37.7749, -122.4194);
    final dropOff = trip!.dropoffLat != null && trip!.dropoffLng != null
        ? LatLng(trip!.dropoffLat!, trip!.dropoffLng!)
        : const LatLng(37.7849, -122.4094);

    final isCompleted = trip!.status.toLowerCase() == 'completed';
    final isCanceled = trip!.status.toLowerCase() == 'cancelled';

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
          'Trip Details',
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
            child: Icon(
              isCompleted
                  ? FontAwesomeIcons.checkCircle
                  : isCanceled
                  ? FontAwesomeIcons.xmark
                  : FontAwesomeIcons.clock,
              color: Colors.white,
              size: 18,
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            // Map Section (only show if not canceled)
            if (!isCanceled) _buildMapSection(pickup, dropOff),

            // Trip Details Card
            _buildTripDetailsCard(isCompleted, isCanceled),

            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildMapSection(LatLng pickup, LatLng dropOff) {
    return Container(
      height: 250,
      margin: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: FlutterMap(
          options: MapOptions(initialCenter: pickup, initialZoom: 12.0),
          children: [
            TileLayer(
              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              userAgentPackageName: 'com.example.customer_app',
            ),
            PolylineLayer(
              polylines: [
                Polyline(
                  points: [pickup, dropOff],
                  strokeWidth: 4.0,
                  color: AppColors.primary,
                ),
              ],
            ),
            MarkerLayer(
              markers: [
                Marker(
                  point: pickup,
                  width: 40,
                  height: 40,
                  child: Container(
                    decoration: BoxDecoration(
                      color: AppColors.success,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: Colors.white, width: 3),
                    ),
                    child: const Icon(
                      FontAwesomeIcons.locationDot,
                      color: Colors.white,
                      size: 16,
                    ),
                  ),
                ),
                Marker(
                  point: dropOff,
                  width: 40,
                  height: 40,
                  child: Container(
                    decoration: BoxDecoration(
                      color: AppColors.error,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: Colors.white, width: 3),
                    ),
                    child: const Icon(
                      FontAwesomeIcons.locationPin,
                      color: Colors.white,
                      size: 16,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTripDetailsCard(bool isCompleted, bool isCanceled) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 2,
                child: Text(
                  'Trip ID: ${trip!.tripId}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 18,
                    color: AppColors.textPrimary,
                    fontFamily: 'Poppins',
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Flexible(flex: 1, child: _buildStatusChip(trip!.status)),
            ],
          ),

          const SizedBox(height: 24),

          // Show cancellation details if canceled
          if (isCanceled) ...[
            _buildCancellationDetails(),
            const SizedBox(height: 20),
          ],

          _buildDetailRow(
            'Pick Up',
            trip!.pickupAddress,
            FontAwesomeIcons.locationDot,
            AppColors.success,
          ),

          const SizedBox(height: 20),

          _buildDetailRow(
            'Drop-Off',
            trip!.dropoffAddress,
            FontAwesomeIcons.locationPin,
            AppColors.error,
          ),

          const SizedBox(height: 20),

          Row(
            children: [
              Expanded(
                child: _buildDetailRow(
                  'Date',
                  '${trip!.createdAt.day.toString().padLeft(2, '0')}-${trip!.createdAt.month.toString().padLeft(2, '0')}-${trip!.createdAt.year}',
                  FontAwesomeIcons.calendar,
                  AppColors.primary,
                ),
              ),
              const SizedBox(width: 20),
              Expanded(
                child: _buildDetailRow(
                  'Time',
                  '${trip!.createdAt.hour.toString().padLeft(2, '0')}:${trip!.createdAt.minute.toString().padLeft(2, '0')}',
                  FontAwesomeIcons.clock,
                  AppColors.primary,
                ),
              ),
            ],
          ),

          if (isCompleted) ...[
            const SizedBox(height: 20),
            _buildCompletionDetails(),
          ],

          const SizedBox(height: 24),

          _buildDriverInformation(isCompleted, isCanceled),
        ],
      ),
    );
  }

  Widget _buildCancellationDetails() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.error.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.error.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(FontAwesomeIcons.xmark, color: AppColors.error, size: 16),
              const SizedBox(width: 8),
              const Text(
                'Trip Canceled',
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                  color: AppColors.error,
                  fontFamily: 'Poppins',
                ),
              ),
            ],
          ),
          if (trip!.status == 'cancelled' &&
              (trip!.cancellationReason != null || trip!.note != null)) ...[
            const SizedBox(height: 8),
            Text(
              'Reason: ${trip!.cancellationReason ?? trip!.note ?? 'No reason provided'}',
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textSecondary,
                fontFamily: 'Poppins',
              ),
            ),
          ],
          const SizedBox(height: 4),
          Text(
            'Canceled on: ${trip!.createdAt.day.toString().padLeft(2, '0')}-${trip!.createdAt.month.toString().padLeft(2, '0')}-${trip!.createdAt.year} at ${trip!.createdAt.hour.toString().padLeft(2, '0')}:${trip!.createdAt.minute.toString().padLeft(2, '0')}',
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
              fontFamily: 'Poppins',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCompletionDetails() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.success.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.success.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                FontAwesomeIcons.checkCircle,
                color: AppColors.success,
                size: 16,
              ),
              const SizedBox(width: 8),
              const Text(
                'Trip Completed Successfully',
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                  color: AppColors.success,
                  fontFamily: 'Poppins',
                ),
              ),
            ],
          ),
          if (trip!.completedAt != null) ...[
            const SizedBox(height: 8),
            Text(
              'Completed on: ${trip!.completedAt!.day.toString().padLeft(2, '0')}-${trip!.completedAt!.month.toString().padLeft(2, '0')}-${trip!.completedAt!.year} at ${trip!.completedAt!.hour.toString().padLeft(2, '0')}:${trip!.completedAt!.minute.toString().padLeft(2, '0')}',
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textSecondary,
                fontFamily: 'Poppins',
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildDriverInformation(bool isCompleted, bool isCanceled) {
    // Check if driver/truck info is available for any trip (including canceled)
    final hasDriverInfo =
        trip!.driverName != null ||
        trip!.driverPhone != null ||
        trip!.driverEmail != null ||
        trip!.driverLicenseNumber != null ||
        trip!.truckNumber != null ||
        trip!.truckPlateNumber != null ||
        trip!.truckModel != null ||
        (trip!.assignedDriverIds != null &&
            trip!.assignedDriverIds!.isNotEmpty) ||
        (trip!.assignedTruckIds != null && trip!.assignedTruckIds!.isNotEmpty);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Driver Information',
          style: TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 16,
            color: AppColors.textPrimary,
            fontFamily: 'Poppins',
          ),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.fieldBackground,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey.shade300),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Handle multiple drivers and trucks like main trip details screen
              if (hasDriverInfo) ...[
                // Check if we have multiple drivers
                if (trip!.assignedDriverIds != null &&
                    trip!.assignedDriverIds!.length > 1) ...[
                  // Multiple drivers - show primary details + count
                  if (trip!.driverName != null ||
                      fetchedDriverDetails != null) ...[
                    _buildDriverDetailRow(
                      'Primary Driver',
                      trip!.driverName ??
                          fetchedDriverDetails?['driverName'] ??
                          'Unknown Driver',
                      FontAwesomeIcons.user,
                    ),
                    const SizedBox(height: 12),
                    if (trip!.driverPhone != null ||
                        fetchedDriverDetails?['driverPhone'] != null) ...[
                      _buildDriverDetailRow(
                        'Driver Phone',
                        trip!.driverPhone ??
                            fetchedDriverDetails?['driverPhone'] ??
                            '',
                        FontAwesomeIcons.phone,
                      ),
                      const SizedBox(height: 12),
                    ],
                    if (trip!.driverEmail != null ||
                        fetchedDriverDetails?['driverEmail'] != null) ...[
                      _buildDriverDetailRow(
                        'Driver Email',
                        trip!.driverEmail ??
                            fetchedDriverDetails?['driverEmail'] ??
                            '',
                        FontAwesomeIcons.envelope,
                      ),
                      const SizedBox(height: 12),
                    ],
                    if (trip!.driverLicenseNumber != null ||
                        fetchedDriverDetails?['driverLicenseNumber'] !=
                            null) ...[
                      _buildDriverDetailRow(
                        'License Number',
                        trip!.driverLicenseNumber ??
                            fetchedDriverDetails?['driverLicenseNumber'] ??
                            '',
                        FontAwesomeIcons.idCard,
                      ),
                      const SizedBox(height: 12),
                    ],
                  ],
                  _buildDriverDetailRow(
                    'Total Drivers Assigned',
                    '${trip!.assignedDriverIds!.length} drivers assigned for this trip',
                    FontAwesomeIcons.users,
                  ),
                  const SizedBox(height: 12),
                ] else ...[
                  // Single driver - show all details (from trip model or fetched from Firebase)
                  if (trip!.driverName != null ||
                      fetchedDriverDetails != null) ...[
                    _buildDriverDetailRow(
                      'Driver Name',
                      trip!.driverName ??
                          fetchedDriverDetails?['driverName'] ??
                          'Unknown Driver',
                      FontAwesomeIcons.user,
                    ),
                    const SizedBox(height: 12),

                    if (trip!.driverPhone != null ||
                        fetchedDriverDetails?['driverPhone'] != null) ...[
                      _buildDriverDetailRow(
                        'Driver Phone',
                        trip!.driverPhone ??
                            fetchedDriverDetails?['driverPhone'] ??
                            '',
                        FontAwesomeIcons.phone,
                      ),
                      const SizedBox(height: 12),
                    ],

                    if (trip!.driverEmail != null ||
                        fetchedDriverDetails?['driverEmail'] != null) ...[
                      _buildDriverDetailRow(
                        'Driver Email',
                        trip!.driverEmail ??
                            fetchedDriverDetails?['driverEmail'] ??
                            '',
                        FontAwesomeIcons.envelope,
                      ),
                      const SizedBox(height: 12),
                    ],

                    if (trip!.driverLicenseNumber != null ||
                        fetchedDriverDetails?['driverLicenseNumber'] !=
                            null) ...[
                      _buildDriverDetailRow(
                        'License Number',
                        trip!.driverLicenseNumber ??
                            fetchedDriverDetails?['driverLicenseNumber'] ??
                            '',
                        FontAwesomeIcons.idCard,
                      ),
                      const SizedBox(height: 12),
                    ],
                  ] else if (trip!.assignedDriverIds != null &&
                      trip!.assignedDriverIds!.isNotEmpty) ...[
                    // Show fetched details if available, otherwise show fallback
                    if (fetchedDriverDetails != null) ...[
                      _buildDriverDetailRow(
                        'Driver Name',
                        fetchedDriverDetails?['driverName'] ?? 'Unknown Driver',
                        FontAwesomeIcons.user,
                      ),
                      const SizedBox(height: 12),

                      if (fetchedDriverDetails?['driverPhone'] != null) ...[
                        _buildDriverDetailRow(
                          'Driver Phone',
                          fetchedDriverDetails!['driverPhone'],
                          FontAwesomeIcons.phone,
                        ),
                        const SizedBox(height: 12),
                      ],

                      if (fetchedDriverDetails?['driverEmail'] != null) ...[
                        _buildDriverDetailRow(
                          'Driver Email',
                          fetchedDriverDetails!['driverEmail'],
                          FontAwesomeIcons.envelope,
                        ),
                        const SizedBox(height: 12),
                      ],

                      if (fetchedDriverDetails?['driverLicenseNumber'] !=
                          null) ...[
                        _buildDriverDetailRow(
                          'License Number',
                          fetchedDriverDetails!['driverLicenseNumber'],
                          FontAwesomeIcons.idCard,
                        ),
                        const SizedBox(height: 12),
                      ],
                    ] else ...[
                      // Final fallback if no details available at all
                      _buildDriverDetailRow(
                        'Assigned Driver',
                        'Driver Assigned',
                        FontAwesomeIcons.users,
                      ),
                      const SizedBox(height: 12),
                    ],
                  ],
                ],
              ],

              // Truck Information - Apply same logic
              if (trip!.truckNumber != null ||
                  trip!.truckPlateNumber != null ||
                  trip!.truckModel != null ||
                  (trip!.assignedTruckIds != null &&
                      trip!.assignedTruckIds!.isNotEmpty)) ...[
                // Check if we have multiple trucks
                if (trip!.assignedTruckIds != null &&
                    trip!.assignedTruckIds!.length > 1) ...[
                  // Multiple trucks - show primary details + count
                  if (trip!.truckNumber != null ||
                      fetchedTruckDetails != null) ...[
                    _buildDriverDetailRow(
                      'Primary Truck',
                      trip!.truckNumber ??
                          fetchedTruckDetails?['truckNumber'] ??
                          'Unknown',
                      FontAwesomeIcons.truck,
                    ),
                    const SizedBox(height: 12),
                    if (trip!.truckPlateNumber != null ||
                        fetchedTruckDetails?['truckPlateNumber'] != null) ...[
                      _buildDriverDetailRow(
                        'Plate Number',
                        trip!.truckPlateNumber ??
                            fetchedTruckDetails?['truckPlateNumber'] ??
                            '',
                        FontAwesomeIcons.rectangleList,
                      ),
                      const SizedBox(height: 12),
                    ],
                    if (trip!.truckModel != null ||
                        fetchedTruckDetails?['truckModel'] != null) ...[
                      _buildDriverDetailRow(
                        'Truck Model',
                        trip!.truckModel ??
                            fetchedTruckDetails?['truckModel'] ??
                            '',
                        FontAwesomeIcons.wrench,
                      ),
                      const SizedBox(height: 12),
                    ],
                  ],
                  _buildDriverDetailRow(
                    'Total Trucks Assigned',
                    '${trip!.assignedTruckIds!.length} trucks assigned for this trip',
                    FontAwesomeIcons.truck,
                  ),
                ] else ...[
                  // Single truck - show all details (from trip model or fetched from Firebase)
                  if (trip!.truckNumber != null ||
                      trip!.truckPlateNumber != null ||
                      fetchedTruckDetails != null) ...[
                    _buildDriverDetailRow(
                      'Truck Number',
                      trip!.truckNumber ??
                          fetchedTruckDetails?['truckNumber'] ??
                          'Unknown',
                      FontAwesomeIcons.truck,
                    ),
                    const SizedBox(height: 12),

                    if (trip!.truckPlateNumber != null ||
                        fetchedTruckDetails?['truckPlateNumber'] != null) ...[
                      _buildDriverDetailRow(
                        'Plate Number',
                        trip!.truckPlateNumber ??
                            fetchedTruckDetails?['truckPlateNumber'] ??
                            '',
                        FontAwesomeIcons.rectangleList,
                      ),
                      const SizedBox(height: 12),
                    ],

                    if (trip!.truckModel != null ||
                        fetchedTruckDetails?['truckModel'] != null) ...[
                      _buildDriverDetailRow(
                        'Truck Model',
                        trip!.truckModel ??
                            fetchedTruckDetails?['truckModel'] ??
                            '',
                        FontAwesomeIcons.wrench,
                      ),
                      const SizedBox(height: 12),
                    ],
                  ] else if (trip!.assignedTruckIds != null &&
                      trip!.assignedTruckIds!.isNotEmpty) ...[
                    // Show fetched truck details if available, otherwise show fallback
                    if (fetchedTruckDetails != null) ...[
                      _buildDriverDetailRow(
                        'Truck Number',
                        fetchedTruckDetails?['truckNumber'] ?? 'Unknown',
                        FontAwesomeIcons.truck,
                      ),
                      const SizedBox(height: 12),

                      if (fetchedTruckDetails?['truckPlateNumber'] != null) ...[
                        _buildDriverDetailRow(
                          'Plate Number',
                          fetchedTruckDetails!['truckPlateNumber'],
                          FontAwesomeIcons.rectangleList,
                        ),
                        const SizedBox(height: 12),
                      ],

                      if (fetchedTruckDetails?['truckModel'] != null) ...[
                        _buildDriverDetailRow(
                          'Truck Model',
                          fetchedTruckDetails!['truckModel'],
                          FontAwesomeIcons.wrench,
                        ),
                        const SizedBox(height: 12),
                      ],
                    ] else ...[
                      // Final fallback if no details available at all
                      _buildDriverDetailRow(
                        'Assigned Truck',
                        '1 truck assigned',
                        FontAwesomeIcons.truck,
                      ),
                      const SizedBox(height: 12),
                    ],
                  ],
                ],
              ] else ...[
                // No assignment information available
                _buildDriverDetailRow(
                  'Status',
                  isCanceled
                      ? 'Trip was canceled before assignment'
                      : 'Not assigned',
                  FontAwesomeIcons.userClock,
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildDriverDetailRow(String label, String value, IconData icon) {
    return Row(
      children: [
        Icon(icon, color: AppColors.primary, size: 16),
        const SizedBox(width: 8),
        Text(
          '$label: ',
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: AppColors.textSecondary,
            fontFamily: 'Poppins',
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(
              fontSize: 14,
              color: AppColors.textPrimary,
              fontFamily: 'Poppins',
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildStatusChip(String status) {
    Color statusColor;
    switch (status.toLowerCase()) {
      case 'completed':
        statusColor = AppColors.success;
        break;
      case 'canceled':
        statusColor = AppColors.error;
        break;
      default:
        statusColor = AppColors.textSecondary;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: statusColor.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: statusColor),
      ),
      child: Text(
        status,
        style: TextStyle(
          color: statusColor,
          fontSize: 12,
          fontWeight: FontWeight.w600,
          fontFamily: 'Poppins',
        ),
      ),
    );
  }

  Widget _buildDetailRow(
    String title,
    String value,
    IconData icon,
    Color iconColor,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 14,
            color: AppColors.textSecondary,
            fontFamily: 'Poppins',
          ),
        ),
        const SizedBox(height: 4),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: iconColor, size: 16),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                value,
                style: const TextStyle(
                  fontSize: 14,
                  color: AppColors.textPrimary,
                  fontFamily: 'Poppins',
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
