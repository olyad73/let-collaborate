// hello this is the mobile development
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:intl/intl.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shimmer/shimmer.dart';
import 'package:lottie/lottie.dart';

// ============================================================
// MAIN APPLICATION ENTRY POINT
// ============================================================

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialize Firebase
  await Firebase.initializeApp(
    options: const FirebaseOptions(
      apiKey: 'YOUR_API_KEY',
      appId: 'YOUR_APP_ID',
      messagingSenderId: 'YOUR_SENDER_ID',
      projectId: 'YOUR_PROJECT_ID',
      authDomain: 'YOUR_AUTH_DOMAIN',
      databaseURL: 'YOUR_DATABASE_URL',
      storageBucket: 'YOUR_STORAGE_BUCKET',
    ),
  );
  
  // Initialize Hive for local storage
  await Hive.initFlutter();
  
  // Register Hive adapters
  Hive.registerAdapter(UserAdapter());
  Hive.registerAdapter(RouteAdapter());
  Hive.registerAdapter(QueueTokenAdapter());
  Hive.registerAdapter(BookingAdapter());
  
  // Initialize storage
  await StorageService().init();
  
  runApp(const GuzoSmartApp());
}

// ============================================================
// APP CONFIGURATION
// ============================================================

class AppConfig {
  static const String appName = 'GuzoSmart';
  static const String appVersion = '1.0.0';
  static const String apiBaseUrl = 'https://api.guzosmart.com/v1';
  static const int queueTimeoutMinutes = 15;
  static const int maxQueueTokens = 50;
  static const double transactionFee = 0.005;
  static const String telebirrMerchantId = 'YOUR_MERCHANT_ID';
  static const String ussdShortcode = '8090';
  static const String smsShortcode = '8090';
  
  static const List<Terminal> terminals = [
    Terminal(id: 't1', name: 'Meskel Square', lat: 9.0108, lng: 38.7633),
    Terminal(id: 't2', name: 'Megnagna', lat: 9.0099, lng: 38.7800),
    Terminal(id: 't3', name: 'Mexico', lat: 9.0222, lng: 38.7589),
    Terminal(id: 't4', name: 'Bole', lat: 8.9990, lng: 38.7933),
    Terminal(id: 't5', name: 'Piassa', lat: 9.0333, lng: 38.7500),
  ];
}

class Terminal {
  final String id;
  final String name;
  final double lat;
  final double lng;
  
  const Terminal({
    required this.id,
    required this.name,
    required this.lat,
    required this.lng,
  });
}

// ============================================================
// MODELS
// ============================================================

@HiveType(typeId: 0)
class User {
  @HiveField(0)
  final String id;
  
  @HiveField(1)
  final String phoneNumber;
  
  @HiveField(2)
  String? email;
  
  @HiveField(3)
  String? fullName;
  
  @HiveField(4)
  String? profileImageUrl;
  
  @HiveField(5)
  final UserType userType;
  
  @HiveField(6)
  double balance;
  
  @HiveField(7)
  bool isVerified;
  
  @HiveField(8)
  final DateTime createdAt;
  
  @HiveField(9)
  DateTime? lastLoginAt;
  
  User({
    required this.id,
    required this.phoneNumber,
    this.email,
    this.fullName,
    this.profileImageUrl,
    this.userType = UserType.commuter,
    this.balance = 0.0,
    this.isVerified = false,
    required this.createdAt,
    this.lastLoginAt,
  });
  
  User copyWith({
    String? id,
    String? phoneNumber,
    String? email,
    String? fullName,
    String? profileImageUrl,
    UserType? userType,
    double? balance,
    bool? isVerified,
    DateTime? createdAt,
    DateTime? lastLoginAt,
  }) {
    return User(
      id: id ?? this.id,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      email: email ?? this.email,
      fullName: fullName ?? this.fullName,
      profileImageUrl: profileImageUrl ?? this.profileImageUrl,
      userType: userType ?? this.userType,
      balance: balance ?? this.balance,
      isVerified: isVerified ?? this.isVerified,
      createdAt: createdAt ?? this.createdAt,
      lastLoginAt: lastLoginAt ?? this.lastLoginAt,
    );
  }
  
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'phoneNumber': phoneNumber,
      'email': email,
      'fullName': fullName,
      'profileImageUrl': profileImageUrl,
      'userType': userType.toString(),
      'balance': balance,
      'isVerified': isVerified,
      'createdAt': createdAt.toIso8601String(),
      'lastLoginAt': lastLoginAt?.toIso8601String(),
    };
  }
  
  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: json['id'],
      phoneNumber: json['phoneNumber'],
      email: json['email'],
      fullName: json['fullName'],
      profileImageUrl: json['profileImageUrl'],
      userType: UserType.values.firstWhere(
        (e) => e.toString() == json['userType'],
        orElse: () => UserType.commuter,
      ),
      balance: json['balance']?.toDouble() ?? 0.0,
      isVerified: json['isVerified'] ?? false,
      createdAt: DateTime.parse(json['createdAt']),
      lastLoginAt: json['lastLoginAt'] != null 
          ? DateTime.parse(json['lastLoginAt']) 
          : null,
    );
  }
}

enum UserType {
  commuter,
  driver,
  terminalOperator,
  admin,
}

class UserAdapter extends TypeAdapter<User> {
  @override
  final int typeId = 0;
  
  @override
  User read(BinaryReader reader) {
    return User(
      id: reader.readString(),
      phoneNumber: reader.readString(),
      email: reader.readString(),
      fullName: reader.readString(),
      profileImageUrl: reader.readString(),
      userType: UserType.values[reader.readInt()],
      balance: reader.readDouble(),
      isVerified: reader.readBool(),
      createdAt: DateTime.parse(reader.readString()),
      lastLoginAt: reader.readBool() ? DateTime.parse(reader.readString()) : null,
    );
  }
  
  @override
  void write(BinaryWriter writer, User obj) {
    writer.writeString(obj.id);
    writer.writeString(obj.phoneNumber);
    writer.writeString(obj.email ?? '');
    writer.writeString(obj.fullName ?? '');
    writer.writeString(obj.profileImageUrl ?? '');
    writer.writeInt(obj.userType.index);
    writer.writeDouble(obj.balance);
    writer.writeBool(obj.isVerified);
    writer.writeString(obj.createdAt.toIso8601String());
    writer.writeBool(obj.lastLoginAt != null);
    if (obj.lastLoginAt != null) {
      writer.writeString(obj.lastLoginAt!.toIso8601String());
    }
  }
}

// ============================================================
// ROUTE MODEL
// ============================================================

@HiveType(typeId: 1)
class Route {
  @HiveField(0)
  final String id;
  
  @HiveField(1)
  final String name;
  
  @HiveField(2)
  final String originTerminalId;
  
  @HiveField(3)
  final String destinationTerminalId;
  
  @HiveField(4)
  final String originTerminalName;
  
  @HiveField(5)
  final String destinationTerminalName;
  
  @HiveField(6)
  final double fare;
  
  @HiveField(7)
  final RouteType routeType;
  
  @HiveField(8)
  final int estimatedDurationMinutes;
  
  @HiveField(9)
  final List<String> intermediateStops;
  
  @HiveField(10)
  final bool isActive;
  
  @HiveField(11)
  int currentQueueLength;
  
  @HiveField(12)
  int availableVehicles;
  
  @HiveField(13)
  final String? schedule;
  
  Route({
    required this.id,
    required this.name,
    required this.originTerminalId,
    required this.destinationTerminalId,
    required this.originTerminalName,
    required this.destinationTerminalName,
    required this.fare,
    this.routeType = RouteType.minibus,
    this.estimatedDurationMinutes = 30,
    this.intermediateStops = const [],
    this.isActive = true,
    this.currentQueueLength = 0,
    this.availableVehicles = 0,
    this.schedule,
  });
  
  Route copyWith({
    String? id,
    String? name,
    String? originTerminalId,
    String? destinationTerminalId,
    String? originTerminalName,
    String? destinationTerminalName,
    double? fare,
    RouteType? routeType,
    int? estimatedDurationMinutes,
    List<String>? intermediateStops,
    bool? isActive,
    int? currentQueueLength,
    int? availableVehicles,
    String? schedule,
  }) {
    return Route(
      id: id ?? this.id,
      name: name ?? this.name,
      originTerminalId: originTerminalId ?? this.originTerminalId,
      destinationTerminalId: destinationTerminalId ?? this.destinationTerminalId,
      originTerminalName: originTerminalName ?? this.originTerminalName,
      destinationTerminalName: destinationTerminalName ?? this.destinationTerminalName,
      fare: fare ?? this.fare,
      routeType: routeType ?? this.routeType,
      estimatedDurationMinutes: estimatedDurationMinutes ?? this.estimatedDurationMinutes,
      intermediateStops: intermediateStops ?? this.intermediateStops,
      isActive: isActive ?? this.isActive,
      currentQueueLength: currentQueueLength ?? this.currentQueueLength,
      availableVehicles: availableVehicles ?? this.availableVehicles,
      schedule: schedule ?? this.schedule,
    );
  }
  
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'originTerminalId': originTerminalId,
      'destinationTerminalId': destinationTerminalId,
      'originTerminalName': originTerminalName,
      'destinationTerminalName': destinationTerminalName,
      'fare': fare,
      'routeType': routeType.toString(),
      'estimatedDurationMinutes': estimatedDurationMinutes,
      'intermediateStops': intermediateStops,
      'isActive': isActive,
      'currentQueueLength': currentQueueLength,
      'availableVehicles': availableVehicles,
      'schedule': schedule,
    };
  }
  
  factory Route.fromJson(Map<String, dynamic> json) {
    return Route(
      id: json['id'],
      name: json['name'],
      originTerminalId: json['originTerminalId'],
      destinationTerminalId: json['destinationTerminalId'],
      originTerminalName: json['originTerminalName'],
      destinationTerminalName: json['destinationTerminalName'],
      fare: json['fare']?.toDouble() ?? 0.0,
      routeType: RouteType.values.firstWhere(
        (e) => e.toString() == json['routeType'],
        orElse: () => RouteType.minibus,
      ),
      estimatedDurationMinutes: json['estimatedDurationMinutes'] ?? 30,
      intermediateStops: List<String>.from(json['intermediateStops'] ?? []),
      isActive: json['isActive'] ?? true,
      currentQueueLength: json['currentQueueLength'] ?? 0,
      availableVehicles: json['availableVehicles'] ?? 0,
      schedule: json['schedule'],
    );
  }
}

