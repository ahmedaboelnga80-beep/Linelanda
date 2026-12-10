enum UserRole {
  superAdmin,
  officeOwner,
  driver;

  String get arabicLabel => switch (this) {
        UserRole.superAdmin => 'إدارة LINE LAND',
        UserRole.officeOwner => 'مكتب دليفري',
        UserRole.driver => 'مندوب / طيار',
      };
}

enum DriverStatus {
  available,
  busy,
  offDuty;

  String get arabicLabel => switch (this) {
        DriverStatus.available => 'متاح',
        DriverStatus.busy => 'في أوردر',
        DriverStatus.offDuty => 'إجازة',
      };
}

enum DriverApprovalStatus {
  pending,
  approved,
  rejected;

  String get arabicLabel => switch (this) {
        DriverApprovalStatus.pending => 'بانتظار موافقة المكتب',
        DriverApprovalStatus.approved => 'معتمد',
        DriverApprovalStatus.rejected => 'مرفوض',
      };
}

enum CommissionType {
  percentage,
  fixedPerOrder;

  String get arabicLabel => switch (this) {
        CommissionType.percentage => 'نسبة % من التوصيل',
        CommissionType.fixedPerOrder => 'مبلغ ثابت للأوردر',
      };
}

enum OrderStatus {
  pending,
  assigned,
  pickedUp,
  delivered,
  returned,
  cancelled;

  String get arabicLabel => switch (this) {
        OrderStatus.pending => 'جديد',
        OrderStatus.assigned => 'مع الطيار',
        OrderStatus.pickedUp => 'في الطريق',
        OrderStatus.delivered => 'تم التسليم',
        OrderStatus.returned => 'مرتجع',
        OrderStatus.cancelled => 'ملغي',
      };

  bool get isActive =>
      this == OrderStatus.pending ||
      this == OrderStatus.assigned ||
      this == OrderStatus.pickedUp;
}

enum TopUpMethod {
  instaPay,
  vodafoneCash;

  String get arabicLabel => switch (this) {
        TopUpMethod.instaPay => 'إنستاباي (InstaPay)',
        TopUpMethod.vodafoneCash => 'فودافون كاش',
      };
}

enum TopUpStatus {
  pending,
  approved,
  rejected;

  String get arabicLabel => switch (this) {
        TopUpStatus.pending => 'قيد المراجعة',
        TopUpStatus.approved => 'تم التأكيد',
        TopUpStatus.rejected => 'مرفوض',
      };
}

enum WalletTxType {
  orderFee,
  topUpApproved,
  adminAdjustment;

  String get arabicLabel => switch (this) {
        WalletTxType.orderFee => 'خصم تسجيل أوردر',
        WalletTxType.topUpApproved => 'شحن محفظة مؤكد',
        WalletTxType.adminAdjustment => 'تعديل إداري للرصيد',
      };
}

class SystemSettings {
  final String brandName;
  final String paymentPhone;
  final String instaPayHandle;
  final double orderFeeEgp;
  final int trialDays;
  final double graceLimitEgp;
  final double lowBalanceThresholdEgp;
  final String driveOwnerEmail;
  final String driveWebhookUrl;

  const SystemSettings({
    this.brandName = 'LINE LAND',
    this.paymentPhone = '01050292410',
    this.instaPayHandle = '01050292410',
    this.orderFeeEgp = 2.0,
    this.trialDays = 7,
    this.graceLimitEgp = 50.0,
    this.lowBalanceThresholdEgp = 50.0,
    this.driveOwnerEmail = 'ahmedaboelnga80@gmail.com',
    this.driveWebhookUrl =
        'https://script.google.com/macros/s/AKfycbyBIPylQDakzFW1lUTBC0OftBXSvmc0xnyYoPZk3oac8iHFs7dQbLR91nOMURXtM0Vk/exec',
  });

