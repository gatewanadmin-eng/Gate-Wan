import 'package:gatewan/core/registration/card_number.dart';

/// Limits from the phase 1 prompt (sections 8, 9 and 11).
const int maxPhoneNumbers = 5;
const int maxDocumentImages = 50;
const int maxDocumentBytes = 10 * 1024 * 1024;

class RegistrationPhone {
  const RegistrationPhone({required this.countryCode, required this.number});

  factory RegistrationPhone.fromJson(Map<String, dynamic> json) =>
      RegistrationPhone(
        countryCode: json['countryCode'] as String? ?? '',
        number: json['number'] as String? ?? '',
      );

  final String countryCode;
  final String number;

  Map<String, dynamic> toJson() => {
    'countryCode': countryCode,
    'number': number,
  };
}

/// Local registration profile. It is kept in the encrypted app database.
class RegistrationData {
  RegistrationData({
    this.countryIso2 = '',
    this.education = '',
    this.employmentStatus = '',
    this.job = '',
    this.requestedCategory = '',
    this.requestedJob = '',
    this.requestedSubJob = '',
    this.problemReport = '',
    this.firstName = '',
    this.lastName = '',
    this.fatherName = '',
    this.birthDateIso = '',
    this.documentType = '',
    this.documentNumber = '',
    this.documentImagePath = '',
    this.phones = const [],
    this.cards = const [],
    this.postalCode = '',
    this.homeAddress = '',
    this.workAddress = '',
    this.biometricConsent = false,
    this.faceLivenessPassed = false,
    this.faceMatchScore,
    this.faceMatchOutcome = '',
    this.cardsConsent = false,
  });

  factory RegistrationData.fromJson(Map<String, dynamic> json) =>
      RegistrationData(
        countryIso2: json['countryIso2'] as String? ?? '',
        education: json['education'] as String? ?? '',
        employmentStatus: json['employmentStatus'] as String? ?? '',
        job: json['job'] as String? ?? '',
        requestedCategory: json['requestedCategory'] as String? ?? '',
        requestedJob: json['requestedJob'] as String? ?? '',
        requestedSubJob: json['requestedSubJob'] as String? ?? '',
        problemReport: json['problemReport'] as String? ?? '',
        firstName: json['firstName'] as String? ?? '',
        lastName: json['lastName'] as String? ?? '',
        fatherName: json['fatherName'] as String? ?? '',
        birthDateIso: json['birthDateIso'] as String? ?? '',
        documentType: json['documentType'] as String? ?? '',
        documentNumber: json['documentNumber'] as String? ?? '',
        documentImagePath: json['documentImagePath'] as String? ?? '',
        phones: [
          for (final item in (json['phones'] as List<dynamic>? ?? const []))
            RegistrationPhone.fromJson(Map<String, dynamic>.from(item as Map)),
        ],
        cards: (json['cards'] as List<dynamic>? ?? const [])
            .cast<String>()
            .map((card) => rawCardDigits(card))
            .where((card) => card.isNotEmpty)
            .take(maxSavedCards)
            .toList(),
        postalCode: json['postalCode'] as String? ?? '',
        homeAddress: json['homeAddress'] as String? ?? '',
        workAddress: json['workAddress'] as String? ?? '',
        biometricConsent: json['biometricConsent'] as bool? ?? false,
        faceLivenessPassed: json['faceLivenessPassed'] as bool? ?? false,
        faceMatchScore: (json['faceMatchScore'] as num?)?.toDouble(),
        faceMatchOutcome: json['faceMatchOutcome'] as String? ?? '',
        cardsConsent: json['cardsConsent'] as bool? ?? false,
      );

  String countryIso2;
  String education;
  String employmentStatus;
  String job;
  String requestedCategory;
  String requestedJob;
  String requestedSubJob;
  String problemReport;
  String firstName;
  String lastName;
  String fatherName;
  String birthDateIso;
  String documentType;
  String documentNumber;
  String documentImagePath;
  List<RegistrationPhone> phones;
  List<String> cards;
  String postalCode;
  String homeAddress;
  String workAddress;
  bool biometricConsent;
  bool faceLivenessPassed;
  double? faceMatchScore;
  String faceMatchOutcome;
  bool cardsConsent;

  Map<String, dynamic> toJson() => {
    'countryIso2': countryIso2,
    'education': education,
    'employmentStatus': employmentStatus,
    'job': job,
    'requestedCategory': requestedCategory,
    'requestedJob': requestedJob,
    'requestedSubJob': requestedSubJob,
    'problemReport': problemReport,
    'firstName': firstName,
    'lastName': lastName,
    'fatherName': fatherName,
    'birthDateIso': birthDateIso,
    'documentType': documentType,
    'documentNumber': documentNumber,
    'documentImagePath': documentImagePath,
    'phones': [for (final phone in phones) phone.toJson()],
    // Raw digits only. No spaces or dashes. No CVV or PIN is ever stored.
    'cards': cards.map(rawCardDigits).where((c) => c.isNotEmpty).toList(),
    'postalCode': postalCode,
    'homeAddress': homeAddress,
    'workAddress': workAddress,
    'biometricConsent': biometricConsent,
    'faceLivenessPassed': faceLivenessPassed,
    'faceMatchScore': faceMatchScore,
    'faceMatchOutcome': faceMatchOutcome,
    'cardsConsent': cardsConsent,
  };
}