enum RouteType {
  minibus,
  cityBus,
  regionalBus,
}

class RouteAdapter extends TypeAdapter<Route> {
  @override
  final int typeId = 1;
  
  @override
  Route read(BinaryReader reader) {
    return Route(
      id: reader.readString(),
      name: reader.readString(),
      originTerminalId: reader.readString(),
      destinationTerminalId: reader.readString(),
      originTerminalName: reader.readString(),
      destinationTerminalName: reader.readString(),
      fare: reader.readDouble(),
      routeType: RouteType.values[reader.readInt()],
      estimatedDurationMinutes: reader.readInt(),
      intermediateStops: List<String>.from(reader.readList()),
      isActive: reader.readBool(),
      currentQueueLength: reader.readInt(),
      availableVehicles: reader.readInt(),
      schedule: reader.readString(),
    );
  }
  
  @override
  void write(BinaryWriter writer, Route obj) {
    writer.writeString(obj.id);
    writer.writeString(obj.name);
    writer.writeString(obj.originTerminalId);
    writer.writeString(obj.destinationTerminalId);
    writer.writeString(obj.originTerminalName);
    writer.writeString(obj.destinationTerminalName);
    writer.writeDouble(obj.fare);
    writer.writeInt(obj.routeType.index);
    writer.writeInt(obj.estimatedDurationMinutes);
    writer.writeList(obj.intermediateStops);
    writer.writeBool(obj.isActive);
    writer.writeInt(obj.currentQueueLength);
    writer.writeInt(obj.availableVehicles);
    writer.writeString(obj.schedule ?? '');
  }
}

// ============================================================
// QUEUE TOKEN MODEL
// ============================================================

@HiveType(typeId: 2)
class QueueToken {
  @HiveField(0)
  final String id;
  
  @HiveField(1)
  final String routeId;
  
  @HiveField(2)
  final String userId;
  
  @HiveField(3)
  final int tokenNumber;
  
  @HiveField(4)
  final QueueStatus status;
  
  @HiveField(5)
  final DateTime createdAt;
  
  @HiveField(6)
  DateTime? estimatedTime;
  
  @HiveField(7)
  DateTime? calledAt;
  
  @HiveField(8)
  DateTime? boardedAt;
  
  @HiveField(9)
  DateTime? expiredAt;
  
  @HiveField(10)
  final String terminalId;
  
  @HiveField(11)
  int positionInQueue;
  
  @HiveField(12)
  int estimatedWaitMinutes;
  
  QueueToken({
    required this.id,
    required this.routeId,
    required this.userId,
    required this.tokenNumber,
    this.status = QueueStatus.waiting,
    required this.createdAt,
    this.estimatedTime,
    this.calledAt,
    this.boardedAt,
    this.expiredAt,
    required this.terminalId,
    this.positionInQueue = 0,
    this.estimatedWaitMinutes = 0,
  });
  
  QueueToken copyWith({
    String? id,
    String? routeId,
    String? userId,
    int? tokenNumber,
    QueueStatus? status,
    DateTime? createdAt,
    DateTime? estimatedTime,
    DateTime? calledAt,
    DateTime? boardedAt,
    DateTime? expiredAt,
    String? terminalId,
    int? positionInQueue,
    int? estimatedWaitMinutes,
  }) {
    return QueueToken(
      id: id ?? this.id,
      routeId: routeId ?? this.routeId,
      userId: userId ?? this.userId,
      tokenNumber: tokenNumber ?? this.tokenNumber,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      estimatedTime: estimatedTime ?? this.estimatedTime,
      calledAt: calledAt ?? this.calledAt,
      boardedAt: boardedAt ?? this.boardedAt,
      expiredAt: expiredAt ?? this.expiredAt,
      terminalId: terminalId ?? this.terminalId,
      positionInQueue: positionInQueue ?? this.positionInQueue,
      estimatedWaitMinutes: estimatedWaitMinutes ?? this.estimatedWaitMinutes,
    );
  }
  
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'routeId': routeId,
      'userId': userId,
      'tokenNumber': tokenNumber,
      'status': status.toString(),
      'createdAt': createdAt.toIso8601String(),
      'estimatedTime': estimatedTime?.toIso8601String(),
      'calledAt': calledAt?.toIso8601String(),
      'boardedAt': boardedAt?.toIso8601String(),
      'expiredAt': expiredAt?.toIso8601String(),
      'terminalId': terminalId,
      'positionInQueue': positionInQueue,
      'estimatedWaitMinutes': estimatedWaitMinutes,
    };
  }
  
  factory QueueToken.fromJson(Map<String, dynamic> json) {
    return QueueToken(
      id: json['id'],
      routeId: json['routeId'],
      userId: json['userId'],
      tokenNumber: json['tokenNumber'],
      status: QueueStatus.values.firstWhere(
        (e) => e.toString() == json['status'],
        orElse: () => QueueStatus.waiting,
      ),
      createdAt: DateTime.parse(json['createdAt']),
      estimatedTime: json['estimatedTime'] != null 
          ? DateTime.parse(json['estimatedTime']) 
          : null,
      calledAt: json['calledAt'] != null 
          ? DateTime.parse(json['calledAt']) 
          : null,
      boardedAt: json['boardedAt'] != null 
          ? DateTime.parse(json['boardedAt']) 
          : null,
      expiredAt: json['expiredAt'] != null 
          ? DateTime.parse(json['expiredAt']) 
          : null,
      terminalId: json['terminalId'],
      positionInQueue: json['positionInQueue'] ?? 0,
      estimatedWaitMinutes: json['estimatedWaitMinutes'] ?? 0,
    );
  }
}

enum QueueStatus {
  waiting,
  called,
  boarding,
  completed,
  expired,
  cancelled,
}

class QueueTokenAdapter extends TypeAdapter<QueueToken> {
  @override
  final int typeId = 2;
  
  @override
  QueueToken read(BinaryReader reader) {
    return QueueToken(
      id: reader.readString(),
      routeId: reader.readString(),
      userId: reader.readString(),
      tokenNumber: reader.readInt(),
      status: QueueStatus.values[reader.readInt()],
      createdAt: DateTime.parse(reader.readString()),
      estimatedTime: reader.readBool() ? DateTime.parse(reader.readString()) : null,
      calledAt: reader.readBool() ? DateTime.parse(reader.readString()) : null,
      boardedAt: reader.readBool() ? DateTime.parse(reader.readString()) : null,
      expiredAt: reader.readBool() ? DateTime.parse(reader.readString()) : null,
      terminalId: reader.readString(),
      positionInQueue: reader.readInt(),
      estimatedWaitMinutes: reader.readInt(),
    );
  }
  
  @override
  void write(BinaryWriter writer, QueueToken obj) {
    writer.writeString(obj.id);
    writer.writeString(obj.routeId);
    writer.writeString(obj.userId);
    writer.writeInt(obj.tokenNumber);
    writer.writeInt(obj.status.index);
    writer.writeString(obj.createdAt.toIso8601String());
    writer.writeBool(obj.estimatedTime != null);
    if (obj.estimatedTime != null) {
      writer.writeString(obj.estimatedTime!.toIso8601String());
    }
    writer.writeBool(obj.calledAt != null);
    if (obj.calledAt != null) {
      writer.writeString(obj.calledAt!.toIso8601String());
    }
    writer.writeBool(obj.boardedAt != null);
    if (obj.boardedAt != null) {
      writer.writeString(obj.boardedAt!.toIso8601String());
    }
    writer.writeBool(obj.expiredAt != null);
    if (obj.expiredAt != null) {
      writer.writeString(obj.expiredAt!.toIso8601String());
    }
    writer.writeString(obj.terminalId);
    writer.writeInt(obj.positionInQueue);
    writer.writeInt(obj.estimatedWaitMinutes);
  }
}

// ============================================================
// BOOKING MODEL
// ============================================================

@HiveType(typeId: 3)
class Booking {
  @HiveField(0)
  final String id;
  
  @HiveField(1)
  final String userId;
  
  @HiveField(2)
  final String routeId;
  
  @HiveField(3)
  final String routeName;
  
  @HiveField(4)
  final DateTime bookingDate;
  
  @HiveField(5)
  final DateTime travelDate;
  
  @HiveField(6)
  final int numberOfSeats;
  
  @HiveField(7)
  final double totalFare;
  
  @HiveField(8)
  final BookingStatus status;
  
  @HiveField(9)
  final String? seatNumbers;
  
  @HiveField(10)
  final String? qrCode;
  
  @HiveField(11)
  final String terminalId;
  
  @HiveField(12)
  final String? busId;
  
  @HiveField(13)
  final DateTime createdAt;
  
  @HiveField(14)
  DateTime? updatedAt;
  
  Booking({
    required this.id,
    required this.userId,
    required this.routeId,
    required this.routeName,
    required this.bookingDate,
    required this.travelDate,
    required this.numberOfSeats,
    required this.totalFare,
    this.status = BookingStatus.pending,
    this.seatNumbers,
    this.qrCode,
    required this.terminalId,
    this.busId,
    required this.createdAt,
    this.updatedAt,
  });
  
