/// Whether the item was lost or found (the report *type*).
enum ReportStatus {
  lost('lost', 'Lost'),
  found('found', 'Found');

  const ReportStatus(this.dbValue, this.label);

  /// Value stored in the `reports.status` column.
  final String dbValue;

  /// Human-readable label shown in the UI.
  final String label;

  static ReportStatus fromDb(String value) =>
      value == found.dbValue ? found : lost;
}

/// The lifecycle state of a report. Only [active] appears in the public feed.
enum ReportLifecycle {
  active('active', 'Active'),
  pendingClaim('pendingClaim', 'Pending Claim'),
  claimed('claimed', 'Claimed'),
  returned('returned', 'Returned'),
  closed('closed', 'Closed');

  const ReportLifecycle(this.dbValue, this.label);

  final String dbValue;
  final String label;

  static ReportLifecycle fromDb(String? value) =>
      values.firstWhere((l) => l.dbValue == value, orElse: () => active);

  /// True once the item has been handed back or the report is shut.
  bool get isResolved => this == returned || this == closed;
}

/// Item categories available when filing a report.
const List<String> kReportCategories = [
  'Electronics',
  'Wallet',
  'Keys',
  'Student Card',
  'Documents',
  'Water Bottle',
  'Bags',
  'Clothing',
  'Jewellery',
  'Other',
];

/// Predefined campus locations (replaces free-text entry).
const List<String> kCampusLocations = [
  'Library',
  'University Building',
  'Atrium',
  'Cafeteria',
  'Residence Hall',
  'Parking',
  'Sports Complex',
  'Classroom Block',
];

/// Common item colours, offered as quick chips and used for match scoring.
const List<String> kItemColours = [
  'Black',
  'White',
  'Grey',
  'Blue',
  'Red',
  'Green',
  'Yellow',
  'Pink',
  'Brown',
  'Multicolour',
];

/// A single lost-or-found item report.
///
/// Immutable; [copyWith] supports the edit flow without mutating state
/// held by the provider. Database interchange uses [toMap] / [fromMap],
/// mirroring the `reports` table schema.
class ItemReport {
  /// SQLite row id; null until the row has been inserted (autoincrement).
  final int? id;

  /// Foreign key to `users.id` — the author of the report.
  final int userId;
  final String title;
  final String description;
  final String category;

  /// Whether the item was lost or found (the report type).
  final ReportStatus status;

  /// The lifecycle state (active … closed); public feed shows only active.
  final ReportLifecycle lifecycle;

  /// The date the item was lost or found (not the reporting date).
  final DateTime itemDate;
  final String location;

  /// Optional colour and building, used for filtering and match scoring.
  final String? colour;
  final String? building;

  /// Cover image path (`asset:…` for bundled samples, a file path for user
  /// photos, or null). Additional images live in the `report_images` table.
  final String? imagePath;

  final DateTime createdAt;
  final DateTime updatedAt;

  /// Name of the author, populated by JOIN queries for display only.
  /// Never written back to the database (excluded from [toMap]).
  final String? reporterName;

  /// E-mail of the author, populated by JOIN queries. Revealed to a
  /// claimant only after passing the claim verification quiz.
  final String? reporterEmail;

  const ItemReport({
    this.id,
    required this.userId,
    required this.title,
    required this.description,
    required this.category,
    required this.status,
    this.lifecycle = ReportLifecycle.active,
    required this.itemDate,
    required this.location,
    this.colour,
    this.building,
    this.imagePath,
    required this.createdAt,
    required this.updatedAt,
    this.reporterName,
    this.reporterEmail,
  });

  /// Whether the item has been recovered (derived from [lifecycle]).
  bool get isResolved => lifecycle.isResolved;

  Map<String, dynamic> toMap({bool includeId = false}) => {
    if (includeId) 'id': id,
    'userId': userId,
    'title': title,
    'description': description,
    'category': category,
    'status': status.dbValue,
    'lifecycle': lifecycle.dbValue,
    'itemDate': itemDate.toIso8601String(),
    'location': location,
    'colour': colour,
    'building': building,
    'imagePath': imagePath,
    'isResolved': lifecycle.isResolved,
    'createdAt': createdAt.toIso8601String(),
    'updatedAt': updatedAt.toIso8601String(),
  };

  factory ItemReport.fromMap(Map<String, dynamic> map) => ItemReport(
    id: (map['id'] as num?)?.toInt(),
    userId: (map['userId'] as num).toInt(),
    title: map['title'] as String,
    description: map['description'] as String,
    category: map['category'] as String,
    status: ReportStatus.fromDb(map['status'] as String),
    lifecycle: ReportLifecycle.fromDb(map['lifecycle'] as String?),
    itemDate: DateTime.parse(map['itemDate'] as String),
    location: map['location'] as String,
    colour: map['colour'] as String?,
    building: map['building'] as String?,
    imagePath: map['imagePath'] as String?,
    createdAt: DateTime.parse(map['createdAt'] as String),
    updatedAt: DateTime.parse(map['updatedAt'] as String),
    reporterName: map['reporterName'] as String?,
    reporterEmail: map['reporterEmail'] as String?,
  );

  factory ItemReport.fromSupabase(Map<String, dynamic> map) {
    return ItemReport.fromMap(map);
  }

  ItemReport copyWith({
    int? id,
    String? title,
    String? description,
    String? category,
    ReportStatus? status,
    ReportLifecycle? lifecycle,
    DateTime? itemDate,
    String? location,
    String? colour,
    String? building,
    String? imagePath,
    bool clearImage = false,
    DateTime? updatedAt,
  }) => ItemReport(
    id: id ?? this.id,
    userId: userId,
    title: title ?? this.title,
    description: description ?? this.description,
    category: category ?? this.category,
    status: status ?? this.status,
    lifecycle: lifecycle ?? this.lifecycle,
    itemDate: itemDate ?? this.itemDate,
    location: location ?? this.location,
    colour: colour ?? this.colour,
    building: building ?? this.building,
    imagePath: clearImage ? null : (imagePath ?? this.imagePath),
    createdAt: createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    reporterName: reporterName,
    reporterEmail: reporterEmail,
  );

  Map<String, dynamic> toSupabase() => {
    'userId': userId,
    'title': title,
    'description': description,
    'category': category,
    'status': status.dbValue,
    'lifecycle': lifecycle.dbValue,
    'itemDate': itemDate.toIso8601String(),
    'location': location,
    'colour': colour,
    'building': building,
    'imagePath': imagePath,
    'isResolved': lifecycle.isResolved,
    'createdAt': createdAt.toIso8601String(),
    'updatedAt': updatedAt.toIso8601String(),
  };

  /// Whether this report matches the feed's live search [keyword] and
  /// selected [category] filter. An empty keyword or null category matches.
  bool matches(String keyword, String? category) {
    if (category != null && this.category != category) return false;
    if (keyword.isEmpty) return true;
    final query = keyword.toLowerCase();
    return title.toLowerCase().contains(query) ||
        description.toLowerCase().contains(query) ||
        location.toLowerCase().contains(query) ||
        (colour?.toLowerCase().contains(query) ?? false);
  }
}
