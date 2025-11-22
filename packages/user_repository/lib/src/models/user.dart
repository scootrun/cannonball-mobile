import 'dart:convert';

import 'package:equatable/equatable.dart';

User userFromJson(String str) => User.fromJson(json.decode(str));

String userToJson(User data) => json.encode(data.toJson());

class User extends Equatable {
  const User({
    required this.userId,
    required this.accessToken,
    required this.name,
    required this.status,
    required this.riderName,
    required this.riderNumber,
    required this.registration,
    required this.scooterMakeModel,
    required this.scooterDisplacement,
    required this.scooterHandicapClass,
    required this.riderAssistance,
    required this.authHeader,
    required this.geoFences,
    required this.scorecards,
  });

  final String name;
  final String status;
  final String riderName;
  final int riderNumber;
  final String registration;
  final String scooterMakeModel;
  final String scooterDisplacement;
  final String scooterHandicapClass;
  final String authHeader;
  final List<RiderAssistance> riderAssistance;
  final List<GeoFence> geoFences;
  final List<Scorecard> scorecards;

  final int userId;
  final String accessToken;

  User copyWith({List<Scorecard>? scorecard}) {
    return User(
        userId: userId,
        accessToken: accessToken,
        authHeader: authHeader,
        geoFences: geoFences,
        name: name,
        registration: registration,
        riderAssistance: riderAssistance,
        riderName: riderName,
        riderNumber: riderNumber,
        scooterDisplacement: scooterDisplacement,
        scooterHandicapClass: scooterHandicapClass,
        scooterMakeModel: scooterMakeModel,
        status: status,
        scorecards: scorecard ?? scorecards);
  }

  factory User.fromJson(Map<String, dynamic> json, {String auth = ""}) => User(
      userId: json["user_id"],
      accessToken: json["access_token"],
      name: json["name"],
      status: json["status"],
      riderName: json["rider_name"],
      riderNumber: json["rider_number"],
      registration: json["registration"],
      scooterMakeModel: json["scooter_make_model"],
      scooterDisplacement: json["scooter_displacement"],
      scooterHandicapClass: json["scooter_handicap_class"],
      authHeader: json["auth_header"] ?? auth,
      riderAssistance: List<RiderAssistance>.from(
        json["rider_assistance"].map(
          (x) => RiderAssistance.fromJson(x),
        ),
      ),
      geoFences: List<GeoFence>.from(
        (json['geofence'] ?? []).map(
          (e) => GeoFence.fromJson(e),
        ),
      ),
      scorecards: List<Scorecard>.from(
        (json['scorecards'] ?? []).map(
          (e) => Scorecard.fromJson(e),
        ),
      ));

  Map<String, dynamic> toJson() => {
        "user_id": userId,
        "access_token": accessToken,
        "name": name,
        "status": status,
        "rider_name": riderName,
        "rider_number": riderNumber,
        "registration": registration,
        "scooter_make_model": scooterMakeModel,
        "scooter_displacement": scooterDisplacement,
        "scooter_handicap_class": scooterHandicapClass,
        "auth_header": authHeader,
        "rider_assistance": List<dynamic>.from(
          riderAssistance.map(
            (x) => x.toJson(),
          ),
        ),
        "geofence": List<dynamic>.from(
          geoFences.map(
            (e) => e.toJson(),
          ),
        ),
        "scorecards": List<dynamic>.from(
          scorecards.map(
            (e) => e.toJson(),
          ),
        )
      };

  @override
  List<Object?> get props => [
        riderNumber,
        riderName,
        name,
        status,
        registration,
        scooterMakeModel,
        scooterDisplacement,
        scooterHandicapClass,
        authHeader,
        riderAssistance,
        geoFences,
      ];
}

class RiderAssistance {
  RiderAssistance({
    required this.title,
    required this.contacts,
  });

  final String title;
  final List<Contact> contacts;

  factory RiderAssistance.fromJson(Map<String, dynamic> json) =>
      RiderAssistance(
        title: json["title"],
        contacts: List<Contact>.from(
            json["contacts"].map((x) => Contact.fromJson(x))),
      );

  Map<String, dynamic> toJson() => {
        "title": title,
        "contacts": List<dynamic>.from(contacts.map((x) => x.toJson())),
      };
}

class Contact {
  Contact({
    required this.name,
    required this.phoneNumber,
  });

  final String name;
  final String phoneNumber;

  factory Contact.fromJson(Map<String, dynamic> json) => Contact(
        name: json["name"],
        phoneNumber: json["phone_number"],
      );

  Map<String, dynamic> toJson() => {
        "name": name,
        "phone_number": phoneNumber,
      };
}

class GeoFence {
  final double latitude;
  final double longitude;
  final String id;

  GeoFence({required this.latitude, required this.longitude, required this.id});

  factory GeoFence.fromJson(Map<String, dynamic> json) => GeoFence(
      latitude: json["latitude"],
      longitude: json["longitude"],
      id: json["identifier"] ?? '');

  Map<String, dynamic> toJson() => {
        "latitude": latitude,
        "longitude": longitude,
        "identifier": id,
      };
}

class Scorecard {
  final int id;
  final String status;
  final String location;

  Scorecard({required this.id, required this.status, required this.location});

  factory Scorecard.fromJson(Map<String, dynamic> json) => Scorecard(
        id: json["id"],
        status: json["status"],
        location: json["location"],
      );

  Map<String, dynamic> toJson() => {
        "id": id,
        "status": status,
        "location": location,
      };
}