  Booking copyWith({
    String? id,
    String? userId,
    String? routeId,
    String? routeName,
    DateTime? bookingDate,
    DateTime? travelDate,
    int? numberOfSeats,
    double? totalFare,
    BookingStatus? status,
    String? seatNumbers,
    String? qrCode,
    String? terminalId,
    String? busId,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Booking(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      routeId: routeId ?? this.routeId,
      routeName: routeName ?? this.routeName,
      bookingDate: bookingDate ?? this.bookingDate,
      travelDate: travelDate ?? this.travelDate,
      numberOfSeats: numberOfSeats ?? this.numberOfSeats,
      totalFare: totalFare ?? this.totalFare,
      status: status ?? this.status,
      seatNumbers: seatNumbers ?? this.seatNumbers,
      qrCode: qrCode ?? this.qrCode,
      terminalId: terminalId ?? this.terminalId,
      busId: busId ?? this.busId,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
  
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'userId': userId,
      'routeId': routeId,
      'routeName': routeName,
      'bookingDate': bookingDate.toIso8601String(),
      'travelDate': travelDate.toIso8601String(),
      'numberOfSeats': numberOfSeats,
      'totalFare': totalFare,
      'status': status.toString(),
      'seatNumbers': seatNumbers,
      'qrCode': qrCode,
      'terminalId': terminalId,
      'busId': busId,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt?.toIso8601String(),
    };
  }
  
  factory Booking.fromJson(Map<String, dynamic> json) {
    return Booking(
      id: json['id'],
      userId: json['userId'],
      routeId: json['routeId'],
      routeName: json['routeName'],
      bookingDate: DateTime.parse(json['bookingDate']),
      travelDate: DateTime.parse(json['travelDate']),
      numberOfSeats: json['numberOfSeats'],
      totalFare: json['totalFare']?.toDouble() ?? 0.0,
      status: BookingStatus.values.firstWhere(
        (e) => e.toString() == json['status'],
        orElse: () => BookingStatus.pending,
      ),
      seatNumbers: json['seatNumbers'],
      qrCode: json['qrCode'],
      terminalId: json['terminalId'],
      busId: json['busId'],
      createdAt: DateTime.parse(json['createdAt']),
      updatedAt: json['updatedAt'] != null 
          ? DateTime.parse(json['updatedAt']) 
          : null,
    );
  }
}

enum BookingStatus {
  pending,
  confirmed,
  completed,
  cancelled,
  expired,
}

class BookingAdapter extends TypeAdapter<Booking> {
  @override
  final int typeId = 3;
  
  @override
  Booking read(BinaryReader reader) {
    return Booking(
      id: reader.readString(),
      userId: reader.readString(),
      routeId: reader.readString(),
      routeName: reader.readString(),
      bookingDate: DateTime.parse(reader.readString()),
      travelDate: DateTime.parse(reader.readString()),
      numberOfSeats: reader.readInt(),
      totalFare: reader.readDouble(),
      status: BookingStatus.values[reader.readInt()],
      seatNumbers: reader.readString(),
      qrCode: reader.readString(),
      terminalId: reader.readString(),
      busId: reader.readString(),
      createdAt: DateTime.parse(reader.readString()),
      updatedAt: reader.readBool() ? DateTime.parse(reader.readString()) : null,
    );
  }
  
  @override
  void write(BinaryWriter writer, Booking obj) {
    writer.writeString(obj.id);
    writer.writeString(obj.userId);
    writer.writeString(obj.routeId);
    writer.writeString(obj.routeName);
    writer.writeString(obj.bookingDate.toIso8601String());
    writer.writeString(obj.travelDate.toIso8601String());
    writer.writeInt(obj.numberOfSeats);
    writer.writeDouble(obj.totalFare);
    writer.writeInt(obj.status.index);
    writer.writeString(obj.seatNumbers ?? '');
    writer.writeString(obj.qrCode ?? '');
    writer.writeString(obj.terminalId);
    writer.writeString(obj.busId ?? '');
    writer.writeString(obj.createdAt.toIso8601String());
    writer.writeBool(obj.updatedAt != null);
    if (obj.updatedAt != null) {
      writer.writeString(obj.updatedAt!.toIso8601String());
    }
  }
}

// ============================================================
// STORAGE SERVICE
// ============================================================

class StorageService {
  static final StorageService _instance = StorageService._internal();
  factory StorageService() => _instance;
  StorageService._internal();
  
  late Box _userBox;
  late Box _routeBox;
  late Box _tokenBox;
  late Box _bookingBox;
  late SharedPreferences _prefs;
  
  Future<void> init() async {
    _userBox = await Hive.openBox('users');
    _routeBox = await Hive.openBox('routes');
    _tokenBox = await Hive.openBox('tokens');
    _bookingBox = await Hive.openBox('bookings');
    _prefs = await SharedPreferences.getInstance();
  }
  
  // User storage
  Future<void> saveUser(User user) async {
    await _userBox.put(user.id, user);
  }
  
  User? getUser(String id) {
    return _userBox.get(id);
  }
  
  Future<void> deleteUser(String id) async {
    await _userBox.delete(id);
  }
  
  // Route storage
  Future<void> saveRoute(Route route) async {
    await _routeBox.put(route.id, route);
  }
  
  Route? getRoute(String id) {
    return _routeBox.get(id);
  }
  
  List<Route> getAllRoutes() {
    return _routeBox.values.cast<Route>().toList();
  }
  
  // Token storage
  Future<void> saveToken(QueueToken token) async {
    await _tokenBox.put(token.id, token);
  }
  
  QueueToken? getToken(String id) {
    return _tokenBox.get(id);
  }
  
  List<QueueToken> getAllTokens() {
    return _tokenBox.values.cast<QueueToken>().toList();
  }
  
  Future<void> deleteToken(String id) async {
    await _tokenBox.delete(id);
  }
  
  // Booking storage
  Future<void> saveBooking(Booking booking) async {
    await _bookingBox.put(booking.id, booking);
  }
  
  Booking? getBooking(String id) {
    return _bookingBox.get(id);
  }
  
  List<Booking> getAllBookings() {
    return _bookingBox.values.cast<Booking>().toList();
  }
  
  // SharedPreferences helpers
  Future<void> saveVerificationId(String id) async {
    await _prefs.setString('verificationId', id);
  }
  
  String? getVerificationId() {
    return _prefs.getString('verificationId');
  }
  
  Future<void> saveAuthToken(String token) async {
    await _prefs.setString('authToken', token);
  }
  
  String? getAuthToken() {
    return _prefs.getString('authToken');
  }
  
  Future<void> clearAll() async {
    await _userBox.clear();
    await _routeBox.clear();
    await _tokenBox.clear();
    await _bookingBox.clear();
    await _prefs.clear();
  }
}

// ============================================================
// AUTH SERVICE
// ============================================================

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final StorageService _storage = StorageService();
  
  Stream<User?> get authStateChanges => _auth.authStateChanges();
  User? get currentUser => _auth.currentUser;
  
  Future<void> signInWithPhoneNumber(String phoneNumber) async {
    await _auth.verifyPhoneNumber(
      phoneNumber: phoneNumber,
      verificationCompleted: (PhoneAuthCredential credential) async {
        await _auth.signInWithCredential(credential);
      },
      verificationFailed: (FirebaseAuthException e) {
        throw Exception('Verification failed: ${e.message}');
      },
      codeSent: (String verificationId, int? resendToken) {
        _storage.saveVerificationId(verificationId);
      },
      codeAutoRetrievalTimeout: (String verificationId) {},
    );
  }
  
  Future<User> verifyOTP(String verificationId, String smsCode) async {
    try {
      PhoneAuthCredential credential = PhoneAuthProvider.credential(
        verificationId: verificationId,
        smsCode: smsCode,
      );
      
      UserCredential userCredential = await _auth.signInWithCredential(credential);
      User? firebaseUser = userCredential.user;
      
      if (firebaseUser == null) {
        throw Exception('Authentication failed');
      }
      
      DocumentSnapshot userDoc = await _firestore
          .collection('users')
          .doc(firebaseUser.uid)
          .get();
      
      if (userDoc.exists) {
        return User.fromJson(userDoc.data() as Map<String, dynamic>);
      } else {
        User newUser = User(
          id: firebaseUser.uid,
          phoneNumber: firebaseUser.phoneNumber ?? '',
          createdAt: DateTime.now(),
        );
        
        await _firestore
            .collection('users')
            .doc(firebaseUser.uid)
            .set(newUser.toJson());
        
        return newUser;
      }
    } catch (e) {
      throw Exception('OTP verification failed: $e');
    }
  }
  
  Future<void> signOut() async {
    await _auth.signOut();
    await _storage.clearAll();
  }
  
  Future<User> getUserData(String userId) async {
    try {
      DocumentSnapshot doc = await _firestore
          .collection('users')
          .doc(userId)
          .get();
      
      if (doc.exists) {
        return User.fromJson(doc.data() as Map<String, dynamic>);
      } else {
        throw Exception('User not found');
      }
    } catch (e) {
      throw Exception('Failed to get user data: $e');
    }
  }
  
  Future<void> updateUserData(User user) async {
    try {
      await _firestore
          .collection('users')
          .doc(user.id)
          .update(user.toJson());
    } catch (e) {
      throw Exception('Failed to update user data: $e');
    }
  }
  
  Future<void> updateBalance(String userId, double amount) async {
    try {
      await _firestore
          .collection('users')
          .doc(userId)
          .update({
            'balance': FieldValue.increment(amount),
          });
    } catch (e) {
      throw Exception('Failed to update balance: $e');
    }
  }
}

// ============================================================
// QUEUE SERVICE
// ============================================================

