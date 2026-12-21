import 'package:flutter/foundation.dart';

/// Verification result returned when checking a product code.
enum ScanVerdict { genuine, suspicious, notRegistered }

/// Supported input methods on the Authenticate screen.
enum ScanMode { barcode, qrCode, manual }

extension ScanModeLabel on ScanMode {
  String get label => switch (this) {
    ScanMode.barcode => 'Barcode',
    ScanMode.qrCode => 'QR Code',
    ScanMode.manual => 'Manual',
  };
}

/// Represents a single product authenticity check or historical scan.
@immutable
class ScanRecord {
  const ScanRecord({
    required this.id,
    required this.productName,
    required this.brand,
    required this.code,
    required this.batchCode,
    required this.mfgDate,
    required this.expiryDate,
    required this.verdict,
    required this.timeLabel,
    required this.mode,
    this.reported = false,
    this.anomalyNote,
    this.distributorName,
    this.productDetails = const <String, String>{},
  });

  final String id;
  final String productName;
  final String brand;
  final String code;
  final String batchCode;
  final String mfgDate;
  final String expiryDate;
  final ScanVerdict verdict;
  final String timeLabel;
  final ScanMode mode;
  final bool reported;
  final String? anomalyNote;
  final String? distributorName;
  final Map<String, String> productDetails;

  String get subtitleSummary {
    return switch (verdict) {
      ScanVerdict.genuine => 'Genuine · $timeLabel',
      ScanVerdict.suspicious =>
        reported
            ? 'Suspicious · reported · $timeLabel'
            : 'Suspicious · $timeLabel',
      ScanVerdict.notRegistered => 'Not registered · $timeLabel',
    };
  }

  ScanRecord copyWith({bool? reported}) {
    return ScanRecord(
      id: id,
      productName: productName,
      brand: brand,
      code: code,
      batchCode: batchCode,
      mfgDate: mfgDate,
      expiryDate: expiryDate,
      verdict: verdict,
      timeLabel: timeLabel,
      mode: mode,
      reported: reported ?? this.reported,
      anomalyNote: anomalyNote,
      distributorName: distributorName,
      productDetails: productDetails,
    );
  }
}
