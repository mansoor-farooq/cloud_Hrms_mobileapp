import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:intl/intl.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';

import '../../core/api_client.dart';
import '../../core/attendance_location.dart';
import '../../core/auth_state.dart';
import '../../core/brand.dart';
import '../../core/constants.dart';
import '../../core/hrms_api.dart';
import '../../core/local_database.dart';
import '../../core/models/models.dart';
import '../../core/premium_ui.dart';
import '../../core/theme.dart';

class AttendanceScreen extends StatefulWidget {
  const AttendanceScreen({super.key});

  @override
  State<AttendanceScreen> createState() => _AttendanceScreenState();
}

class _AttendanceScreenState extends State<AttendanceScreen> {
  static const _checkoutDelay = Duration(minutes: 5);
  static const _karachiCenter = LatLng(24.8607, 67.0011);

  List<AttendanceLog>? _logs;
  String? _error;
  bool _busy = false;
  bool _locating = false;
  int _pendingCheckIns = 0;
  double? _deviceLatitude;
  double? _deviceLongitude;
  double? _deviceAccuracy;
  bool _cityOverview = false;
  bool _satelliteView = true;
  final _mapController = MapController();
  bool _mapReady = false;
  DateTime _now = DateTime.now();
  Timer? _ticker;
  final _locationService = AttendanceLocationService();

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });
    _initialize();
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  Future<void> _initialize() async {
    // Request/capture location when Attendance opens. If permission is
    // already granted, Android will not prompt again and the map loads
    // without requiring a second manual Locate me action.
    await _locateMe();
    await _load();
    await _syncPendingCheckIns();
  }

  Future<void> _load() async {
    if (mounted) setState(() => _error = null);
    try {
      final now = DateTime.now();
      final logs = await context.read<HrmsApi>().myAttendance(
            context.read<AuthState>().employeeId,
            from: DateTime(now.year, now.month, 1),
            to: now,
          );
      logs.sort((a, b) => b.attendanceDate.compareTo(a.attendanceDate));
      if (mounted) setState(() => _logs = logs);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    }
  }

  Future<void> _syncPendingCheckIns() async {
    final database = LocalDatabase.instance;
    final employeeId = context.read<AuthState>().employeeId;
    if (employeeId == null) return;
    final pending = await database.pendingCheckInsFor(employeeId);
    if (pending.isEmpty) return;
    if (mounted) setState(() => _pendingCheckIns = pending.length);

    if (_today?.checkIn != null) {
      for (final item in pending) {
        await database.deletePendingCheckIn(item['id'] as int);
      }
      if (mounted) setState(() => _pendingCheckIns = 0);
      return;
    }

    for (final item in pending) {
      try {
        await context.read<HrmsApi>().checkIn(
              employeeId,
              lat: (item['latitude'] as num).toDouble(),
              lng: (item['longitude'] as num).toDouble(),
            );
        await database.deletePendingCheckIn(item['id'] as int);
      } on ApiException {
        break;
      }
    }
    if (!mounted) return;
    final remaining = await database.pendingCheckInsFor(employeeId);
    setState(() => _pendingCheckIns = remaining.length);
    if (remaining.length < pending.length) await _load();
  }

  Future<void> _locateMe({bool recenter = false}) async {
    setState(() => _locating = true);
    try {
      final location = await _locationService.captureCurrentLocation();
      if (!mounted) return;
      final target = LatLng(location.latitude, location.longitude);
      setState(() {
        _deviceLatitude = location.latitude;
        _deviceLongitude = location.longitude;
        _deviceAccuracy = location.accuracyMeters;
        if (recenter) _cityOverview = false;
      });
      if (recenter) _moveMapTo(target);
    } on AttendanceLocationException catch (e) {
      if (mounted) _showMessage(e.message);
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  void _moveMapTo(LatLng target) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_mapReady) return;
      _mapController.move(target, 17.0);
    });
  }

  Future<void> _checkIn() async {
    setState(() => _busy = true);
    AttendanceLocation? capturedLocation;
    try {
      final location = await _locationService.captureVerifiedLocation();
      capturedLocation = location;
      await context.read<HrmsApi>().checkIn(
            context.read<AuthState>().employeeId,
            lat: location.latitude,
            lng: location.longitude,
          );
      if (mounted) {
        setState(() {
          _deviceLatitude = location.latitude;
          _deviceLongitude = location.longitude;
          _deviceAccuracy = location.accuracyMeters;
        });
      }
      await _load();
      if (mounted) {
        _showMessage(
          'Check-in verified with ±${location.accuracyMeters.toStringAsFixed(0)}m estimated GPS accuracy.',
        );
      }
    } on AttendanceLocationException catch (e) {
      if (mounted) _showMessage(e.message);
    } on ApiException catch (e) {
      if (e.statusCode == null) {
        final location = capturedLocation;
        final employeeId = context.read<AuthState>().employeeId;
        if (location == null || employeeId == null) {
          if (mounted) _showMessage(e.message);
          return;
        }
        await LocalDatabase.instance.enqueueCheckIn(
          employeeId: employeeId,
          latitude: location.latitude,
          longitude: location.longitude,
          accuracyMeters: location.accuracyMeters,
          capturedAt: location.capturedAt,
        );
        if (mounted) {
          setState(() {
            _pendingCheckIns++;
            _deviceLatitude = location.latitude;
            _deviceLongitude = location.longitude;
            _deviceAccuracy = location.accuracyMeters;
          });
          _showMessage(
            'No network connection. The verified check-in was saved locally and will sync when internet returns.',
          );
        }
      } else if (mounted) {
        _showMessage(e.message);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _checkOut() async {
    if (!_canCheckOut) return;
    setState(() => _busy = true);
    try {
      await context
          .read<HrmsApi>()
          .checkOut(context.read<AuthState>().employeeId);
      await _load();
      if (mounted) _showMessage('Check-out completed successfully.');
    } on ApiException catch (e) {
      if (mounted) _showMessage(e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _showMessage(String message) {
    final isOfficeConfigError =
        message.contains('office GPS pin is not configured') ||
            message.contains('HRMS_OFFICE_LATITUDE') ||
            message.contains('HRMS_OFFICE_LONGITUDE');
    final isInvalidOfficeConfig = message.contains('office GPS pin is invalid');
    final isSuccess = message.startsWith('Check-in verified') ||
        message.startsWith('Check-out completed');
    final isOffline = message.startsWith('No network connection');

    final title = isOfficeConfigError
        ? 'Office GPS setup needed'
        : isInvalidOfficeConfig
            ? 'Office GPS needs review'
            : isSuccess
                ? 'Attendance updated'
                : isOffline
                    ? 'Saved securely for sync'
                    : 'Attendance update';
    final body = isOfficeConfigError
        ? 'Attendance is locked until an administrator configures the office latitude and longitude.'
        : isInvalidOfficeConfig
            ? 'The configured office latitude or longitude is invalid. Ask an administrator to review it.'
            : message;
    final icon = isOfficeConfigError || isInvalidOfficeConfig
        ? Icons.location_off_rounded
        : isSuccess
            ? Icons.check_circle_rounded
            : isOffline
                ? Icons.cloud_upload_rounded
                : Icons.info_rounded;
    final accent = isOfficeConfigError || isInvalidOfficeConfig
        ? const Color(0xFFE2B45D)
        : isSuccess
            ? const Color(0xFF6AD5A5)
            : isOffline
                ? const Color(0xFFE2B45D)
                : const Color(0xFF8EB5FF);

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: Colors.transparent,
          elevation: 0,
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          padding: EdgeInsets.zero,
          duration: const Duration(seconds: 5),
          content: _PremiumStatusMessage(
            title: title,
            message: body,
            icon: icon,
            accent: accent,
            onDismiss: () =>
                ScaffoldMessenger.of(context).hideCurrentSnackBar(),
          ),
        ),
      );
  }

  AttendanceLog? get _today {
    final now = DateTime.now();
    final logs = _logs;
    if (logs == null) return null;
    for (final log in logs) {
      if (log.attendanceDate.year == now.year &&
          log.attendanceDate.month == now.month &&
          log.attendanceDate.day == now.day) {
        return log;
      }
    }
    return null;
  }

  Duration get _checkoutRemaining {
    final checkIn = _today?.checkIn?.toLocal();
    if (checkIn == null || _today?.checkOut != null) return Duration.zero;
    final remaining = _checkoutDelay - _now.difference(checkIn);
    return remaining.isNegative ? Duration.zero : remaining;
  }

  bool get _canCheckOut {
    final today = _today;
    return !_busy &&
        today?.checkIn != null &&
        today?.checkOut == null &&
        _checkoutRemaining == Duration.zero;
  }

  double? get _distanceFromOffice {
    final officeLat = ApiConfig.officeLatitudeValue;
    final officeLng = ApiConfig.officeLongitudeValue;
    if (officeLat == null ||
        officeLng == null ||
        _deviceLatitude == null ||
        _deviceLongitude == null) {
      return null;
    }
    return Geolocator.distanceBetween(
      officeLat,
      officeLng,
      _deviceLatitude!,
      _deviceLongitude!,
    );
  }

  @override
  Widget build(BuildContext context) {
    final today = _today;
    final timeFmt = DateFormat('hh:mm a');
    final dateFmt = DateFormat('dd MMM yyyy');

    return Scaffold(
      appBar: const PremiumAppBar(
        title: 'Attendance',
        subtitle: 'Secure location-verified time tracking',
        icon: Icons.calendar_month_rounded,
        showBack: false,
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 28),
          children: [
            _buildDateCard(dateFmt, timeFmt, today),
            const SizedBox(height: 14),
            _buildMapCard(),
            const SizedBox(height: 14),
            _buildLocationStatus(),
            const SizedBox(height: 14),
            _buildActionCard(today),
            if (_pendingCheckIns > 0) ...[
              const SizedBox(height: 12),
              _buildPendingCard(),
            ],
            const SizedBox(height: 22),
            Text(
              'Attendance history',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: PremiumTheme.navy,
                  ),
            ),
            const SizedBox(height: 10),
            if (_error != null)
              PremiumErrorState(message: _error!, onRetry: _load)
            else if (_logs == null)
              const Padding(
                padding: EdgeInsets.all(28),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_logs!.isEmpty)
              const PremiumEmptyState(
                icon: Icons.event_available_rounded,
                title: 'No attendance yet',
                message: 'Your verified attendance records will appear here.',
              )
            else
              ..._logs!.map((log) => _buildHistoryItem(log, dateFmt, timeFmt)),
          ],
        ),
      ),
    );
  }

  Widget _buildDateCard(
    DateFormat dateFmt,
    DateFormat timeFmt,
    AttendanceLog? today,
  ) {
    return PremiumSectionCard(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Today, ${dateFmt.format(DateTime.now())}',
            style: const TextStyle(
              color: PremiumTheme.navy,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            'Live office geofence • ${ApiConfig.officeRadiusMeters.toStringAsFixed(0)}m radius',
            style: const TextStyle(color: Color(0xFF738096), fontSize: 12),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _TimeValue(
                  label: 'Check-in',
                  value: today?.checkIn == null
                      ? '—'
                      : timeFmt.format(today!.checkIn!.toLocal()),
                ),
              ),
              Expanded(
                child: _TimeValue(
                  label: 'Check-out',
                  value: today?.checkOut == null
                      ? '—'
                      : timeFmt.format(today!.checkOut!.toLocal()),
                  alignEnd: true,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMapCard() {
    final officeLat = ApiConfig.officeLatitudeValue;
    final officeLng = ApiConfig.officeLongitudeValue;
    final hasOffice = officeLat != null && officeLng != null;
    final office = hasOffice ? LatLng(officeLat, officeLng) : null;
    final current = _deviceLatitude == null || _deviceLongitude == null
        ? null
        : LatLng(_deviceLatitude!, _deviceLongitude!);

    if (current == null && office == null) {
      return PremiumSectionCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.location_searching_rounded,
                    color: Color(0xFFC47A24), size: 28),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    hasOffice
                        ? 'Tap Locate me to load your live device position on the map.'
                        : 'Tap Locate me to load the live map. Check-in will remain locked until an administrator configures the real office latitude and longitude.',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: const Color(0xFF6F5A35),
                          height: 1.35,
                        ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            OutlinedButton.icon(
              onPressed: _locating ? null : () => _locateMe(recenter: true),
              icon: _locating
                  ? const SizedBox.square(
                      dimension: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.my_location_rounded),
              label: const Text('Locate me'),
            ),
          ],
        ),
      );
    }

    final mapCenter = _cityOverview ? _karachiCenter : current ?? office!;
    final mapZoom = _cityOverview ? 11.5 : 17.0;

    return PremiumSectionCard(
      padding: const EdgeInsets.all(10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(2, 0, 2, 10),
            child: Row(
              children: [
                _MapViewToggle(
                  citySelected: _cityOverview,
                  officeEnabled: office != null,
                  onCity: () => setState(() => _cityOverview = true),
                  onOffice: office == null
                      ? null
                      : () => setState(() => _cityOverview = false),
                ),
                const SizedBox(width: 8),
                IconButton(
                  tooltip: _satelliteView
                      ? 'Switch to street map'
                      : 'Switch to satellite map',
                  visualDensity: VisualDensity.compact,
                  onPressed: () =>
                      setState(() => _satelliteView = !_satelliteView),
                  icon: Icon(
                    _satelliteView
                        ? Icons.satellite_alt_rounded
                        : Icons.map_outlined,
                    color: PremiumTheme.blue,
                  ),
                ),
                const SizedBox(width: 2),
                Expanded(
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: const Color(0xFFEAF0FF),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: const Color(0xFFD5E1FF)),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 11, vertical: 9),
                        child: Text(
                          _cityOverview
                              ? 'Karachi city overview'
                              : office == null
                                  ? 'Live device location'
                                  : '${ApiConfig.officeRadiusMeters.toStringAsFixed(0)}m office radius',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: PremiumTheme.navy,
                            fontWeight: FontWeight.w800,
                            fontSize: 11,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(
            height: 260,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: Stack(
                children: [
                  FlutterMap(
                    key: ValueKey(_cityOverview),
                    mapController: _mapController,
                    options: MapOptions(
                      initialCenter: mapCenter,
                      initialZoom: mapZoom,
                      onMapReady: () => _mapReady = true,
                      minZoom: 11,
                      maxZoom: 18.0,
                      interactionOptions: const InteractionOptions(
                        flags: InteractiveFlag.pinchZoom |
                            InteractiveFlag.pinchMove |
                            InteractiveFlag.doubleTapZoom |
                            InteractiveFlag.drag |
                            InteractiveFlag.flingAnimation,
                      ),
                    ),
                    children: [
                      if (_satelliteView) ...[
                        // Keep a dependable OSM base beneath satellite imagery.
                        // If imagery is unavailable, the user still gets a
                        // usable labeled map instead of a blank gray canvas.
                        TileLayer(
                          urlTemplate:
                              'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                          userAgentPackageName: 'com.c2e.hrms_mobile',
                          maxNativeZoom: 19,
                          maxZoom: 18.0,
                        ),
                        TileLayer(
                          urlTemplate:
                              'https://server.arcgisonline.com/ArcGIS/rest/services/World_Imagery/MapServer/tile/{z}/{y}/{x}',
                          userAgentPackageName: 'com.c2e.hrms_mobile',
                          maxZoom: 18.0,
                          maxNativeZoom: 19,
                        ),
                        TileLayer(
                          urlTemplate:
                              'https://server.arcgisonline.com/ArcGIS/rest/services/Reference/World_Transportation/MapServer/tile/{z}/{y}/{x}',
                          userAgentPackageName: 'com.c2e.hrms_mobile',
                          maxZoom: 18.0,
                          maxNativeZoom: 19,
                        ),
                        TileLayer(
                          urlTemplate:
                              'https://server.arcgisonline.com/ArcGIS/rest/services/Reference/World_Boundaries_and_Places/MapServer/tile/{z}/{y}/{x}',
                          userAgentPackageName: 'com.c2e.hrms_mobile',
                          maxZoom: 18.0,
                          maxNativeZoom: 19,
                        ),
                      ] else
                        TileLayer(
                          urlTemplate:
                              'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                          userAgentPackageName: 'com.c2e.hrms_mobile',
                          maxNativeZoom: 19,
                        ),
                      if (office != null && !_cityOverview)
                        CircleLayer(
                          circles: [
                            CircleMarker(
                              point: office,
                              radius: ApiConfig.officeRadiusMeters,
                              useRadiusInMeter: true,
                              color: PremiumTheme.blue.withOpacity(.16),
                              borderColor: PremiumTheme.blue,
                              borderStrokeWidth: 2,
                            ),
                          ],
                        ),
                      MarkerLayer(
                        markers: [
                          if (office != null)
                            Marker(
                              point: office,
                              width: 110,
                              height: 70,
                              child: const _MapPin(
                                icon: Icons.business_rounded,
                                label: 'Office',
                                color: PremiumTheme.navy,
                              ),
                            ),
                          if (current != null)
                            Marker(
                              point: current,
                              width: 110,
                              height: 70,
                              child: const _MapPin(
                                icon: Icons.my_location_rounded,
                                label: 'You',
                                color: PremiumTheme.blue,
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                  Positioned(
                    left: 12,
                    bottom: 12,
                    child: FloatingActionButton.small(
                      heroTag: 'attendance-locate',
                      onPressed:
                          _locating ? null : () => _locateMe(recenter: true),
                      backgroundColor: Colors.white,
                      foregroundColor: PremiumTheme.blue,
                      child: _locating
                          ? const SizedBox.square(
                              dimension: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.my_location_rounded),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 9),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              'Office pin opens by default. Pinch zoom stays within a safe 11–18 range. Zoom out for the Karachi overview, or use the toolbar switch. Satellite and street layers are available; your location is captured only when you tap Locate me or Check in.',
              style: TextStyle(color: Color(0xFF78869A), fontSize: 11),
            ),
          ),
          const SizedBox(height: 4),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              'Map data © Esri and OpenStreetMap contributors',
              style: TextStyle(color: Color(0xFF9AA5B5), fontSize: 9),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLocationStatus() {
    final distance = _distanceFromOffice;
    final inside = distance != null && distance <= ApiConfig.officeRadiusMeters;
    final color = distance == null
        ? const Color(0xFFC47A24)
        : inside
            ? const Color(0xFF16845A)
            : const Color(0xFFC44747);
    final title = distance == null
        ? 'GPS ready for verification'
        : inside
            ? 'GPS position is inside the office radius'
            : 'Outside the office radius';
    final detail = distance == null
        ? _locating
            ? 'Capturing a live device fix…'
            : 'Live GPS accuracy is shown as an estimated ± range.'
        : '${distance.toStringAsFixed(0)}m from office • estimated accuracy ±${(_deviceAccuracy ?? 0).toStringAsFixed(0)}m';

    return PremiumSectionCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: color.withOpacity(.12),
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.gps_fixed_rounded, color: color),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style:
                        TextStyle(color: color, fontWeight: FontWeight.w800)),
                const SizedBox(height: 3),
                Text(detail,
                    style: const TextStyle(
                        color: Color(0xFF647389), fontSize: 12)),
              ],
            ),
          ),
          if (_deviceAccuracy != null)
            StatusPill('±${_deviceAccuracy!.toStringAsFixed(0)}m',
                color: color),
        ],
      ),
    );
  }

  Widget _buildActionCard(AttendanceLog? today) {
    final officePinConfigured = ApiConfig.officeLatitudeValue != null &&
        ApiConfig.officeLongitudeValue != null;
    final remaining = _checkoutRemaining;
    final cooldown = today?.checkIn != null &&
        today?.checkOut == null &&
        remaining > Duration.zero;
    final cooldownText =
        '${remaining.inMinutes.toString().padLeft(2, '0')}:${(remaining.inSeconds % 60).toString().padLeft(2, '0')}';
    return PremiumSectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text('Attendance action',
                    style: TextStyle(
                        color: PremiumTheme.navy,
                        fontSize: 16,
                        fontWeight: FontWeight.w800)),
              ),
              if (_busy)
                const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2)),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: (_busy ||
                          _logs == null ||
                          today?.checkIn != null ||
                          !officePinConfigured)
                      ? null
                      : _checkIn,
                  icon: const Icon(Icons.login_rounded),
                  label: const Text('Check in'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _canCheckOut ? _checkOut : null,
                  icon: const Icon(Icons.logout_rounded),
                  label: const Text('Check out'),
                ),
              ),
            ],
          ),
          if (!officePinConfigured) ...[
            const SizedBox(height: 11),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF5E2),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFF1D49B)),
              ),
              child: const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.lock_outline_rounded,
                      color: Color(0xFFC47A24), size: 18),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Check-in is locked until an administrator configures the office GPS pin.',
                      style: TextStyle(
                        color: Color(0xFF765822),
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        height: 1.3,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (cooldown) ...[
            const SizedBox(height: 11),
            Text(
              'Check-out will unlock after the minimum 5-minute attendance window • $cooldownText remaining',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Color(0xFF78869A), fontSize: 11),
            ),
          ] else if (today?.checkIn != null && today?.checkOut == null) ...[
            const SizedBox(height: 11),
            const Text(
              'Check-out is now available.',
              textAlign: TextAlign.center,
              style: TextStyle(
                  color: Color(0xFF16845A),
                  fontSize: 12,
                  fontWeight: FontWeight.w700),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildPendingCard() {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: const Color(0xFFFFF5E2),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFF1D49B)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            const Icon(Icons.cloud_upload_outlined, color: Color(0xFFC47A24)),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                '$_pendingCheckIns verified check-in waiting for secure sync.',
                style: const TextStyle(
                    color: Color(0xFF765822), fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHistoryItem(
      AttendanceLog log, DateFormat dateFmt, DateFormat timeFmt) {
    final statusColor = log.status.toLowerCase() == 'present'
        ? const Color(0xFF16845A)
        : PremiumTheme.blue;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: PremiumSectionCard(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: PremiumTheme.blue.withOpacity(.10),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(Icons.event_available_rounded,
                  color: PremiumTheme.blue),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(dateFmt.format(log.attendanceDate),
                      style: const TextStyle(
                          color: PremiumTheme.navy,
                          fontWeight: FontWeight.w800)),
                  const SizedBox(height: 4),
                  Text(
                    '${log.checkIn == null ? '—' : timeFmt.format(log.checkIn!.toLocal())}  →  ${log.checkOut == null ? '—' : timeFmt.format(log.checkOut!.toLocal())}',
                    style:
                        const TextStyle(color: Color(0xFF6F7B8F), fontSize: 12),
                  ),
                ],
              ),
            ),
            StatusPill(log.status, color: statusColor),
          ],
        ),
      ),
    );
  }
}