class QueueService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final StorageService _storage = StorageService();
  
  Future<QueueToken> joinQueue(String routeId, String userId, String terminalId) async {
    try {
      // Get current queue length for route
      DocumentSnapshot routeDoc = await _firestore
          .collection('routes')
          .doc(routeId)
          .get();
      
      int currentQueueLength = routeDoc.data()?['currentQueueLength'] ?? 0;
      int tokenNumber = currentQueueLength + 1;
      
      // Create queue token
      QueueToken token = QueueToken(
        id: _firestore.collection('tokens').doc().id,
        routeId: routeId,
        userId: userId,
        tokenNumber: tokenNumber,
        createdAt: DateTime.now(),
        terminalId: terminalId,
        positionInQueue: tokenNumber,
        estimatedWaitMinutes: tokenNumber * 5, // 5 minutes per person estimate
      );
      
      // Save to Firestore
      await _firestore
          .collection('tokens')
          .doc(token.id)
          .set(token.toJson());
      
      // Update route queue length
      await _firestore
          .collection('routes')
          .doc(routeId)
          .update({
            'currentQueueLength': FieldValue.increment(1),
          });
      
      // Save locally
      await _storage.saveToken(token);
      
      return token;
    } catch (e) {
      throw Exception('Failed to join queue: $e');
    }
  }
  
  Stream<QueueToken> getQueueStatus(String tokenId) {
    return _firestore
        .collection('tokens')
        .doc(tokenId)
        .snapshots()
        .map((doc) {
          if (doc.exists) {
            return QueueToken.fromJson(doc.data()!);
          } else {
            throw Exception('Token not found');
          }
        });
  }
  
  Future<void> cancelQueue(String tokenId) async {
    try {
      await _firestore
          .collection('tokens')
          .doc(tokenId)
          .update({
            'status': QueueStatus.cancelled.toString(),
          });
      
      await _storage.deleteToken(tokenId);
    } catch (e) {
      throw Exception('Failed to cancel queue: $e');
    }
  }
  
  Future<void> callToken(String tokenId) async {
    try {
      await _firestore
          .collection('tokens')
          .doc(tokenId)
          .update({
            'status': QueueStatus.called.toString(),
            'calledAt': DateTime.now().toIso8601String(),
          });
    } catch (e) {
      throw Exception('Failed to call token: $e');
    }
  }
  
  Future<List<QueueToken>> getUserQueueHistory(String userId) async {
    try {
      QuerySnapshot snapshot = await _firestore
          .collection('tokens')
          .where('userId', isEqualTo: userId)
          .orderBy('createdAt', descending: true)
          .limit(50)
          .get();
      
      return snapshot.docs
          .map((doc) => QueueToken.fromJson(doc.data() as Map<String, dynamic>))
          .toList();
    } catch (e) {
      throw Exception('Failed to get queue history: $e');
    }
  }
  
  Future<QueueToken?> getActiveToken(String userId) async {
    try {
      QuerySnapshot snapshot = await _firestore
          .collection('tokens')
          .where('userId', isEqualTo: userId)
          .where('status', whereIn: [
            QueueStatus.waiting.toString(),
            QueueStatus.called.toString(),
            QueueStatus.boarding.toString(),
          ])
          .orderBy('createdAt', descending: true)
          .limit(1)
          .get();
      
      if (snapshot.docs.isNotEmpty) {
        return QueueToken.fromJson(snapshot.docs.first.data() as Map<String, dynamic>);
      }
      return null;
    } catch (e) {
      throw Exception('Failed to get active token: $e');
    }
  }
}

// ============================================================
// PAYMENT SERVICE
// ============================================================

class PaymentService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final StorageService _storage = StorageService();
  
  Future<String> processPayment({
    required String userId,
    required String routeId,
    required double amount,
    required PaymentMethod method,
  }) async {
    try {
      // Create payment record
      String paymentId = _firestore.collection('payments').doc().id;
      
      Map<String, dynamic> paymentData = {
        'id': paymentId,
        'userId': userId,
        'routeId': routeId,
        'amount': amount,
        'method': method.toString(),
        'status': 'pending',
        'createdAt': DateTime.now().toIso8601String(),
      };
      
      await _firestore
          .collection('payments')
          .doc(paymentId)
          .set(paymentData);
      
      // Simulate Telebirr/CBE Birr integration
      // In production, integrate with actual Telebirr/CBE Birr APIs
      await _simulateTeleBirrPayment(amount);
      
      // Update payment status
      await _firestore
          .collection('payments')
          .doc(paymentId)
          .update({
            'status': 'completed',
            'completedAt': DateTime.now().toIso8601String(),
          });
      
      // Update user balance
      await _firestore
          .collection('users')
          .doc(userId)
          .update({
            'balance': FieldValue.increment(-amount),
          });
      
      return paymentId;
    } catch (e) {
      throw Exception('Payment processing failed: $e');
    }
  }
  
  Future<void> _simulateTeleBirrPayment(double amount) async {
    // Simulate network delay
    await Future.delayed(Duration(seconds: 2));
    // In production, implement actual Telebirr/CBE Birr API integration
  }
  
  Future<double> getUserBalance(String userId) async {
    try {
      DocumentSnapshot doc = await _firestore
          .collection('users')
          .doc(userId)
          .get();
      
      if (doc.exists) {
        return (doc.data() as Map<String, dynamic>)['balance']?.toDouble() ?? 0.0;
      }
      return 0.0;
    } catch (e) {
      throw Exception('Failed to get balance: $e');
    }
  }
  
  Future<void> addBalance(String userId, double amount) async {
    try {
      await _firestore
          .collection('users')
          .doc(userId)
          .update({
            'balance': FieldValue.increment(amount),
          });
    } catch (e) {
      throw Exception('Failed to add balance: $e');
    }
  }
}

enum PaymentMethod {
  telebirr,
  cbeBirr,
  cash,
  wallet,
}

// ============================================================
// ROUTE SERVICE
// ============================================================

class RouteService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final StorageService _storage = StorageService();
  
  Future<List<Route>> getAvailableRoutes() async {
    try {
      QuerySnapshot snapshot = await _firestore
          .collection('routes')
          .where('isActive', isEqualTo: true)
          .get();
      
      List<Route> routes = snapshot.docs
          .map((doc) => Route.fromJson(doc.data() as Map<String, dynamic>))
          .toList();
      
      // Cache routes locally
      for (var route in routes) {
        await _storage.saveRoute(route);
      }
      
      return routes;
    } catch (e) {
      // Return cached routes if offline
      return _storage.getAllRoutes();
    }
  }
  
  Stream<List<Route>> getRouteUpdates() {
    return _firestore
        .collection('routes')
        .where('isActive', isEqualTo: true)
        .snapshots()
        .map((snapshot) {
          return snapshot.docs
              .map((doc) => Route.fromJson(doc.data() as Map<String, dynamic>))
              .toList();
        });
  }
  
  Future<Route> getRoute(String routeId) async {
    try {
      DocumentSnapshot doc = await _firestore
          .collection('routes')
          .doc(routeId)
          .get();
      
      if (doc.exists) {
        return Route.fromJson(doc.data() as Map<String, dynamic>);
      } else {
        throw Exception('Route not found');
      }
    } catch (e) {
      throw Exception('Failed to get route: $e');
    }
  }
  
  Future<List<Route>> searchRoutes(String query) async {
    try {
      // Simple search - in production implement more robust search
      List<Route> allRoutes = await getAvailableRoutes();
      return allRoutes
          .where((route) =>
              route.name.toLowerCase().contains(query.toLowerCase()) ||
              route.originTerminalName.toLowerCase().contains(query.toLowerCase()) ||
              route.destinationTerminalName.toLowerCase().contains(query.toLowerCase()))
          .toList();
    } catch (e) {
      throw Exception('Failed to search routes: $e');
    }
  }
}

// ============================================================
// BOOKING SERVICE
// ============================================================

class BookingService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final StorageService _storage = StorageService();
  
  Future<Booking> createBooking(Booking booking) async {
    try {
      // Create booking in Firestore
      await _firestore
          .collection('bookings')
          .doc(booking.id)
          .set(booking.toJson());
      
      // Save locally
      await _storage.saveBooking(booking);
      
      // Generate QR code
      String qrCode = await _generateQRCode(booking.id);
      Booking updatedBooking = booking.copyWith(qrCode: qrCode);
      
      // Update with QR code
      await _firestore
          .collection('bookings')
          .doc(booking.id)
          .update({'qrCode': qrCode});
      
      return updatedBooking;
    } catch (e) {
      throw Exception('Failed to create booking: $e');
    }
  }
  
  Future<String> _generateQRCode(String bookingId) async {
    // In production, generate QR code with secure data
    return bookingId;
  }
  
  Stream<Booking> getBookingUpdates(String bookingId) {
    return _firestore
        .collection('bookings')
        .doc(bookingId)
        .snapshots()
        .map((doc) {
          if (doc.exists) {
            return Booking.fromJson(doc.data() as Map<String, dynamic>);
          } else {
            throw Exception('Booking not found');
          }
        });
  }
  
  Future<List<Booking>> getUserBookings(String userId) async {
    try {
      QuerySnapshot snapshot = await _firestore
          .collection('bookings')
          .where('userId', isEqualTo: userId)
          .orderBy('travelDate', descending: true)
          .limit(50)
          .get();
      
      return snapshot.docs
          .map((doc) => Booking.fromJson(doc.data() as Map<String, dynamic>))
          .toList();
    } catch (e) {
      throw Exception('Failed to get bookings: $e');
    }
  }
  
  Future<void> cancelBooking(String bookingId) async {
    try {
      await _firestore
          .collection('bookings')
          .doc(bookingId)
          .update({
            'status': BookingStatus.cancelled.toString(),
            'updatedAt': DateTime.now().toIso8601String(),
          });
    } catch (e) {
      throw Exception('Failed to cancel booking: $e');
    }
  }
  
  Future<Booking> confirmBooking(String bookingId) async {
    try {
      await _firestore
          .collection('bookings')
          .doc(bookingId)
          .update({
            'status': BookingStatus.confirmed.toString(),
            'updatedAt': DateTime.now().toIso8601String(),
          });
      
      return (await getBookingUpdates(bookingId).first);
    } catch (e) {
      throw Exception('Failed to confirm booking: $e');
    }
  }
}

// ============================================================
// PROVIDERS (STATE MANAGEMENT)
// ============================================================

