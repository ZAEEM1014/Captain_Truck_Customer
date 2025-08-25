import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../../constants/app_colors.dart';
import '../../models/trip_model.dart';
import '../../models/user_model.dart';
import '../../services/trip_service.dart';
import '../../services/driver_truck_service.dart';

class TripDetailsScreen extends StatefulWidget {
  final String tripId;
  final String? status;
  final String? pickupAddress;
  final String? dropOffAddress;
  final DateTime? date;
  final String? time;

  const TripDetailsScreen({
    super.key,
    required this.tripId,
    this.status,
    this.pickupAddress,
    this.dropOffAddress,
    this.date,
    this.time,
  });

  @override
  State<TripDetailsScreen> createState() => _TripDetailsScreenState();
}

class _TripDetailsScreenState extends State<TripDetailsScreen> {
  TripModel? trip;
  UserModel? customer;
  bool isLoading = true;
  String? error;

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
      setState(() {
        isLoading = true;
        error = null;
      });

      // Load trip details
      final tripResult = await TripService.getTripById(widget.tripId);
      if (tripResult == null) {
        throw Exception('Trip not found');
      }

      // If trip has assigned IDs but no detailed info, fetch from Firebase
      Map<String, dynamic>? driverDetails;
      Map<String, dynamic>? truckDetails;

      // Fetch driver details if we have IDs but no driver name
      if (tripResult.assignedDriverIds != null &&
          tripResult.assignedDriverIds!.isNotEmpty &&
          tripResult.driverName == null) {
        driverDetails = await DriverTruckService.getDriverDetails(
          tripResult.assignedDriverIds!.first,
        );
      }

      // Fetch truck details if we have IDs but no truck number
      if (tripResult.assignedTruckIds != null &&
          tripResult.assignedTruckIds!.isNotEmpty &&
          tripResult.truckNumber == null) {
        truckDetails = await DriverTruckService.getTruckDetails(
          tripResult.assignedTruckIds!.first,
        );
      }