class _TimeValue extends StatelessWidget {
  const _TimeValue(
      {required this.label, required this.value, this.alignEnd = false});

  final String label;
  final String value;
  final bool alignEnd;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment:
          alignEnd ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      children: [
        Text(label,
            style: const TextStyle(color: Color(0xFF7A879A), fontSize: 12)),
        const SizedBox(height: 3),
        Text(value,
            style: const TextStyle(
                color: PremiumTheme.navy,
                fontSize: 16,
                fontWeight: FontWeight.w800)),
      ],
    );
  }
}

class _MapPin extends StatelessWidget {
  const _MapPin({required this.icon, required this.label, required this.color});

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            boxShadow: const [
              BoxShadow(color: Color(0x33000000), blurRadius: 8)
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Icon(icon, color: Colors.white, size: 20),
          ),
        ),
        DecoratedBox(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(8),
            boxShadow: const [
              BoxShadow(color: Color(0x22000000), blurRadius: 6)
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
            child: Text(label,
                style: const TextStyle(
                    color: PremiumTheme.navy,
                    fontSize: 10,
                    fontWeight: FontWeight.w800)),
          ),
        ),
      ],
    );
  }
}

class _MapViewToggle extends StatelessWidget {
  const _MapViewToggle({
    required this.citySelected,
    required this.officeEnabled,
    required this.onCity,
    required this.onOffice,
  });