class AuthProvider extends ChangeNotifier {
  final AuthService _authService = AuthService();
  final StorageService _storage = StorageService();
  
  User? _user;
  bool _isLoading = true;
  bool _isAuthenticated = false;
  String? _errorMessage;
  
  User? get user => _user;
  bool get isLoading => _isLoading;
  bool get isAuthenticated => _isAuthenticated;
  String? get errorMessage => _errorMessage;
  
  AuthProvider() {
    _initAuth();
  }
  
  void _initAuth() {
    _authService.authStateChanges.listen((firebaseUser) async {
      if (firebaseUser != null) {
        try {
          _user = await _authService.getUserData(firebaseUser.uid);
          _isAuthenticated = true;
          await _storage.saveUser(_user!);
        } catch (e) {
          _errorMessage = e.toString();
          _isAuthenticated = false;
        }
      } else {
        _user = null;
        _isAuthenticated = false;
      }
      _isLoading = false;
      notifyListeners();
    });
  }
  
  Future<void> signInWithPhone(String phoneNumber) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    
    try {
      await _authService.signInWithPhoneNumber(phoneNumber);
    } catch (e) {
      _errorMessage = e.toString();
      _isLoading = false;
      notifyListeners();
      rethrow;
    }
  }
  
  Future<void> verifyOTP(String smsCode) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    
    try {
      String? verificationId = _storage.getVerificationId();
      if (verificationId == null) {
        throw Exception('Verification ID not found');
      }
      _user = await _authService.verifyOTP(verificationId, smsCode);
      _isAuthenticated = true;
    } catch (e) {
      _errorMessage = e.toString();
      _isAuthenticated = false;
      notifyListeners();
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
  
  Future<void> signOut() async {
    _isLoading = true;
    notifyListeners();
    
    try {
      await _authService.signOut();
      _user = null;
      _isAuthenticated = false;
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
  
  void updateUser(User user) {
    _user = user;
    notifyListeners();
  }
}

class QueueProvider extends ChangeNotifier {
  final QueueService _queueService = QueueService();
  final StorageService _storage = StorageService();
  
  QueueToken? _activeToken;
  List<QueueToken> _queueHistory = [];
  bool _isLoading = false;
  String? _errorMessage;
  
  QueueToken? get activeToken => _activeToken;
  List<QueueToken> get queueHistory => _queueHistory;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  
  Future<void> joinQueue(String routeId, String terminalId) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    
    try {
      _activeToken = await _queueService.joinQueue(
        routeId,
        _storage.getUser('currentUser')!.id,
        terminalId,
      );
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
  
  Future<void> cancelQueue() async {
    if (_activeToken == null) return;
    
    _isLoading = true;
    notifyListeners();
    
    try {
      await _queueService.cancelQueue(_activeToken!.id);
      _activeToken = null;
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
  
  Future<void> loadActiveToken() async {
    try {
      String userId = _storage.getUser('currentUser')!.id;
      _activeToken = await _queueService.getActiveToken(userId);
    } catch (e) {
      _errorMessage = e.toString();
    }
    notifyListeners();
  }
  
  Future<void> loadQueueHistory() async {
    try {
      String userId = _storage.getUser('currentUser')!.id;
      _queueHistory = await _queueService.getUserQueueHistory(userId);
    } catch (e) {
      _errorMessage = e.toString();
    }
    notifyListeners();
  }
  
  void updateActiveToken(QueueToken token) {
    _activeToken = token;
    notifyListeners();
  }
}

class RouteProvider extends ChangeNotifier {
  final RouteService _routeService = RouteService();
  
  List<Route> _routes = [];
  Route? _selectedRoute;
  bool _isLoading = false;
  String? _errorMessage;
  String _searchQuery = '';
  
  List<Route> get routes => _routes;
  List<Route> get filteredRoutes {
    if (_searchQuery.isEmpty) return _routes;
    return _routes.where((route) =>
        route.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
        route.originTerminalName.toLowerCase().contains(_searchQuery.toLowerCase()) ||
        route.destinationTerminalName.toLowerCase().contains(_searchQuery.toLowerCase())
    ).toList();
  }
  Route? get selectedRoute => _selectedRoute;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  
  Future<void> loadRoutes() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    
    try {
      _routes = await _routeService.getAvailableRoutes();
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
  
  void selectRoute(Route route) {
    _selectedRoute = route;
    notifyListeners();
  }
  
  void searchRoutes(String query) {
    _searchQuery = query;
    notifyListeners();
  }
}

class BookingProvider extends ChangeNotifier {
  final BookingService _bookingService = BookingService();
  
  List<Booking> _bookings = [];
  Booking? _selectedBooking;
  bool _isLoading = false;
  String? _errorMessage;
  
  List<Booking> get bookings => _bookings;
  Booking? get selectedBooking => _selectedBooking;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  
  Future<void> createBooking(Booking booking) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    
    try {
      _selectedBooking = await _bookingService.createBooking(booking);
      await loadBookings();
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
  
  Future<void> loadBookings() async {
    _isLoading = true;
    notifyListeners();
    
    try {
      String userId = StorageService().getUser('currentUser')!.id;
      _bookings = await _bookingService.getUserBookings(userId);
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
  
  Future<void> cancelBooking(String bookingId) async {
    _isLoading = true;
    notifyListeners();
    
    try {
      await _bookingService.cancelBooking(bookingId);
      await loadBookings();
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
  
  void selectBooking(Booking booking) {
    _selectedBooking = booking;
    notifyListeners();
  }
}

// ============================================================
// THEME
// ============================================================

class AppTheme {
  static ThemeData lightTheme = ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    colorScheme: ColorScheme.fromSeed(
      seedColor: const Color(0xFF1976D2),
      brightness: Brightness.light,
    ),
    fontFamily: GoogleFonts.inter().fontFamily,
    appBarTheme: const AppBarTheme(
      elevation: 0,
      centerTitle: true,
      systemOverlayStyle: SystemUiOverlayStyle.dark,
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        elevation: 0,
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.grey.shade50,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: Colors.grey.shade200),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Colors.blue, width: 2),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
    ),
    cardTheme: CardTheme(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      clipBehavior: Clip.antiAlias,
    ),
    bottomNavigationBarTheme: const BottomNavigationBarThemeData(
      type: BottomNavigationBarType.fixed,
      elevation: 8,
      selectedItemColor: Colors.blue,
      unselectedItemColor: Colors.grey,
    ),
  );
  
  static ThemeData darkTheme = ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    colorScheme: ColorScheme.fromSeed(
      seedColor: const Color(0xFF1976D2),
      brightness: Brightness.dark,
    ),
    fontFamily: GoogleFonts.inter().fontFamily,
    appBarTheme: const AppBarTheme(
      elevation: 0,
      centerTitle: true,
      systemOverlayStyle: SystemUiOverlayStyle.light,
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        elevation: 0,
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.grey.shade800,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: Colors.grey.shade700),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Colors.blue, width: 2),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
    ),
    cardTheme: CardTheme(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      clipBehavior: Clip.antiAlias,
    ),
  );
}

// ============================================================
// CUSTOM WIDGETS
// ============================================================

class CustomButton extends StatelessWidget {
  final String text;
  final VoidCallback onPressed;
  final bool isLoading;
  final bool isOutlined;
  final Color? color;
  final IconData? icon;
  final double width;
  
  const CustomButton({
    super.key,
    required this.text,
    required this.onPressed,
    this.isLoading = false,
    this.isOutlined = false,
    this.color,
    this.icon,
    this.width = double.infinity,
  });
  
  @override
  Widget build(BuildContext context) {
    if (isOutlined) {
      return SizedBox(
        width: width,
        child: OutlinedButton.icon(
          onPressed: isLoading ? null : onPressed,
          icon: icon != null ? Icon(icon) : const SizedBox.shrink(),
          label: isLoading
              ? const SizedBox(
                  height: 20,
                  width: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(text),
          style: OutlinedButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 16),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
      );
    }
    
    return SizedBox(
      width: width,
      child: ElevatedButton(
        onPressed: isLoading ? null : onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          padding: const EdgeInsets.symmetric(vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        child: isLoading
            ? const SizedBox(
                height: 20,
                width: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (icon != null) ...[
                    Icon(icon, color: Colors.white),
                    const SizedBox(width: 8),
                  ],
                  Text(
                    text,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

class CustomTextField extends StatelessWidget {
  final String label;
  final String? hint;
  final TextEditingController? controller;
  final TextInputType keyboardType;
  final bool obscureText;
  final String? Function(String?)? validator;
  final void Function(String)? onChanged;
  final Widget? suffixIcon;
  final Widget? prefixIcon;
  final int? maxLines;
  
  const CustomTextField({
    super.key,
    required this.label,
    this.hint,
    this.controller,
    this.keyboardType = TextInputType.text,
    this.obscureText = false,
    this.validator,
    this.onChanged,
    this.suffixIcon,
    this.prefixIcon,
    this.maxLines = 1,
  });
  
  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 14,
          ),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          obscureText: obscureText,
          validator: validator,
          onChanged: onChanged,
          maxLines: maxLines,
          decoration: InputDecoration(
            hintText: hint,
            suffixIcon: suffixIcon,
            prefixIcon: prefixIcon,
          ),
        ),
      ],
    );
  }
}

class RouteCard extends StatelessWidget {
  final Route route;
  final VoidCallback? onTap;
  
  const RouteCard({
    super.key,
    required this.route,
    this.onTap,
  });
  
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.primaryContainer,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      route.routeType == RouteType.minibus
                          ? Icons.directions_bus
                          : route.routeType == RouteType.cityBus
                              ? Icons.bus_alert
                              : Icons.directions_bus,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          route.name,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${route.originTerminalName} → ${route.destinationTerminalName}',
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.grey.shade600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        'ETB ${route.fare.toStringAsFixed(2)}',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.green,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${route.estimatedDurationMinutes} min',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  _buildInfoChip(
                    'Queue: ${route.currentQueueLength}',
                    Icons.person,
                  ),
                  const SizedBox(width: 8),
                  _buildInfoChip(
                    'Available: ${route.availableVehicles}',
                    Icons.directions_bus,
                  ),
                  const SizedBox(width: 8),
                  _buildInfoChip(
                    route.isActive ? 'Active' : 'Inactive',
                    route.isActive ? Icons.check_circle : Icons.cancel,
                    color: route.isActive ? Colors.green : Colors.red,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
  
  Widget _buildInfoChip(String label, IconData icon, {Color? color}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color?.withOpacity(0.1) ?? Colors.grey.withOpacity(0.1),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color ?? Colors.grey),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              color: color ?? Colors.grey,
            ),
          ),
        ],
      ),
    );
  }
}

class QueueStatusCard extends StatelessWidget {
  final QueueToken token;
  final VoidCallback? onCancel;
  
  const QueueStatusCard({
    super.key,
    required this.token,
    this.onCancel,
  });
  
  @override
  Widget build(BuildContext context) {
    String statusText = token.status.toString().split('.').last;
    IconData statusIcon;
    Color statusColor;
    
    switch (token.status) {
      case QueueStatus.waiting:
        statusIcon = Icons.hourglass_top;
        statusColor = Colors.orange;
        break;
      case QueueStatus.called:
        statusIcon = Icons.notifications_active;
        statusColor = Colors.green;
        break;
      case QueueStatus.boarding:
        statusIcon = Icons.directions_bus;
        statusColor = Colors.blue;
        break;
      case QueueStatus.completed:
        statusIcon = Icons.check_circle;
        statusColor = Colors.green;
        break;
      case QueueStatus.expired:
        statusIcon = Icons.timer_off;
        statusColor = Colors.red;
        break;
      case QueueStatus.cancelled:
        statusIcon = Icons.cancel;
        statusColor = Colors.red;
        break;
    }
    
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Queue Status',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: statusColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    children: [
                      Icon(statusIcon, size: 16, color: statusColor),
                      const SizedBox(width: 4),
                      Text(
                        statusText,
                        style: TextStyle(
                          color: statusColor,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const Divider(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildStatusItem(
                  'Token #',
                  token.tokenNumber.toString(),
                  Colors.blue,
                ),
                _buildStatusItem(
                  'Position',
                  token.positionInQueue.toString(),
                  Colors.orange,
                ),
                _buildStatusItem(
                  'Wait Time',
                  '${token.estimatedWaitMinutes} min',
                  Colors.green,
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (token.status == QueueStatus.waiting)
              CustomButton(
                text: 'Cancel Queue',
                onPressed: onCancel ?? () {},
                isOutlined: true,
                color: Colors.red,
              ),
            if (token.status == QueueStatus.called)
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.green.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.green),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.check_circle, color: Colors.green),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Your bus is ready! Please proceed to boarding.',
                        style: TextStyle(
                          color: Colors.green,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
  
  Widget _buildStatusItem(String label, String value, Color color) {
    return Column(
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: Colors.grey.shade600,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
      ],
    );
  }
}

// ============================================================
// SCREENS
// ============================================================

class GuzoSmartApp extends StatelessWidget {
  const GuzoSmartApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => QueueProvider()),
        ChangeNotifierProvider(create: (_) => RouteProvider()),
        ChangeNotifierProvider(create: (_) => BookingProvider()),
      ],
      child: MaterialApp(
        title: 'GuzoSmart',
        theme: AppTheme.lightTheme,
        darkTheme: AppTheme.darkTheme,
        themeMode: ThemeMode.light,
        debugShowCheckedModeBanner: false,
        home: const AuthWrapper(),
        routes: {
          '/login': (context) => const LoginScreen(),
          '/home': (context) => const HomeScreen(),
          '/splash': (context) => const SplashScreen(),
        },
      ),
    );
  }
}

class AuthWrapper extends StatelessWidget {
  const AuthWrapper({super.key});

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    
    if (authProvider.isLoading) {
      return const SplashScreen();
    }
    
    if (authProvider.isAuthenticated) {
      return const HomeScreen();
    }
    
    return const LoginScreen();
  }
}

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(seconds: 2), () {
      // Navigation handled by AuthWrapper
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primary,
                borderRadius: BorderRadius.circular(30),
              ),
              child: const Icon(
                Icons.directions_bus,
                size: 60,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              'GuzoSmart',
              style: TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Smart Public Transit & Digital Queue System',
              style: TextStyle(
                fontSize: 16,
                color: Colors.grey.shade600,
              ),
            ),
            const SizedBox(height: 40),
            const CircularProgressIndicator(),
          ],
        ),
      ),
    );
  }
}

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _otpController = TextEditingController();
  bool _isOtpSent = false;
  bool _isLoading = false;
  String? _errorMessage;
  
  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              const Spacer(),
              Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.primary,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Icon(
                  Icons.directions_bus,
                  size: 40,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 24),
              Text(
                'Welcome to GuzoSmart',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                _isOtpSent
                    ? 'Enter the verification code sent to your phone'
                    : 'Enter your phone number to get started',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.grey.shade600,
                ),
              ),
              const SizedBox(height: 32),
              if (_errorMessage != null) ...[
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.red.shade50,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.red.shade200),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.error, color: Colors.red.shade700),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _errorMessage!,
                          style: TextStyle(color: Colors.red.shade700),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ],
              if (!_isOtpSent) ...[
                CustomTextField(
                  label: 'Phone Number',
                  hint: '09XXXXXXXX',
                  controller: _phoneController,
                  keyboardType: TextInputType.phone,
                  prefixIcon: const Icon(Icons.phone),
                ),
                const SizedBox(height: 16),
                CustomButton(
                  text: 'Send OTP',
                  onPressed: () async {
                    if (_phoneController.text.isEmpty) {
                      setState(() {
                        _errorMessage = 'Please enter your phone number';
                      });
                      return;
                    }
                    
                    setState(() {
                      _isLoading = true;
                      _errorMessage = null;
                    });
                    
                    try {
                      await authProvider.signInWithPhone(
                        _phoneController.text,
                      );
                      setState(() {
                        _isOtpSent = true;
                        _isLoading = false;
                      });
                    } catch (e) {
                      setState(() {
                        _errorMessage = e.toString();
                        _isLoading = false;
                      });
                    }
                  },
                  isLoading: _isLoading,
                ),
              ] else ...[
                CustomTextField(
                  label: 'Verification Code',
                  hint: 'Enter 6-digit code',
                  controller: _otpController,
                  keyboardType: TextInputType.number,
                  prefixIcon: const Icon(Icons.security),
                ),
                const SizedBox(height: 16),
                CustomButton(
                  text: 'Verify & Sign In',
                  onPressed: () async {
                    if (_otpController.text.isEmpty) {
                      setState(() {
                        _errorMessage = 'Please enter the verification code';
                      });
                      return;
                    }
                    
                    setState(() {
                      _isLoading = true;
                      _errorMessage = null;
                    });
                    
                    try {
                      await authProvider.verifyOTP(_otpController.text);
                      setState(() {
                        _isLoading = false;
                      });
                    } catch (e) {
                      setState(() {
                        _errorMessage = e.toString();
                        _isLoading = false;
                      });
                    }
                  },
                  isLoading: _isLoading,
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: () {
                    setState(() {
                      _isOtpSent = false;
                      _otpController.clear();
                      _errorMessage = null;
                    });
                  },
                  child: const Text('Back to phone number'),
                ),
              ],
              const Spacer(),
            ],
          ),
        ),
      ),
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0;
  
  static const List<Widget> _pages = [
    HomeTab(),
    QueueTab(),
    BookingTab(),
    ProfileTab(),
  ];
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _pages[_selectedIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: (index) {
          setState(() {
            _selectedIndex = index;
          });
        },
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home),
            label: 'Home',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.confirmation_number),
            label: 'Queue',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.bookmark),
            label: 'Bookings',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}

