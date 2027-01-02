class TaxpayerActivityItem {
  final String name;
  final String code;
  final String from;
  final String to;

  const TaxpayerActivityItem({
    required this.name,
    required this.code,
    required this.from,
    required this.to,
  });
}

class TaxpayerBranchItem {
  final String branchCode;
  final String branchInternalId;
  final String startDate;
  final String fullAddress;
  final List<TaxpayerActivityItem> activities;

  const TaxpayerBranchItem({
    required this.branchCode,
    required this.branchInternalId,
    required this.startDate,
    required this.fullAddress,
    required this.activities,
  });
}

class TaxpayerRecord {
  final String name;
  final String taxId;
  final String status;
  final String activity;
  final String email;
  final String sector;
  final List<TaxpayerBranchItem> branches;
  final String time;
  final String rawJson;

  const TaxpayerRecord({
    required this.name,
    required this.taxId,
    required this.status,
    required this.activity,
    this.email = 'غير متوفر',
    this.sector = 'غير متوفر',
    this.branches = const [],
    this.time = '',
    this.rawJson = '',
  });

  Map<String, dynamic> toJson() => {
        'taxId': taxId,
        'time': time,
        'rawJson': rawJson,
      };
}

class PrivacySettings {
  final bool enabled;
  final bool hideNames;
  final bool hideTaxIds;
  final bool hideEmails;
  final bool hideAddresses;
  final bool hideBusinessDetails;
  final bool hideRawJson;
  final bool protectScreenCapture;

  const PrivacySettings({
    this.enabled = false,
    this.hideNames = true,
    this.hideTaxIds = true,
    this.hideEmails = true,
    this.hideAddresses = true,
    this.hideBusinessDetails = false,
    this.hideRawJson = true,
    this.protectScreenCapture = true,
  });

  PrivacySettings copyWith({
    bool? enabled,
    bool? hideNames,
    bool? hideTaxIds,
    bool? hideEmails,
    bool? hideAddresses,
    bool? hideBusinessDetails,
    bool? hideRawJson,
    bool? protectScreenCapture,
  }) =>
      PrivacySettings(
        enabled: enabled ?? this.enabled,
        hideNames: hideNames ?? this.hideNames,
        hideTaxIds: hideTaxIds ?? this.hideTaxIds,
        hideEmails: hideEmails ?? this.hideEmails,
        hideAddresses: hideAddresses ?? this.hideAddresses,
        hideBusinessDetails: hideBusinessDetails ?? this.hideBusinessDetails,
        hideRawJson: hideRawJson ?? this.hideRawJson,
        protectScreenCapture: protectScreenCapture ?? this.protectScreenCapture,
      );
}
