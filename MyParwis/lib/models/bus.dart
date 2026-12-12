class BusPhoto {
  const BusPhoto({
    required this.id,
    required this.url,
    required this.isPrimary,
    required this.sortOrder,
  });

  final int id;
  final String url;
  final bool isPrimary;
  final int sortOrder;

  factory BusPhoto.fromJson(Map<String, dynamic> json) {
    return BusPhoto(
      id: (json['id'] as num?)?.toInt() ?? 0,
      url: json['url']?.toString() ?? '',
      isPrimary: json['is_primary'] == true,
      sortOrder: (json['sort_order'] as num?)?.toInt() ?? 0,
    );
  }
}

class Bus {
  const Bus({
    required this.id,
    required this.name,
    required this.slug,
    required this.category,
    required this.categoryLabel,
    required this.capacity,
    required this.facilities,
    required this.pricePerDay,
    required this.priceLabel,
    required this.status,
    this.statusLabel,
    this.unitCount = 1,
    this.plateNumber,
    this.sortOrder = 0,
    this.description,
    this.address,
    this.whatsapp,
    this.instagram,
    this.email,
    this.facebook,
    this.officialLink,
    this.videoUrl,
    this.videoPathUrl,
    this.logoUrl,
    this.terms,
    this.paymentTerms,
    this.primaryPhotoUrl,
    this.photos = const [],
  });

  final int id;
  final String name;
  final String slug;
  final String category;
  final String categoryLabel;

  /// Jumlah seat. Di API tetap memakai kunci `capacity`/`seat_count`.
  final int capacity;
  final int unitCount;
  final List<String> facilities;
  final double pricePerDay;
  final String priceLabel;
  final String status;
  final String? statusLabel;
  final String? plateNumber;
  final int sortOrder;
  final String? description;
  final String? address;
  final String? whatsapp;
  final String? instagram;
  final String? email;
  final String? facebook;
  final String? officialLink;
  final String? videoUrl;
  final String? videoPathUrl;
  final String? logoUrl;
  final String? terms;
  final String? paymentTerms;
  final String? primaryPhotoUrl;
  final List<BusPhoto> photos;

  int get seatCount => capacity;

  bool get isBigBus => category == 'big_bus';

  bool get hasVideo =>
      (videoPathUrl?.isNotEmpty ?? false) || (videoUrl?.isNotEmpty ?? false);

  bool get hasContacts =>
      (whatsapp?.isNotEmpty ?? false) ||
      (instagram?.isNotEmpty ?? false) ||
      (email?.isNotEmpty ?? false) ||
      (facebook?.isNotEmpty ?? false) ||
      (officialLink?.isNotEmpty ?? false);

  factory Bus.fromJson(Map<String, dynamic> json) {
    final rawFacilities = json['facilities'];
    final rawPhotos = json['photos'];

    return Bus(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: json['name']?.toString() ?? '',
      slug: json['slug']?.toString() ?? '',
      category: json['category']?.toString() ?? '',
      categoryLabel: json['category_label']?.toString() ?? '',
      capacity:
          (json['seat_count'] as num?)?.toInt() ??
          (json['capacity'] as num?)?.toInt() ??
          0,
      unitCount: (json['unit_count'] as num?)?.toInt() ?? 1,
      facilities: rawFacilities is List
          ? rawFacilities.map((item) => item.toString()).toList()
          : const [],
      pricePerDay: (json['price_per_day'] as num?)?.toDouble() ?? 0,
      priceLabel: json['price_label']?.toString() ?? '',
      status: json['status']?.toString() ?? '',
      statusLabel: json['status_label']?.toString(),
      plateNumber: json['plate_number']?.toString(),
      sortOrder: (json['sort_order'] as num?)?.toInt() ?? 0,
      description: json['description']?.toString(),
      address: json['address']?.toString(),
      whatsapp: json['whatsapp']?.toString(),
      instagram: json['instagram']?.toString(),
      email: json['email']?.toString(),
      facebook: json['facebook']?.toString(),
      officialLink: json['official_link']?.toString(),
      videoUrl: json['video_url']?.toString(),
      videoPathUrl: json['video_path_url']?.toString(),
      logoUrl: json['logo_url']?.toString(),
      terms: json['terms']?.toString(),
      paymentTerms: json['payment_terms']?.toString(),
      primaryPhotoUrl: json['primary_photo_url']?.toString(),
      photos: rawPhotos is List
          ? rawPhotos
                .whereType<Map<String, dynamic>>()
                .map(BusPhoto.fromJson)
                .toList()
          : const [],
    );
  }
}

class Destination {
  const Destination({
    required this.id,
    required this.name,
    required this.slug,
    required this.additionalPrice,
    required this.additionalPriceLabel,
  });

  final int id;
  final String name;
  final String slug;
  final double additionalPrice;
  final String additionalPriceLabel;

  factory Destination.fromJson(Map<String, dynamic> json) {
    return Destination(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: json['name']?.toString() ?? '',
      slug: json['slug']?.toString() ?? '',
      additionalPrice: (json['additional_price'] as num?)?.toDouble() ?? 0,
      additionalPriceLabel: json['additional_price_label']?.toString() ?? '',
    );
  }
}