  SystemSettings copyWith({
    String? brandName,
    String? paymentPhone,
    String? instaPayHandle,
    double? orderFeeEgp,
    int? trialDays,
    double? graceLimitEgp,
    double? lowBalanceThresholdEgp,
    String? driveOwnerEmail,
    String? driveWebhookUrl,
  }) {
    return SystemSettings(
      brandName: brandName ?? this.brandName,
      paymentPhone: paymentPhone ?? this.paymentPhone,
      instaPayHandle: instaPayHandle ?? this.instaPayHandle,
      orderFeeEgp: orderFeeEgp ?? this.orderFeeEgp,
      trialDays: trialDays ?? this.trialDays,
      graceLimitEgp: graceLimitEgp ?? this.graceLimitEgp,
      lowBalanceThresholdEgp:
          lowBalanceThresholdEgp ?? this.lowBalanceThresholdEgp,
      driveOwnerEmail: driveOwnerEmail ?? this.driveOwnerEmail,
      driveWebhookUrl: driveWebhookUrl ?? this.driveWebhookUrl,
    );
  }

  Map<String, dynamic> toJson() => {
        'brandName': brandName,
        'paymentPhone': paymentPhone,
        'instaPayHandle': instaPayHandle,
        'orderFeeEgp': orderFeeEgp,
        'trialDays': trialDays,
        'graceLimitEgp': graceLimitEgp,
        'lowBalanceThresholdEgp': lowBalanceThresholdEgp,
        'driveOwnerEmail': driveOwnerEmail,
        'driveWebhookUrl': driveWebhookUrl,
      };

  factory SystemSettings.fromJson(Map<String, dynamic> json) => SystemSettings(
        brandName: json['brandName'] as String? ?? 'LINE LAND',
        paymentPhone: json['paymentPhone'] as String? ?? '01050292410',
        instaPayHandle: json['instaPayHandle'] as String? ?? '01050292410',
        orderFeeEgp: (json['orderFeeEgp'] as num?)?.toDouble() ?? 2.0,
        trialDays: (json['trialDays'] as num?)?.toInt() ?? 7,
        graceLimitEgp: (json['graceLimitEgp'] as num?)?.toDouble() ?? 50.0,
        lowBalanceThresholdEgp:
            (json['lowBalanceThresholdEgp'] as num?)?.toDouble() ?? 50.0,
        driveOwnerEmail:
            json['driveOwnerEmail'] as String? ?? 'ahmedaboelnga80@gmail.com',
        driveWebhookUrl: (json['driveWebhookUrl'] as String?)?.trim().isNotEmpty == true
            ? json['driveWebhookUrl'] as String
            : 'https://script.google.com/macros/s/AKfycbyBIPylQDakzFW1lUTBC0OftBXSvmc0xnyYoPZk3oac8iHFs7dQbLR91nOMURXtM0Vk/exec',
      );
}

class AppUser {
  final String id;
  final String name;
  final String phone;
  final String pin;
  final UserRole role;
  final String? officeId;
  final String? driverId;

  const AppUser({
    required this.id,
    required this.name,
    required this.phone,
    required this.pin,
    required this.role,
    this.officeId,
    this.driverId,
  });

  AppUser copyWith({
    String? name,
    String? phone,
    String? pin,
    String? officeId,
  }) {
    return AppUser(
      id: id,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      pin: pin ?? this.pin,
      role: role,
      officeId: officeId ?? this.officeId,
      driverId: driverId,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'phone': phone,
        'pin': pin,
        'role': role.name,
        'officeId': officeId,
        'driverId': driverId,
      };

  factory AppUser.fromJson(Map<String, dynamic> json) => AppUser(
        id: json['id'] as String,
        name: json['name'] as String,
        phone: json['phone'] as String,
        pin: json['pin'] as String,
        role: UserRole.values.byName(json['role'] as String),
        officeId: json['officeId'] as String?,
        driverId: json['driverId'] as String?,
      );
}

class DeliveryOffice {
  final String id;
  final String name;
  final String ownerName;
  final String phone;
  final String city;
  final DateTime createdAt;
  final DateTime trialEndsAt;
  final double walletBalance;
  final bool isManuallySuspended;
  final bool driverContributionEnabled;
  final double driverContributionEgp;

  const DeliveryOffice({
    required this.id,
    required this.name,
    required this.ownerName,
    required this.phone,
    required this.city,
    required this.createdAt,
    required this.trialEndsAt,
    required this.walletBalance,
    this.isManuallySuspended = false,
    this.driverContributionEnabled = false,
    this.driverContributionEgp = 1.0,
  });