  final bool citySelected;
  final bool officeEnabled;
  final VoidCallback onCity;
  final VoidCallback? onOffice;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(.95),
        borderRadius: BorderRadius.circular(14),
        boxShadow: const [
          BoxShadow(color: Color(0x22000000), blurRadius: 12),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _MapViewChoice(
              label: 'Karachi',
              icon: Icons.map_outlined,
              selected: citySelected,
              onTap: onCity,
            ),
            _MapViewChoice(
              label: 'Office',
              icon: Icons.business_outlined,
              selected: !citySelected,
              enabled: officeEnabled,
              onTap: onOffice,
            ),
          ],
        ),
      ),
    );
  }
}

class _MapViewChoice extends StatelessWidget {
  const _MapViewChoice({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
    this.enabled = true,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final bool enabled;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final foreground = !enabled
        ? const Color(0xFFB0B8C5)
        : selected
            ? Colors.white
            : PremiumTheme.navy;
    return Semantics(
      button: true,
      enabled: enabled,
      selected: selected,
      label: '$label map view',
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(10),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
          decoration: BoxDecoration(
            color: selected ? PremiumTheme.navy : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 15, color: foreground),
              const SizedBox(width: 5),
              Text(
                label,
                style: TextStyle(
                  color: foreground,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PremiumStatusMessage extends StatelessWidget {
  const _PremiumStatusMessage({
    required this.title,
    required this.message,
    required this.icon,
    required this.accent,
    required this.onDismiss,
  });

  final String title;
  final String message;
  final IconData icon;
  final Color accent;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      label: '$title. $message',
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 13, 8, 13),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF17263F), Color(0xFF253A5D)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: Colors.white.withOpacity(.12)),
          boxShadow: const [
            BoxShadow(
              color: Color(0x440B1424),
              blurRadius: 22,
              offset: Offset(0, 9),
            ),
          ],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: accent.withOpacity(.17),
                shape: BoxShape.circle,
                border: Border.all(color: accent.withOpacity(.38)),
              ),
              child: Icon(icon, color: accent, size: 21),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(top: 1),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      message,
                      style: const TextStyle(
                        color: Color(0xFFD7E0EF),
                        fontSize: 12,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            IconButton(
              onPressed: onDismiss,
              tooltip: 'Dismiss',
              icon: const Icon(Icons.close_rounded,
                  color: Color(0xFFB9C7DB), size: 19),
              visualDensity: VisualDensity.compact,
            ),
          ],
        ),
      ),
    );
  }
}