class HomeTab extends StatefulWidget {
  const HomeTab({super.key});

  @override
  State<HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<HomeTab> {
  final TextEditingController _searchController = TextEditingController();
  
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<RouteProvider>(context, listen: false).loadRoutes();
      Provider.of<QueueProvider>(context, listen: false).loadActiveToken();
    });
  }
  
  @override
  Widget build(BuildContext context) {
    final routeProvider = Provider.of<RouteProvider>(context);
    final queueProvider = Provider.of<QueueProvider>(context);
    final authProvider = Provider.of<AuthProvider>(context);
    
    return Scaffold(
      appBar: AppBar(
        title: const Text('GuzoSmart'),
        actions: [
          IconButton(
            icon: const Icon(Icons.notifications),
            onPressed: () {},
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          await routeProvider.loadRoutes();
        },
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Welcome section
              Row(
                children: [
                  CircleAvatar(
                    radius: 30,
                    backgroundImage: authProvider.user?.profileImageUrl != null
                        ? NetworkImage(authProvider.user!.profileImageUrl!)
                        : null,
                    child: authProvider.user?.profileImageUrl == null
                        ? Text(
                            authProvider.user?.fullName?.substring(0, 1) ?? 'U',
                            style: const TextStyle(fontSize: 20),
                          )
                        : null,
                  ),
                  const SizedBox(width: 16),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Welcome back,',
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.grey.shade600,
                        ),
                      ),
                      Text(
                        authProvider.user?.fullName ?? 'Commuter',
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.primaryContainer,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.wallet,
                          size: 16,
                          color: Colors.green,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'ETB ${authProvider.user?.balance.toStringAsFixed(2) ?? '0.00'}',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              
              const SizedBox(height: 20),
              
              // Search
              CustomTextField(
                label: '',
                hint: 'Search routes, terminals...',
                controller: _searchController,
                prefixIcon: const Icon(Icons.search),
                onChanged: (value) {
                  routeProvider.searchRoutes(value);
                },
              ),
              
              const SizedBox(height: 20),
              
              // Active queue
              if (queueProvider.activeToken != null) ...[
                QueueStatusCard(
                  token: queueProvider.activeToken!,
                  onCancel: () async {
                    await queueProvider.cancelQueue();
                  },
                ),
                const SizedBox(height: 20),
              ],
              
              // Quick actions
              Row(
                children: [
                  Expanded(
                    child: _buildQuickAction(
                      context,
                      'Join Queue',
                      Icons.confirmation_number,
                      Colors.blue,
                      () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const RouteSelectionScreen(),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildQuickAction(
                      context,
                      'Book Trip',
                      Icons.bookmark,
                      Colors.green,
                      () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const BookingScreen(),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildQuickAction(
                      context,
                      'Balance',
                      Icons.wallet,
                      Colors.orange,
                      () {
                        // Navigate to wallet
                      },
                    ),
                  ),
                ],
              ),
              
              const SizedBox(height: 24),
              
              // Routes section
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Available Routes',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  TextButton(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const RouteSelectionScreen(),
                        ),
                      );
                    },
                    child: const Text('View All'),
                  ),
                ],
              ),
              
              const SizedBox(height: 12),
              
              if (routeProvider.isLoading)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(40),
                    child: CircularProgressIndicator(),
                  ),
                )
              else if (routeProvider.filteredRoutes.isEmpty)
                Center(
                  child: Padding(
                    padding: const EdgeInsets.all(40),
                    child: Column(
                      children: [
                        Icon(
                          Icons.search_off,
                          size: 60,
                          color: Colors.grey.shade400,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'No routes found',
                          style: TextStyle(
                            color: Colors.grey.shade600,
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              else
                ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: routeProvider.filteredRoutes.take(3).length,
                  separatorBuilder: (context, index) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final route = routeProvider.filteredRoutes[index];
                    return RouteCard(
                      route: route,
                      onTap: () {
                        routeProvider.selectRoute(route);
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const QueueScreen(),
                          ),
                        );
                      },
                    );
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }
  
  Widget _buildQuickAction(
    BuildContext context,
    String label,
    IconData icon,
    Color color,
    VoidCallback onTap,
  ) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withOpacity(0.2)),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 28),
            const SizedBox(height: 8),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class QueueTab extends StatelessWidget {
  const QueueTab({super.key});

  @override
  Widget build(BuildContext context) {
    final queueProvider = Provider.of<QueueProvider>(context);
    
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Queue'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Active Queue',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            if (queueProvider.activeToken != null)
              QueueStatusCard(
                token: queueProvider.activeToken!,
                onCancel: () async {
                  await queueProvider.cancelQueue();
                },
              )
            else
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(40),
                  child: Column(
                    children: [
                      Icon(
                        Icons.confirmation_number,
                        size: 60,
                        color: Colors.grey.shade400,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'No active queue',
                        style: TextStyle(
                          fontSize: 16,
                          color: Colors.grey.shade600,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Join a queue from the home screen',
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.grey.shade500,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 24),
            const Text(
              'Queue History',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            if (queueProvider.queueHistory.isEmpty)
              Center(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Text(
                    'No queue history',
                    style: TextStyle(
                      color: Colors.grey.shade600,
                    ),
                  ),
                ),
              )
            else
              Expanded(
                child: ListView.builder(
                  itemCount: queueProvider.queueHistory.length,
                  itemBuilder: (context, index) {
                    final token = queueProvider.queueHistory[index];
                    return Card(
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: token.status == QueueStatus.completed
                              ? Colors.green
                              : token.status == QueueStatus.expired
                                  ? Colors.red
                                  : Colors.orange,
                          child: Text(
                            token.tokenNumber.toString(),
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        title: Text('Token #${token.tokenNumber}'),
                        subtitle: Text(
                          DateFormat('MMM d, hh:mm a').format(token.createdAt),
                        ),
                        trailing: Text(
                          token.status.toString().split('.').last,
                          style: TextStyle(
                            color: token.status == QueueStatus.completed
                                ? Colors.green
                                : token.status == QueueStatus.expired
                                    ? Colors.red
                                    : Colors.orange,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class BookingTab extends StatelessWidget {
  const BookingTab({super.key});

  @override
  Widget build(BuildContext context) {
    final bookingProvider = Provider.of<BookingProvider>(context);
    
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Bookings'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Upcoming Trips',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                ElevatedButton.icon(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const BookingScreen(),
                      ),
                    );
                  },
                  icon: const Icon(Icons.add),
                  label: const Text('Book Now'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (bookingProvider.bookings.isEmpty)
              Expanded(
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.bookmark_border,
                        size: 60,
                        color: Colors.grey.shade400,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'No bookings yet',
                        style: TextStyle(
                          fontSize: 16,
                          color: Colors.grey.shade600,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Book your first trip now!',
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.grey.shade500,
                        ),
                      ),
                    ],
                  ),
                ),
              )
            else
              Expanded(
                child: ListView.builder(
                  itemCount: bookingProvider.bookings.length,
                  itemBuilder: (context, index) {
                    final booking = bookingProvider.bookings[index];
                    return Card(
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: booking.status == BookingStatus.confirmed
                              ? Colors.green
                              : booking.status == BookingStatus.cancelled
                                  ? Colors.red
                                  : Colors.orange,
                          child: Text(
                            booking.numberOfSeats.toString(),
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        title: Text(booking.routeName),
                        subtitle: Text(
                          DateFormat('MMM d, hh:mm a').format(booking.travelDate),
                        ),
                        trailing: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              'ETB ${booking.totalFare.toStringAsFixed(2)}',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                color: Colors.green,
                              ),
                            ),
                            Text(
                              booking.status.toString().split('.').last,
                              style: TextStyle(
                                fontSize: 12,
                                color: booking.status == BookingStatus.confirmed
                                    ? Colors.green
                                    : booking.status == BookingStatus.cancelled
                                        ? Colors.red
                                        : Colors.orange,
                              ),
                            ),
                          ],
                        ),
                        onTap: () {
                          bookingProvider.selectBooking(booking);
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const TicketScreen(),
                            ),
                          );
                        },
                      ),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class ProfileTab extends StatelessWidget {
  const ProfileTab({super.key});

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final user = authProvider.user;
    
    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // Profile header
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Theme.of(context).colorScheme.primary,
                    Theme.of(context).colorScheme.primaryContainer,
                  ],
                ),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 50,
                    backgroundImage: user?.profileImageUrl != null
                        ? NetworkImage(user!.profileImageUrl!)
                        : null,
                    child: user?.profileImageUrl == null
                        ? Text(
                            user?.fullName?.substring(0, 1) ?? 'U',
                            style: const TextStyle(
                              fontSize: 32,
                              color: Colors.white,
                            ),
                          )
                        : null,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    user?.fullName ?? 'Commuter',
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    user?.phoneNumber ?? '',
                    style: const TextStyle(
                      fontSize: 16,
                      color: Colors.white70,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.wallet,
                          color: Colors.white,
                          size: 16,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'ETB ${user?.balance.toStringAsFixed(2) ?? '0.00'}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            
            // Menu items
            _buildMenuItem(
              context,
              'Edit Profile',
              Icons.edit,
              () {},
            ),
            _buildMenuItem(
              context,
              'Payment Methods',
              Icons.payment,
              () {},
            ),
            _buildMenuItem(
              context,
              'Transaction History',
              Icons.history,
              () {},
            ),
            _buildMenuItem(
              context,
              'Settings',
              Icons.settings,
              () {},
            ),
            _buildMenuItem(
              context,
              'Help & Support',
              Icons.help,
              () {},
            ),
            
            const Spacer(),
            
            CustomButton(
              text: 'Sign Out',
              onPressed: () async {
                await authProvider.signOut();
              },
              color: Colors.red,
            ),
          ],
        ),
      ),
    );
  }
  
  Widget _buildMenuItem(
    BuildContext context,
    String title,
    IconData icon,
    VoidCallback onTap,
  ) {
    return Card(
      child: ListTile(
        leading: Icon(icon, color: Theme.of(context).colorScheme.primary),
        title: Text(title),
        trailing: const Icon(Icons.arrow_forward_ios, size: 16),
        onTap: onTap,
      ),
    );
  }
}

class RouteSelectionScreen extends StatefulWidget {
  const RouteSelectionScreen({super.key});

  @override
  State<RouteSelectionScreen> createState() => _RouteSelectionScreenState();
}

class _RouteSelectionScreenState extends State<RouteSelectionScreen> {
  final TextEditingController _searchController = TextEditingController();
  
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<RouteProvider>(context, listen: false).loadRoutes();
    });
  }
  
  @override
  Widget build(BuildContext context) {
    final routeProvider = Provider.of<RouteProvider>(context);
    
    return Scaffold(
      appBar: AppBar(
        title: const Text('Select Route'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            CustomTextField(
              label: '',
              hint: 'Search routes...',
              controller: _searchController,
              prefixIcon: const Icon(Icons.search),
              onChanged: (value) {
                routeProvider.searchRoutes(value);
              },
            ),
            const SizedBox(height: 16),
            Expanded(
              child: routeProvider.isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : routeProvider.filteredRoutes.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.search_off,
                                size: 60,
                                color: Colors.grey.shade400,
                              ),
                              const SizedBox(height: 16),
                              Text(
                                'No routes found',
                                style: TextStyle(
                                  color: Colors.grey.shade600,
                                ),
                              ),
                            ],
                          ),
                        )
                      : ListView.builder(
                          itemCount: routeProvider.filteredRoutes.length,
                          itemBuilder: (context, index) {
                            final route = routeProvider.filteredRoutes[index];
                            return RouteCard(
                              route: route,
                              onTap: () {
                                routeProvider.selectRoute(route);
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => const QueueScreen(),
                                  ),
                                );
                              },
                            );
                          },
                        ),
            ),
          ],
        ),
      ),
    );
  }
}