  DeliveryOffice copyWith({
    String? name,
    String? ownerName,
    String? phone,
    String? city,
    DateTime? trialEndsAt,
    double? walletBalance,
    bool? isManuallySuspended,
    bool? driverContributionEnabled,
    double? driverContributionEgp,
  }) {
    return DeliveryOffice(
      id: id,
      name: name ?? this.name,
      ownerName: ownerName ?? this.ownerName,
      phone: phone ?? this.phone,
      city: city ?? this.city,
      createdAt: createdAt,
      trialEndsAt: trialEndsAt ?? this.trialEndsAt,
      walletBalance: walletBalance ?? this.walletBalance,
      isManuallySuspended: isManuallySuspended ?? this.isManuallySuspended,
      driverContributionEnabled:
          driverContributionEnabled ?? this.driverContributionEnabled,
      driverContributionEgp:
          driverContributionEgp ?? this.driverContributionEgp,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'ownerName': ownerName,
        'phone': phone,
        'city': city,
        'createdAt': createdAt.toIso8601String(),
        'trialEndsAt': trialEndsAt.toIso8601String(),
        'walletBalance': walletBalance,
        'isManuallySuspended': isManuallySuspended,
        'driverContributionEnabled': driverContributionEnabled,
        'driverContributionEgp': driverContributionEgp,
      };

  factory DeliveryOffice.fromJson(Map<String, dynamic> json) => DeliveryOffice(
        id: json['id'] as String,
        name: json['name'] as String,
        ownerName: json['ownerName'] as String,
        phone: json['phone'] as String,
        city: json['city'] as String? ?? 'القاهرة',
        createdAt: DateTime.parse(json['createdAt'] as String),
        trialEndsAt: DateTime.parse(json['trialEndsAt'] as String),
        walletBalance: (json['walletBalance'] as num).toDouble(),
        isManuallySuspended: json['isManuallySuspended'] as bool? ?? false,
        driverContributionEnabled:
            json['driverContributionEnabled'] as bool? ?? false,
        driverContributionEgp:
            (json['driverContributionEgp'] as num?)?.toDouble() ?? 1.0,
      );
}

class Driver {
  final String id;
  final String officeId;
  final String name;
  final String phone;
  final String pin;
  final String city;
  final String vehicleType;
  final DriverStatus status;
  final DriverApprovalStatus approvalStatus;
  final CommissionType commissionType;
  final double commissionValue;
  final bool isActive;

  const Driver({
    required this.id,
    required this.officeId,
    required this.name,
    required this.phone,
    required this.pin,
    this.city = 'القاهرة',
    this.vehicleType = 'موتوسيكل',
    this.status = DriverStatus.available,
    this.approvalStatus = DriverApprovalStatus.approved,
    this.commissionType = CommissionType.percentage,
    this.commissionValue = 80.0,
    this.isActive = true,
  });

  Driver copyWith({
    String? officeId,
    String? name,
    String? phone,
    String? pin,
    String? city,
    String? vehicleType,
    DriverStatus? status,
    DriverApprovalStatus? approvalStatus,
    CommissionType? commissionType,
    double? commissionValue,
    bool? isActive,
  }) {
    return Driver(
      id: id,
      officeId: officeId ?? this.officeId,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      pin: pin ?? this.pin,
      city: city ?? this.city,
      vehicleType: vehicleType ?? this.vehicleType,
      status: status ?? this.status,
      approvalStatus: approvalStatus ?? this.approvalStatus,
      commissionType: commissionType ?? this.commissionType,
      commissionValue: commissionValue ?? this.commissionValue,
      isActive: isActive ?? this.isActive,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'officeId': officeId,
        'name': name,
        'phone': phone,
        'pin': pin,
        'city': city,
        'vehicleType': vehicleType,
        'status': status.name,
        'approvalStatus': approvalStatus.name,
        'commissionType': commissionType.name,
        'commissionValue': commissionValue,
        'isActive': isActive,
      };

  factory Driver.fromJson(Map<String, dynamic> json) => Driver(
        id: json['id'] as String,
        officeId: json['officeId'] as String? ?? '',
        name: json['name'] as String,
        phone: json['phone'] as String,
        pin: json['pin'] as String? ?? '1234',
        city: json['city'] as String? ?? 'القاهرة',
        vehicleType: json['vehicleType'] as String? ?? 'موتوسيكل',
        status: DriverStatus.values.byName(json['status'] as String),
        approvalStatus: json['approvalStatus'] != null
            ? DriverApprovalStatus.values
                .byName(json['approvalStatus'] as String)
            : DriverApprovalStatus.approved,
        commissionType:
            CommissionType.values.byName(json['commissionType'] as String),
        commissionValue: (json['commissionValue'] as num).toDouble(),
        isActive: json['isActive'] as bool? ?? true,
      );
}

class Customer {
  final String id;
  final String officeId;
  final String phone;
  final String name;
  final String address;
  final int ordersCount;
  final DateTime lastOrderAt;

