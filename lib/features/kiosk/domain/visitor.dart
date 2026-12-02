enum VisitStatus { waiting, checkedIn, checkedOut, unknown }

extension VisitStatusLabel on VisitStatus {
  String get label {
    switch (this) {
      case VisitStatus.waiting:
        return 'waiting';
      case VisitStatus.checkedIn:
        return 'in';
      case VisitStatus.checkedOut:
        return 'out';
      case VisitStatus.unknown:
        return '-';
    }
  }
}

VisitStatus parseVisitStatus(Object? value) {
  switch (value?.toString().trim().toLowerCase()) {
    case 'waiting':
      return VisitStatus.waiting;
    case 'in':
      return VisitStatus.checkedIn;
    case 'out':
      return VisitStatus.checkedOut;
    default:
      return VisitStatus.unknown;
  }
}

class VisitorDetail {
  const VisitorDetail({
    required this.nomorVisit,
    required this.status,
    required this.levelOneValidation,
    required this.company,
    required this.name,
    required this.visitForDescription,
    required this.photoData,
    required this.checkinAt,
  });

  final String nomorVisit;
  final VisitStatus status;
  final bool levelOneValidation;
  final String company;
  final String name;
  final String visitForDescription;
  final String? photoData;
  final String? checkinAt;

  bool get canCheckin =>
      status == VisitStatus.waiting && levelOneValidation;

  bool get canCheckout =>
      status == VisitStatus.checkedIn && levelOneValidation;

  factory VisitorDetail.fromJson(Map<String, dynamic> json) {
    return VisitorDetail(
      nomorVisit: _asString(json['nomorvisit']) ?? '',
      status: parseVisitStatus(json['status']),
      levelOneValidation: _asBool(json['levelone_validation']),
      company: _asString(json['company']) ?? '',
      name: _asString(json['name']) ?? '',
      visitForDescription: _asString(json['visitfordescription']) ?? '',
      photoData: _asString(json['photo_data']),
      checkinAt: _asString(json['checkin_at']),
    );
  }
}

class StatusUpdate {
  const StatusUpdate({
    required this.nomorVisit,
    required this.status,
    required this.photoData,
    required this.checkinAt,
    required this.checkoutAt,
  });

  final String nomorVisit;
  final String status;
  final String? photoData;
  final String? checkinAt;
  final String? checkoutAt;

  Map<String, String> toFormFields() {
    return <String, String>{
      'nomorvisit': nomorVisit,
      'status': status,
      'photo_data': photoData ?? '',
      'checkin_at': checkinAt ?? '',
      'checkout_at': checkoutAt ?? '',
    };
  }
}

String? _asString(Object? value) {
  if (value == null) {
    return null;
  }
  final text = value.toString().trim();
  return text.isEmpty ? null : text;
}

bool _asBool(Object? value) {
  if (value is bool) {
    return value;
  }
  if (value is num) {
    return value != 0;
  }
  final text = value?.toString().trim().toLowerCase();
  return text == 'true' || text == '1' || text == 'yes';
}