class QueueScreen extends StatefulWidget {
  const QueueScreen({super.key});

  @override
  State<QueueScreen> createState() => _QueueScreenState();
}

class _QueueScreenState extends State<QueueScreen> {
  bool _isJoiningQueue = false;
  
  @override
  Widget build(BuildContext context) {
    final routeProvider = Provider.of<RouteProvider>(context);
    final queueProvider = Provider.of<QueueProvider>(context);
    final route = routeProvider.selectedRoute;
    
    if (route == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Queue')),
        body: const Center(
          child: Text('No route selected'),
        ),
      );
    }
    
    return Scaffold(
      appBar: AppBar(
        title: Text(route.name),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                route.originTerminalName,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                route.destinationTerminalName,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              'ETB ${route.fare.toStringAsFixed(2)}',
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color: Colors.green,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${route.estimatedDurationMinutes} min',
                              style: TextStyle(
                                color: Colors.grey.shade600,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        _buildInfoChip(
                          'Queue: ${route.currentQueueLength}',
                          Icons.person,
                        ),
                        const SizedBox(width: 8),
                        _buildInfoChip(
                          'Available: ${route.availableVehicles}',
                          Icons.directions_bus,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            
            const SizedBox(height: 24),
            
            if (queueProvider.activeToken != null &&
                queueProvider.activeToken!.routeId == route.id) ...[
              QueueStatusCard(
                token: queueProvider.activeToken!,
                onCancel: () async {
                  await queueProvider.cancelQueue();
                },
              ),
            ] else ...[
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.blue.shade50,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.blue.shade200),
                ),
                child: Column(
                  children: [
                    const Icon(
                      Icons.confirmation_number,
                      size: 48,
                      color: Colors.blue,
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Join the Digital Queue',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Get your token number and wait time',
                      style: TextStyle(
                        color: Colors.grey.shade600,
                      ),
                    ),
                    const SizedBox(height: 16),
                    CustomButton(
                      text: 'Join Queue',
                      onPressed: _isJoiningQueue
                          ? null
                          : () async {
                              setState(() {
                                _isJoiningQueue = true;
                              });
                              
                              await queueProvider.joinQueue(
                                route.id,
                                route.originTerminalId,
                              );
                              
                              setState(() {
                                _isJoiningQueue = false;
                              });
                            },
                      isLoading: _isJoiningQueue,
                      icon: Icons.confirmation_number,
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
  
  Widget _buildInfoChip(String label, IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.grey.withOpacity(0.1),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: Colors.grey),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey.shade700,
            ),
          ),
        ],
      ),
    );
  }
}