  const Customer({
    required this.id,
    required this.officeId,
    required this.phone,
    required this.name,
    required this.address,
    this.ordersCount = 1,
    required this.lastOrderAt,
  });

  Customer copyWith({
    String? name,
    String? address,
    int? ordersCount,
    DateTime? lastOrderAt,
  }) {
    return Customer(
      id: id,
      officeId: officeId,
      phone: phone,
      name: name ?? this.name,
      address: address ?? this.address,
      ordersCount: ordersCount ?? this.ordersCount,
      lastOrderAt: lastOrderAt ?? this.lastOrderAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'officeId': officeId,
        'phone': phone,
        'name': name,
        'address': address,
        'ordersCount': ordersCount,
        'lastOrderAt': lastOrderAt.toIso8601String(),
      };

  factory Customer.fromJson(Map<String, dynamic> json) => Customer(
        id: json['id'] as String,
        officeId: json['officeId'] as String,
        phone: json['phone'] as String,
        name: json['name'] as String,
        address: json['address'] as String,
        ordersCount: (json['ordersCount'] as num?)?.toInt() ?? 1,
        lastOrderAt: DateTime.parse(json['lastOrderAt'] as String),
      );
}

class DeliveryOrder {
  final String id;
  final String code;
  final String officeId;
  final String customerPhone;
  final String customerName;
  final String address;
  final String senderName;
  final double orderAmount;
  final double deliveryFee;
  final double systemFeeCharged;
  final bool wasFreeTrial;
  final String notes;
  final String? driverId;
  final OrderStatus status;
  final String? returnReason;
  final bool isSettled;
  final String? deliveryPhotoBase64;
  final String? deliveryPdfUrl;
  final String? deliveryPdfFileName;
  final bool deliveryPdfUploaded;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deliveredAt;

  const DeliveryOrder({
    required this.id,
    required this.code,
    required this.officeId,
    required this.customerPhone,
    required this.customerName,
    required this.address,
    this.senderName = '',
    required this.orderAmount,
    required this.deliveryFee,
    required this.systemFeeCharged,
    required this.wasFreeTrial,
    this.notes = '',
    this.driverId,
    this.status = OrderStatus.pending,
    this.returnReason,
    this.isSettled = false,
    this.deliveryPhotoBase64,
    this.deliveryPdfUrl,
    this.deliveryPdfFileName,
    this.deliveryPdfUploaded = false,
    required this.createdAt,
    required this.updatedAt,
    this.deliveredAt,
  });

  double get totalToCollect => orderAmount + deliveryFee;