      setState(() {
        trip = tripResult;
        fetchedDriverDetails = driverDetails;
        fetchedTruckDetails = truckDetails;
        isLoading = false;
      });
    } catch (e) {
      setState(() {
        error = e.toString();
        isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        elevation: 0,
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
      ),
      body: isLoading
          ? _buildLoadingState()
          : error != null
          ? _buildErrorState()
          : trip != null
          ? _buildTripDetails()
          : _buildErrorState(),
    );
  }

  Widget _buildLoadingState() {
    return Center(
      child: CircularProgressIndicator(
        color: AppColors.primary,
        strokeWidth: 2,
      ),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            FontAwesomeIcons.triangleExclamation,
            color: AppColors.error,
            size: 48,
          ),
          const SizedBox(height: 16),
          Text(
            error ?? 'Failed to load trip details',
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 18,
              color: AppColors.textPrimary,
              fontFamily: 'Poppins',
            ),
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: _loadTripDetails,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
            ),
            child: const Text('Retry'),
          ),
        ],
      ),
    );
  }

  Widget _buildTripDetails() {
    if (trip == null) return _buildErrorState();

    // Use stored coordinates from trip, or fallback to default coordinates
    final pickup = trip!.pickupLat != null && trip!.pickupLng != null
        ? LatLng(trip!.pickupLat!, trip!.pickupLng!)
        : const LatLng(37.7749, -122.4194); // San Francisco default

    final dropOff = trip!.dropoffLat != null && trip!.dropoffLng != null
        ? LatLng(trip!.dropoffLat!, trip!.dropoffLng!)
        : const LatLng(37.7849, -122.4094); // San Francisco default

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Trip ID and Status Card
            _buildTripHeaderCard(),
            const SizedBox(height: 20),
            // Trip Information Card
            _buildTripInfoCard(),
            const SizedBox(height: 20),
            // Map Section
            _buildMapSection(pickup, dropOff),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildTripHeaderCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Trip ID: ${trip!.tripId}',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                    fontFamily: 'Poppins',
                  ),
                ),
              ),
              _buildStatusChip(trip!.status),
            ],
          ),
          const SizedBox(height: 16),
          _buildDetailRow(
            FontAwesomeIcons.locationDot,
            'Pickup Address',
            trip!.pickupAddress,
          ),
          const SizedBox(height: 12),
          _buildDetailRow(
            FontAwesomeIcons.mapPin,
            'Drop-off Address',
            trip!.dropoffAddress,
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _buildDetailRow(
                  FontAwesomeIcons.calendar,
                  'Date',
                  _formatDate(trip!.createdAt),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _buildDetailRow(
                  FontAwesomeIcons.clock,
                  'Time',
                  _formatTime(trip!.createdAt),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTripInfoCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Trip Information',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
              fontFamily: 'Poppins',
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _buildInfoCard(
                  FontAwesomeIcons.weightHanging,
                  'Weight',
                  trip!.formattedWeight,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildInfoCard(
                  FontAwesomeIcons.truck,
                  'Truck Type',
                  trip!.truckType,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _buildInfoCard(
                  FontAwesomeIcons.hashtag,
                  'No. of Trucks',
                  trip!.numberOfTrucks.toString(),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildInfoCard(
                  FontAwesomeIcons.route,
                  'Distance',
                  trip!.formattedDistance,
                ),
              ),
            ],
          ),
          // Show note or cancellation reason
          if (trip!.isCancelled &&
              (trip!.cancellationReason != null &&
                  trip!.cancellationReason!.isNotEmpty)) ...[
            const SizedBox(height: 16),
            _buildDetailRow(
              FontAwesomeIcons.xmark,
              'Cancellation Reason',
              trip!.cancellationReason!,
            ),
          ] else if (trip!.note != null && trip!.note!.isNotEmpty) ...[
            const SizedBox(height: 16),
            _buildDetailRow(FontAwesomeIcons.noteSticky, 'Note', trip!.note!),
          ],

          // Driver and Truck Assignment Details (show for all assigned trips including canceled)
          if (trip!.isAssigned ||
              trip!.isInProgress ||
              trip!.isCompleted ||
              trip!.isCancelled) ...[
            const SizedBox(height: 20),
            _buildAssignmentDetails(),
          ],
        ],
      ),
    );
  }

  Widget _buildMapSection(LatLng pickup, LatLng dropOff) {
    // Calculate center point between pickup and dropoff for better map view
    final centerLat = (pickup.latitude + dropOff.latitude) / 2;
    final centerLng = (pickup.longitude + dropOff.longitude) / 2;
    final center = LatLng(centerLat, centerLng);

    // Calculate appropriate zoom level based on distance
    final distance = const Distance().as(LengthUnit.Kilometer, pickup, dropOff);
    double zoom = 10;
    if (distance < 5) {
      zoom = 14;
    } else if (distance < 20)
      zoom = 12;
    else if (distance < 100)
      zoom = 10;
    else
      zoom = 8;

    return Container(
      height: 300,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: FlutterMap(
          options: MapOptions(initialCenter: center, initialZoom: zoom),
          children: [
            TileLayer(
              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              userAgentPackageName: 'com.customer.app',
            ),
            MarkerLayer(
              markers: [
                // Pickup marker
                Marker(
                  point: pickup,
                  width: 50,
                  height: 50,
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.green,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.green.withOpacity(0.5),
                          blurRadius: 6,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: const Icon(
                      FontAwesomeIcons.locationDot,
                      color: Colors.white,
                      size: 22,
                    ),
                  ),
                ),
                // Dropoff marker
                Marker(
                  point: dropOff,
                  width: 50,
                  height: 50,
                  child: Container(
                    decoration: BoxDecoration(
                      color: AppColors.error,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.error.withOpacity(0.5),
                          blurRadius: 6,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: const Icon(
                      FontAwesomeIcons.mapPin,
                      color: Colors.white,
                      size: 22,
                    ),
                  ),
                ),
              ],
            ),
            // Draw a line between pickup and dropoff
            PolylineLayer(
              polylines: [
                Polyline(
                  points: [pickup, dropOff],
                  strokeWidth: 3.0,
                  color: AppColors.primary,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusChip(String status) {
    Color backgroundColor;
    Color textColor;

    switch (status.toLowerCase()) {
      case 'pending':
        backgroundColor = Colors.orange.withOpacity(0.1);
        textColor = Colors.orange;
        break;
      case 'assigned':
        backgroundColor = Colors.blue.withOpacity(0.1);
        textColor = Colors.blue;
        break;
      case 'in-progress':
        backgroundColor = AppColors.primary.withOpacity(0.1);
        textColor = AppColors.primary;
        break;
      case 'completed':
        backgroundColor = Colors.green.withOpacity(0.1);
        textColor = Colors.green;
        break;
      case 'cancelled':
        backgroundColor = AppColors.error.withOpacity(0.1);
        textColor = AppColors.error;
        break;
      default:
        backgroundColor = Colors.grey.withOpacity(0.1);
        textColor = Colors.grey;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        status.toUpperCase(),
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: textColor,
          fontFamily: 'Poppins',
        ),
      ),
    );
  }

  Widget _buildDetailRow(IconData icon, String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 16, color: AppColors.primary),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textSecondary,
                  fontFamily: 'Poppins',
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                  fontFamily: 'Poppins',
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildInfoCard(IconData icon, String label, String value) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.primary.withOpacity(0.1), width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: AppColors.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textSecondary,
                    fontFamily: 'Poppins',
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
              fontFamily: 'Poppins',
            ),
          ),
        ],
      ),
    );
  }

  String _formatTime(DateTime dateTime) {
    final hour = dateTime.hour.toString().padLeft(2, '0');
    final minute = dateTime.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }

  String _formatDate(DateTime dateTime) {
    return '${dateTime.day.toString().padLeft(2, '0')}-${dateTime.month.toString().padLeft(2, '0')}-${dateTime.year}';
  }

  // Build assignment details section - enhanced for multiple drivers/trucks
  Widget _buildAssignmentDetails() {
    // Handle multiple drivers and trucks
    final hasMultipleDrivers =
        trip!.assignedDriverIds != null && trip!.assignedDriverIds!.length > 1;
    final hasMultipleTrucks =
        trip!.assignedTruckIds != null && trip!.assignedTruckIds!.length > 1;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.primary.withOpacity(0.2)),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                FontAwesomeIcons.userCheck,
                color: AppColors.primary,
                size: 20,
              ),
              const SizedBox(width: 12),
              Text(
                'Assignment Details',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                  fontFamily: 'Poppins',
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Driver Information - Support multiple drivers
          if (trip!.driverName != null ||
              (trip!.assignedDriverIds != null &&
                  trip!.assignedDriverIds!.isNotEmpty)) ...[
            // Single driver display
            if (!hasMultipleDrivers) ...[
              _buildDetailRow(
                FontAwesomeIcons.user,
                'Driver Name',
                trip!.driverName ??
                    fetchedDriverDetails?['driverName'] ??
                    'Driver Assigned',
              ),
              const SizedBox(height: 8),

              if (trip!.driverPhone != null ||
                  fetchedDriverDetails?['driverPhone'] != null) ...[
                _buildDetailRow(
                  FontAwesomeIcons.phone,
                  'Driver Phone',
                  trip!.driverPhone ??
                      fetchedDriverDetails?['driverPhone'] ??
                      '',
                ),
                const SizedBox(height: 8),
              ],

              if (trip!.driverEmail != null ||
                  fetchedDriverDetails?['driverEmail'] != null) ...[
                _buildDetailRow(
                  FontAwesomeIcons.envelope,
                  'Driver Email',
                  trip!.driverEmail ??
                      fetchedDriverDetails?['driverEmail'] ??
                      '',
                ),
                const SizedBox(height: 8),
              ],

              if (trip!.driverLicenseNumber != null ||
                  fetchedDriverDetails?['driverLicenseNumber'] != null) ...[
                _buildDetailRow(
                  FontAwesomeIcons.idCard,
                  'License Number',
                  trip!.driverLicenseNumber ??
                      fetchedDriverDetails?['driverLicenseNumber'] ??
                      '',
                ),
                const SizedBox(height: 8),
              ],
            ] else ...[
              // Multiple drivers display - show count and any available details
              if (trip!.driverName != null || fetchedDriverDetails != null) ...[
                _buildDetailRow(
                  FontAwesomeIcons.user,
                  'Primary Driver',
                  trip!.driverName ??
                      fetchedDriverDetails?['driverName'] ??
                      'Unknown Driver',
                ),
                const SizedBox(height: 8),
                if (trip!.driverPhone != null ||
                    fetchedDriverDetails?['driverPhone'] != null) ...[
                  _buildDetailRow(
                    FontAwesomeIcons.phone,
                    'Driver Phone',
                    trip!.driverPhone ??
                        fetchedDriverDetails?['driverPhone'] ??
                        '',
                  ),
                  const SizedBox(height: 8),
                ],
              ],
              _buildDetailRow(
                FontAwesomeIcons.users,
                'Total Drivers Assigned',
                '${trip!.assignedDriverIds!.length} drivers assigned for this trip',
              ),
              const SizedBox(height: 8),
            ],

            const SizedBox(height: 4),
          ],

          // Truck Information - Support multiple trucks, exclude truck IDs
          if (trip!.truckNumber != null ||
              trip!.truckModel != null ||
              trip!.truckPlateNumber != null ||
              (trip!.assignedTruckIds != null &&
                  trip!.assignedTruckIds!.isNotEmpty)) ...[
            // Single truck display
            if (!hasMultipleTrucks) ...[
              if (trip!.truckNumber != null ||
                  fetchedTruckDetails?['truckNumber'] != null) ...[
                _buildDetailRow(
                  FontAwesomeIcons.truck,
                  'Truck Number',
                  trip!.truckNumber ??
                      fetchedTruckDetails?['truckNumber'] ??
                      '',
                ),
                const SizedBox(height: 8),
              ],

              if (trip!.truckPlateNumber != null ||
                  fetchedTruckDetails?['truckPlateNumber'] != null) ...[
                _buildDetailRow(
                  FontAwesomeIcons.rectangleList,
                  'Plate Number',
                  trip!.truckPlateNumber ??
                      fetchedTruckDetails?['truckPlateNumber'] ??
                      '',
                ),
                const SizedBox(height: 8),
              ],

              if (trip!.truckModel != null ||
                  fetchedTruckDetails?['truckModel'] != null) ...[
                _buildDetailRow(
                  FontAwesomeIcons.cogs,
                  'Truck Model',
                  trip!.truckModel ?? fetchedTruckDetails?['truckModel'] ?? '',
                ),
                const SizedBox(height: 8),
              ],
            ] else ...[
              // Multiple trucks display - show any available details and count
              if (trip!.truckNumber != null || fetchedTruckDetails != null) ...[
                _buildDetailRow(
                  FontAwesomeIcons.truck,
                  'Primary Truck',
                  trip!.truckNumber ??
                      fetchedTruckDetails?['truckNumber'] ??
                      'Unknown',
                ),
                const SizedBox(height: 8),
                if (trip!.truckPlateNumber != null ||
                    fetchedTruckDetails?['truckPlateNumber'] != null) ...[
                  _buildDetailRow(
                    FontAwesomeIcons.rectangleList,
                    'Plate Number',
                    trip!.truckPlateNumber ??
                        fetchedTruckDetails?['truckPlateNumber'] ??
                        '',
                  ),
                  const SizedBox(height: 8),
                ],
                if (trip!.truckModel != null ||
                    fetchedTruckDetails?['truckModel'] != null) ...[
                  _buildDetailRow(
                    FontAwesomeIcons.cogs,
                    'Truck Model',
                    trip!.truckModel ??
                        fetchedTruckDetails?['truckModel'] ??
                        '',
                  ),
                  const SizedBox(height: 8),
                ],
              ],
              _buildDetailRow(
                FontAwesomeIcons.truck,
                'Total Trucks Assigned',
                '${trip!.assignedTruckIds!.length} trucks assigned for this trip',
              ),
              const SizedBox(height: 8),
            ],

            const SizedBox(height: 4),
          ],

          // Completion Details (only for completed trips, no image section)
          if (trip!.isCompleted) ...[
            const SizedBox(height: 16),
            _buildCompletionSection(),
          ],

          // Assignment Time
          if (trip!.assignedAt != null) ...[
            _buildDetailRow(
              FontAwesomeIcons.clock,
              'Assigned At',
              '${_formatDate(trip!.assignedAt!)} at ${_formatTime(trip!.assignedAt!)}',
            ),
          ],

          // Progress Time
          if (trip!.inProgressAt != null) ...[
            const SizedBox(height: 12),
            _buildDetailRow(
              FontAwesomeIcons.play,
              'Started At',
              '${_formatDate(trip!.inProgressAt!)} at ${_formatTime(trip!.inProgressAt!)}',
            ),
          ],

          // Completion Time
          if (trip!.completedAt != null) ...[
            const SizedBox(height: 12),
            _buildDetailRow(
              FontAwesomeIcons.checkCircle,
              'Completed At',
              '${_formatDate(trip!.completedAt!)} at ${_formatTime(trip!.completedAt!)}',
            ),
          ],
        ],
      ),
    );
  }

  // Build completion section with notes only (no image section)
  Widget _buildCompletionSection() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.success.withOpacity(0.2)),
        boxShadow: [
          BoxShadow(
            color: AppColors.success.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                FontAwesomeIcons.checkCircle,
                color: AppColors.success,
                size: 20,
              ),
              const SizedBox(width: 12),
              Text(
                'Trip Completion Details',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                  fontFamily: 'Poppins',
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Completion Notes only
          if (trip!.completionNotes != null &&
              trip!.completionNotes!.isNotEmpty) ...[
            _buildDetailRow(
              FontAwesomeIcons.noteSticky,
              'Completion Notes',
              trip!.completionNotes!,
            ),
          ] else ...[
            Text(
              'Trip completed successfully',
              style: TextStyle(
                fontSize: 14,
                color: AppColors.textPrimary,
                fontFamily: 'Poppins',
              ),
            ),
          ],
        ],
      ),
    );
  }
}