class BookingScreen extends StatefulWidget {
  const BookingScreen({super.key});

  @override
  State<BookingScreen> createState() => _BookingScreenState();
}

class _BookingScreenState extends State<BookingScreen> {
  final TextEditingController _searchController = TextEditingController();
  int _numberOfSeats = 1;
  DateTime _selectedDate = DateTime.now();
  
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<RouteProvider>(context, listen: false).loadRoutes();
    });
  }
  
  @override
  Widget build(BuildContext context) {
    final routeProvider = Provider.of<RouteProvider>(context);
    final bookingProvider = Provider.of<BookingProvider>(context);
    
    return Scaffold(
      appBar: AppBar(
        title: const Text('Book Regional Trip'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CustomTextField(
              label: '',
              hint: 'Search routes...',
              controller: _searchController,
              prefixIcon: const Icon(Icons.search),
              onChanged: (value) {
                routeProvider.searchRoutes(value);
              },
            ),
            const SizedBox(height: 16),
            
            // Date picker
            Row(
              children: [
                Expanded(
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Travel Date',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              const Icon(Icons.calendar_today, size: 16),
                              const SizedBox(width: 8),
                              Text(
                                DateFormat('MMM d, yyyy').format(_selectedDate),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Seats',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              IconButton(
                                onPressed: () {
                                  if (_numberOfSeats > 1) {
                                    setState(() {
                                      _numberOfSeats--;
                                    });
                                  }
                                },
                                icon: const Icon(Icons.remove, size: 16),
                                constraints: const BoxConstraints(),
                                padding: EdgeInsets.zero,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                _numberOfSeats.toString(),
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(width: 8),
                              IconButton(
                                onPressed: () {
                                  if (_numberOfSeats < 10) {
                                    setState(() {
                                      _numberOfSeats++;
                                    });
                                  }
                                },
                                icon: const Icon(Icons.add, size: 16),
                                constraints: const BoxConstraints(),
                                padding: EdgeInsets.zero,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
            
            const SizedBox(height: 16),
            
            // Routes list
            Expanded(
              child: routeProvider.isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : routeProvider.filteredRoutes.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.search_off,
                                size: 60,
                                color: Colors.grey.shade400,
                              ),
                              const SizedBox(height: 16),
                              Text(
                                'No routes found',
                                style: TextStyle(
                                  color: Colors.grey.shade600,
                                ),
                              ),
                            ],
                          ),
                        )
                      : ListView.builder(
                          itemCount: routeProvider.filteredRoutes.length,
                          itemBuilder: (context, index) {
                            final route = routeProvider.filteredRoutes[index];
                            return Card(
                              child: ListTile(
                                leading: Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: Theme.of(context)
                                        .colorScheme
                                        .primaryContainer,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Icon(
                                    route.routeType == RouteType.regionalBus
                                        ? Icons.directions_bus
                                        : Icons.bus_alert,
                                    color: Theme.of(context).colorScheme.primary,
                                  ),
                                ),
                                title: Text(route.name),
                                subtitle: Text(
                                  '${route.originTerminalName} → ${route.destinationTerminalName}',
                                ),
                                trailing: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text(
                                      'ETB ${(route.fare * _numberOfSeats).toStringAsFixed(2)}',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: Colors.green,
                                      ),
                                    ),
                                    Text(
                                      '${_numberOfSeats} seat${_numberOfSeats > 1 ? 's' : ''}',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: Colors.grey.shade600,
                                      ),
                                    ),
                                  ],
                                ),
                                onTap: () async {
                                  final booking = Booking(
                                    id: DateTime.now().millisecondsSinceEpoch
                                        .toString(),
                                    userId: Provider.of<AuthProvider>(
                                      context,
                                      listen: false,
                                    ).user!.id,
                                    routeId: route.id,
                                    routeName: route.name,
                                    bookingDate: DateTime.now(),
                                    travelDate: _selectedDate,
                                    numberOfSeats: _numberOfSeats,
                                    totalFare: route.fare * _numberOfSeats,
                                    terminalId: route.originTerminalId,
                                    createdAt: DateTime.now(),
                                  );
                                  
                                  await bookingProvider.createBooking(booking);
                                  
                                  if (bookingProvider.errorMessage == null) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text('Booking confirmed!'),
                                        backgroundColor: Colors.green,
                                      ),
                                    );
                                    Navigator.pop(context);
                                  } else {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content:
                                            Text(bookingProvider.errorMessage!),
                                        backgroundColor: Colors.red,
                                      ),
                                    );
                                  }
                                },
                              ),
                            );
                          },
                        ),
            ),
          ],
        ),
      ),
    );
  }
}

class TicketScreen extends StatelessWidget {
  const TicketScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final bookingProvider = Provider.of<BookingProvider>(context);
    final booking = bookingProvider.selectedBooking;
    
    if (booking == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Ticket')),
        body: const Center(child: Text('No booking selected')),
      );
    }
    
    return Scaffold(
      appBar: AppBar(
        title: const Text('Ticket Details'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.primaryContainer,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        children: [
                          const Text(
                            '🎫 Regional Bus Ticket',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 16),
                          if (booking.qrCode != null)
                            QrImageView(
                              data: booking.qrCode!,
                              version: QrVersions.auto,
                              size: 150,
                            )
                          else
                            Container(
                              width: 150,
                              height: 150,
                              decoration: BoxDecoration(
                                border: Border.all(color: Colors.grey.shade300),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Center(
                                child: Icon(
                                  Icons.qr_code,
                                  size: 80,
                                  color: Colors.grey,
                                ),
                              ),
                            ),
                          const SizedBox(height: 16),
                          Text(
                            'Ticket #${booking.id.substring(0, 8)}',
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.grey.shade600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    
                    const Divider(height: 32),
                    
                    _buildTicketDetail(
                      'Route',
                      booking.routeName,
                    ),
                    _buildTicketDetail(
                      'Travel Date',
                      DateFormat('MMM d, yyyy hh:mm a').format(booking.travelDate),
                    ),
                    _buildTicketDetail(
                      'Seats',
                      booking.seatNumbers ?? '${booking.numberOfSeats} seats',
                    ),
                    _buildTicketDetail(
                      'Total Fare',
                      'ETB ${booking.totalFare.toStringAsFixed(2)}',
                    ),
                    _buildTicketDetail(
                      'Status',
                      booking.status.toString().split('.').last,
                      color: booking.status == BookingStatus.confirmed
                          ? Colors.green
                          : booking.status == BookingStatus.cancelled
                              ? Colors.red
                              : Colors.orange,
                    ),
                    
                    const Divider(height: 32),
                    
                    if (booking.status != BookingStatus.cancelled &&
                        booking.status != BookingStatus.completed)
                      CustomButton(
                        text: 'Cancel Booking',
                        onPressed: () {
                          _showCancelDialog(context, booking.id);
                        },
                        color: Colors.red,
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
  
  Widget _buildTicketDetail(String label, String value, {Color? color}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey.shade600,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
  
  void _showCancelDialog(BuildContext context, String bookingId) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Cancel Booking'),
        content: const Text('Are you sure you want to cancel this booking?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('No'),
          ),
          TextButton(
            onPressed: () async {
              final bookingProvider = Provider.of<BookingProvider>(
                context,
                listen: false,
              );
              await bookingProvider.cancelBooking(bookingId);
              Navigator.pop(context);
              Navigator.pop(context);
            },
            child: const Text(
              'Yes, Cancel',
              style: TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );
  }
}