  DeliveryOrder copyWith({
    String? customerName,
    String? address,
    String? senderName,
    double? orderAmount,
    double? deliveryFee,
    String? notes,
    String? driverId,
    bool clearDriver = false,
    OrderStatus? status,
    String? returnReason,
    bool? isSettled,
    String? deliveryPhotoBase64,
    String? deliveryPdfUrl,
    String? deliveryPdfFileName,
    bool? deliveryPdfUploaded,
    DateTime? updatedAt,
    DateTime? deliveredAt,
  }) {
    return DeliveryOrder(
      id: id,
      code: code,
      officeId: officeId,
      customerPhone: customerPhone,
      customerName: customerName ?? this.customerName,
      address: address ?? this.address,
      senderName: senderName ?? this.senderName,
      orderAmount: orderAmount ?? this.orderAmount,
      deliveryFee: deliveryFee ?? this.deliveryFee,
      systemFeeCharged: systemFeeCharged,
      wasFreeTrial: wasFreeTrial,
      notes: notes ?? this.notes,
      driverId: clearDriver ? null : (driverId ?? this.driverId),
      status: status ?? this.status,
      returnReason: returnReason ?? this.returnReason,
      isSettled: isSettled ?? this.isSettled,
      deliveryPhotoBase64: deliveryPhotoBase64 ?? this.deliveryPhotoBase64,
      deliveryPdfUrl: deliveryPdfUrl ?? this.deliveryPdfUrl,
      deliveryPdfFileName: deliveryPdfFileName ?? this.deliveryPdfFileName,
      deliveryPdfUploaded: deliveryPdfUploaded ?? this.deliveryPdfUploaded,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      deliveredAt: deliveredAt ?? this.deliveredAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'code': code,
        'officeId': officeId,
        'customerPhone': customerPhone,
        'customerName': customerName,
        'address': address,
        'senderName': senderName,
        'orderAmount': orderAmount,
        'deliveryFee': deliveryFee,
        'systemFeeCharged': systemFeeCharged,
        'wasFreeTrial': wasFreeTrial,
        'notes': notes,
        'driverId': driverId,
        'status': status.name,
        'returnReason': returnReason,
        'isSettled': isSettled,
        'deliveryPhotoBase64': deliveryPhotoBase64,
        'deliveryPdfUrl': deliveryPdfUrl,
        'deliveryPdfFileName': deliveryPdfFileName,
        'deliveryPdfUploaded': deliveryPdfUploaded,
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
        'deliveredAt': deliveredAt?.toIso8601String(),
      };

  factory DeliveryOrder.fromJson(Map<String, dynamic> json) => DeliveryOrder(
        id: json['id'] as String,
        code: json['code'] as String,
        officeId: json['officeId'] as String,
        customerPhone: json['customerPhone'] as String,
        customerName: json['customerName'] as String,
        address: json['address'] as String,
        senderName: json['senderName'] as String? ?? '',
        orderAmount: (json['orderAmount'] as num).toDouble(),
        deliveryFee: (json['deliveryFee'] as num).toDouble(),
        systemFeeCharged: (json['systemFeeCharged'] as num).toDouble(),
        wasFreeTrial: json['wasFreeTrial'] as bool? ?? false,
        notes: json['notes'] as String? ?? '',
        driverId: json['driverId'] as String?,
        status: OrderStatus.values.byName(json['status'] as String),
        returnReason: json['returnReason'] as String?,
        isSettled: json['isSettled'] as bool? ?? false,
        deliveryPhotoBase64: json['deliveryPhotoBase64'] as String?,
        deliveryPdfUrl: json['deliveryPdfUrl'] as String?,
        deliveryPdfFileName: json['deliveryPdfFileName'] as String?,
        deliveryPdfUploaded: json['deliveryPdfUploaded'] as bool? ?? false,
        createdAt: DateTime.parse(json['createdAt'] as String),
        updatedAt: DateTime.parse(json['updatedAt'] as String),
        deliveredAt: json['deliveredAt'] != null
            ? DateTime.parse(json['deliveredAt'] as String)
            : null,
      );
}

class TopUpRequest {
  final String id;
  final String officeId;
  final String officeName;
  final double amount;
  final TopUpMethod method;
  final String senderPhoneOrRef;
  final String? screenshotBase64;
  final String? screenshotFileName;
  final TopUpStatus status;
  final String? adminNote;
  final DateTime createdAt;
  final DateTime? reviewedAt;

  const TopUpRequest({
    required this.id,
    required this.officeId,
    required this.officeName,
    required this.amount,
    required this.method,
    required this.senderPhoneOrRef,
    this.screenshotBase64,
    this.screenshotFileName,
    this.status = TopUpStatus.pending,
    this.adminNote,
    required this.createdAt,
    this.reviewedAt,
  });

  TopUpRequest copyWith({
    TopUpStatus? status,
    String? adminNote,
    DateTime? reviewedAt,
  }) {
    return TopUpRequest(
      id: id,
      officeId: officeId,
      officeName: officeName,
      amount: amount,
      method: method,
      senderPhoneOrRef: senderPhoneOrRef,
      screenshotBase64: screenshotBase64,
      screenshotFileName: screenshotFileName,
      status: status ?? this.status,
      adminNote: adminNote ?? this.adminNote,
      createdAt: createdAt,
      reviewedAt: reviewedAt ?? this.reviewedAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'officeId': officeId,
        'officeName': officeName,
        'amount': amount,
        'method': method.name,
        'senderPhoneOrRef': senderPhoneOrRef,
        'screenshotBase64': screenshotBase64,
        'screenshotFileName': screenshotFileName,
        'status': status.name,
        'adminNote': adminNote,
        'createdAt': createdAt.toIso8601String(),
        'reviewedAt': reviewedAt?.toIso8601String(),
      };

  factory TopUpRequest.fromJson(Map<String, dynamic> json) => TopUpRequest(
        id: json['id'] as String,
        officeId: json['officeId'] as String,
        officeName: json['officeName'] as String,
        amount: (json['amount'] as num).toDouble(),
        method: TopUpMethod.values.byName(json['method'] as String),
        senderPhoneOrRef: json['senderPhoneOrRef'] as String? ?? '',
        screenshotBase64: json['screenshotBase64'] as String?,
        screenshotFileName: json['screenshotFileName'] as String?,
        status: TopUpStatus.values.byName(json['status'] as String),
        adminNote: json['adminNote'] as String?,
        createdAt: DateTime.parse(json['createdAt'] as String),
        reviewedAt: json['reviewedAt'] != null
            ? DateTime.parse(json['reviewedAt'] as String)
            : null,
      );
}

class WalletTransaction {
  final String id;
  final String officeId;
  final WalletTxType type;
  final double amount;
  final double balanceAfter;
  final String description;
  final DateTime createdAt;

  const WalletTransaction({
    required this.id,
    required this.officeId,
    required this.type,
    required this.amount,
    required this.balanceAfter,
    required this.description,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'officeId': officeId,
        'type': type.name,
        'amount': amount,
        'balanceAfter': balanceAfter,
        'description': description,
        'createdAt': createdAt.toIso8601String(),
      };

  factory WalletTransaction.fromJson(Map<String, dynamic> json) =>
      WalletTransaction(
        id: json['id'] as String,
        officeId: json['officeId'] as String,
        type: WalletTxType.values.byName(json['type'] as String),
        amount: (json['amount'] as num).toDouble(),
        balanceAfter: (json['balanceAfter'] as num).toDouble(),
        description: json['description'] as String,
        createdAt: DateTime.parse(json['createdAt'] as String),
      );
}

class DailySettlement {
  final String id;
  final String officeId;
  final String driverId;
  final String driverName;
  final int deliveredCount;
  final int returnedCount;
  final double totalCashCollected;
  final double driverCommission;
  final double driverSystemContribution;
  final double netDueToOffice;
  final double officeNetProfit;
  final DateTime settledAt;

  const DailySettlement({
    required this.id,
    required this.officeId,
    required this.driverId,
    required this.driverName,
    required this.deliveredCount,
    required this.returnedCount,
    required this.totalCashCollected,
    required this.driverCommission,
    required this.driverSystemContribution,
    required this.netDueToOffice,
    required this.officeNetProfit,
    required this.settledAt,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'officeId': officeId,
        'driverId': driverId,
        'driverName': driverName,
        'deliveredCount': deliveredCount,
        'returnedCount': returnedCount,
        'totalCashCollected': totalCashCollected,
        'driverCommission': driverCommission,
        'driverSystemContribution': driverSystemContribution,
        'netDueToOffice': netDueToOffice,
        'officeNetProfit': officeNetProfit,
        'settledAt': settledAt.toIso8601String(),
      };

  factory DailySettlement.fromJson(Map<String, dynamic> json) =>
      DailySettlement(
        id: json['id'] as String,
        officeId: json['officeId'] as String,
        driverId: json['driverId'] as String,
        driverName: json['driverName'] as String,
        deliveredCount: (json['deliveredCount'] as num).toInt(),
        returnedCount: (json['returnedCount'] as num).toInt(),
        totalCashCollected: (json['totalCashCollected'] as num).toDouble(),
        driverCommission: (json['driverCommission'] as num).toDouble(),
        driverSystemContribution:
            (json['driverSystemContribution'] as num).toDouble(),
        netDueToOffice: (json['netDueToOffice'] as num).toDouble(),
        officeNetProfit: (json['officeNetProfit'] as num).toDouble(),
        settledAt: DateTime.parse(json['settledAt'] as String),
      );
}

class AppDatabaseState {
  final SystemSettings settings;
  final List<AppUser> users;
  final List<DeliveryOffice> offices;
  final List<Driver> drivers;
  final List<Customer> customers;
  final List<DeliveryOrder> orders;
  final List<TopUpRequest> topUpRequests;
  final List<WalletTransaction> walletTransactions;
  final List<DailySettlement> settlements;

  const AppDatabaseState({
    required this.settings,
    required this.users,
    required this.offices,
    required this.drivers,
    required this.customers,
    required this.orders,
    required this.topUpRequests,
    required this.walletTransactions,
    required this.settlements,
  });

  AppDatabaseState copyWith({
    SystemSettings? settings,
    List<AppUser>? users,
    List<DeliveryOffice>? offices,
    List<Driver>? drivers,
    List<Customer>? customers,
    List<DeliveryOrder>? orders,
    List<TopUpRequest>? topUpRequests,
    List<WalletTransaction>? walletTransactions,
    List<DailySettlement>? settlements,
  }) {
    return AppDatabaseState(
      settings: settings ?? this.settings,
      users: users ?? this.users,
      offices: offices ?? this.offices,
      drivers: drivers ?? this.drivers,
      customers: customers ?? this.customers,
      orders: orders ?? this.orders,
      topUpRequests: topUpRequests ?? this.topUpRequests,
      walletTransactions: walletTransactions ?? this.walletTransactions,
      settlements: settlements ?? this.settlements,
    );
  }

  Map<String, dynamic> toJson() => {
        'settings': settings.toJson(),
        'users': users.map((e) => e.toJson()).toList(),
        'offices': offices.map((e) => e.toJson()).toList(),
        'drivers': drivers.map((e) => e.toJson()).toList(),
        'customers': customers.map((e) => e.toJson()).toList(),
        'orders': orders.map((e) => e.toJson()).toList(),
        'topUpRequests': topUpRequests.map((e) => e.toJson()).toList(),
        'walletTransactions':
            walletTransactions.map((e) => e.toJson()).toList(),
        'settlements': settlements.map((e) => e.toJson()).toList(),
      };

  factory AppDatabaseState.fromJson(Map<String, dynamic> json) =>
      AppDatabaseState(
        settings: SystemSettings.fromJson(
            json['settings'] as Map<String, dynamic>? ?? const {}),
        users: (json['users'] as List<dynamic>? ?? const [])
            .map((e) => AppUser.fromJson(e as Map<String, dynamic>))
            .toList(),
        offices: (json['offices'] as List<dynamic>? ?? const [])
            .map((e) => DeliveryOffice.fromJson(e as Map<String, dynamic>))
            .toList(),
        drivers: (json['drivers'] as List<dynamic>? ?? const [])
            .map((e) => Driver.fromJson(e as Map<String, dynamic>))
            .toList(),
        customers: (json['customers'] as List<dynamic>? ?? const [])
            .map((e) => Customer.fromJson(e as Map<String, dynamic>))
            .toList(),
        orders: (json['orders'] as List<dynamic>? ?? const [])
            .map((e) => DeliveryOrder.fromJson(e as Map<String, dynamic>))
            .toList(),
        topUpRequests: (json['topUpRequests'] as List<dynamic>? ?? const [])
            .map((e) => TopUpRequest.fromJson(e as Map<String, dynamic>))
            .toList(),
        walletTransactions:
            (json['walletTransactions'] as List<dynamic>? ?? const [])
                .map((e) =>
                    WalletTransaction.fromJson(e as Map<String, dynamic>))
                .toList(),
        settlements: (json['settlements'] as List<dynamic>? ?? const [])
            .map((e) => DailySettlement.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}
