import '../l10n/ui_strings.dart';

import 'package:flutter/material.dart';

/// Demo content is deliberately separate from the PHP API contract.
/// No student identity or private campus data is inferred from this fixture.
class DemoData {
  DemoData._();
  static String get studentName => uiStrings.xiaoyu;
  static String get schoolName => uiStrings.campuraDemoCampus;
  static String get weatherPlace => uiStrings.wuhanJiangxia;
  static const weatherTemperature = 24;

  static List<CampusAnnouncement> get announcements => <CampusAnnouncement>[
    CampusAnnouncement(1, uiStrings.demoImportantNoticeBody, 2),
    CampusAnnouncement(
      4,
      uiStrings.demoLibraryNoticeBody,
      2,
    ),
    CampusAnnouncement(2, uiStrings.welcomeToTheCampuraOneAndroid, 0),
    CampusAnnouncement(3, uiStrings.urgentAnnouncementsAppearFirstHere, 1),
  ];

  static List<CampusCourse> get courses => <CampusCourse>[
     CampusCourse(uiStrings.collegeEnglish, 1, 8, 0, 9, 35, uiStrings.academicBuildingA203, uiStrings.instructorChen),
     CampusCourse(uiStrings.advancedMathematics, 1, 10, 0, 11, 35, uiStrings.academicBuildingB101, uiStrings.instructorLi),
     CampusCourse(uiStrings.introductionToProgramming, 2, 8, 0, 9, 35, uiStrings.trainingBuilding, uiStrings.instructorWang),
     CampusCourse(uiStrings.physicalEducation, 2, 15, 0, 16, 35, uiStrings.sportsField, uiStrings.instructorZhao),
     CampusCourse(uiStrings.linearAlgebra, 3, 10, 0, 11, 35, uiStrings.academicBuildingA305, uiStrings.instructorLiu),
     CampusCourse(uiStrings.ethicsAndLaw, 4, 8, 0, 9, 35, uiStrings.academicBuildingC202, uiStrings.instructorZhou),
     CampusCourse(uiStrings.introductionToComputing, 4, 14, 0, 15, 35, uiStrings.trainingBuilding2, uiStrings.instructorSun),
     CampusCourse(uiStrings.classMeeting, 5, 16, 0, 17, 0, uiStrings.academicBuildingA203, uiStrings.academicAdviser),
  ];

  static List<CampusCalendarEvent> get calendarEvents => <CampusCalendarEvent>[
    CampusCalendarEvent(
      uiStrings.openingWeek,
      DateTime(2026, 9, 1),
      DateTime(2026, 9, 7),
      uiStrings.termSchedule,
    ),
    CampusCalendarEvent(
      uiStrings.campusClubFair,
      DateTime(2026, 10, 16),
      DateTime(2026, 10, 16),
      uiStrings.campusEvents,
    ),
    CampusCalendarEvent(
      uiStrings.midtermCourseFeedback,
      DateTime(2026, 11, 9),
      DateTime(2026, 11, 13),
      uiStrings.academicEvents,
    ),
    CampusCalendarEvent(
      uiStrings.winterSportsMeet,
      DateTime(2026, 12, 5),
      DateTime(2026, 12, 5),
      uiStrings.campusEvents,
    ),
  ];

  static List<CampusShop> get shops => <CampusShop>[
    CampusShop(1, uiStrings.lakesideCoffee, uiStrings.studentServicesAreaFirstFloor, uiStrings.coffeeAndLightMeals, Icons.local_cafe_rounded),
    CampusShop(2, uiStrings.campusBookshop, uiStrings.libraryFirstFloor, uiStrings.booksAndStationery, Icons.menu_book_rounded),
    CampusShop(3, uiStrings.diningHall, uiStrings.eastSideOfTheCentralPlaza, uiStrings.foodAndDrinks, Icons.restaurant_rounded),
  ];

  static List<CampusProduct> get products => <CampusProduct>[
    CampusProduct(101, 1, uiStrings.latte, 16, uiStrings.freshCoffeeHotOrIced, Icons.coffee_rounded),
    CampusProduct(102, 1, uiStrings.chickenSandwich, 18, uiStrings.lightLunch, Icons.lunch_dining_rounded),
    CampusProduct(103, 2, uiStrings.classNotebook, 8, uiStrings.a5GridNotebook, Icons.edit_note_rounded),
    CampusProduct(104, 3, uiStrings.lunchCombo, 22, uiStrings.mainDishWithASide, Icons.ramen_dining_rounded),
  ];

  static final _promotionEpoch = DateTime.now();

  static List<CampusPromotion> get promotions => <CampusPromotion>[
    CampusPromotion(
      201,
      101,
      uiStrings.secondCoffeeHalfPrice,
      uiStrings.todaySPicks,
      endTime: _promotionEpoch.add(const Duration(hours: 8)),
    ),
    CampusPromotion(
      202,
      104,
      uiStrings.lunchComboDeal,
      uiStrings.diningHallOffer,
      endTime: _promotionEpoch.add(const Duration(days: 3)),
    ),
    CampusPromotion(
      203,
      103,
      uiStrings.backToSchoolStationeryBundle,
      uiStrings.campusBookshop,
      endTime: _promotionEpoch.add(const Duration(days: 14)),
    ),
  ];

  static const largeAdAssets = [
    'assets/demo/ad_banner1.png',
    'assets/demo/ad_banner2.png',
    'assets/demo/ad_banner3.png',
    'assets/demo/ad_banner4.png',
  ];

  static List<CampusCourse> coursesOn(DateTime date) =>
      courses.where((course) => course.weekday == date.weekday).toList()
        ..sort((a, b) => a.startMinutes.compareTo(b.startMinutes));
}

class CampusAnnouncement {
  const CampusAnnouncement(
    this.id,
    this.content,
    this.type, {
    this.startTime,
    this.endTime,
    this.createdAt,
    this.updatedAt,
  });
  final int id;
  final String content;
  final DateTime? startTime;
  final DateTime? endTime;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  bool isActive(DateTime now) =>
      (startTime == null || !now.isBefore(startTime!)) &&
      (endTime == null || !now.isAfter(endTime!));

  String get fingerprint =>
      '$id|$type|$content|$startTime|$endTime|$createdAt|$updatedAt';

  /// 0 daily, 1 emergency, 2 important Markdown, matching the Server.
  final int type;
  String get category => switch (type) {
    1 => uiStrings.urgent,
    2 => uiStrings.important,
    _ => uiStrings.general,
  };
}

class CampusCourse {
  const CampusCourse(
    this.title,
    this.weekday,
    this.startHour,
    this.startMinute,
    this.endHour,
    this.endMinute,
    this.location,
    this.teacher,
  );
  final String title;
  final int weekday;
  final int startHour;
  final int startMinute;
  final int endHour;
  final int endMinute;
  final String location;
  final String teacher;
  int get startMinutes => startHour * 60 + startMinute;
  int get endMinutes => endHour * 60 + endMinute;
  DateTime startOn(DateTime date) =>
      DateTime(date.year, date.month, date.day, startHour, startMinute);
  DateTime endOn(DateTime date) =>
      DateTime(date.year, date.month, date.day, endHour, endMinute);
  String get timeLabel =>
      '${_clock(startHour, startMinute)}–${_clock(endHour, endMinute)}';
  static String _clock(int h, int m) =>
      '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}';
}

class CampusCalendarEvent {
  const CampusCalendarEvent(this.title, this.start, this.end, this.category);
  final String title;
  final DateTime start;
  final DateTime end;
  final String category;
  bool includes(DateTime day) {
    final d = DateTime(day.year, day.month, day.day);
    return !d.isBefore(start) && !d.isAfter(end);
  }
}

class CampusShop {
  const CampusShop(this.id, this.name, this.address, this.slogan, this.icon);
  final int id;
  final String name;
  final String address;
  final String slogan;
  final IconData icon;
}

class CampusProduct {
  const CampusProduct(
    this.id,
    this.shopId,
    this.name,
    this.price,
    this.introduction,
    this.icon,
  );
  final int id;
  final int shopId;
  final String name;
  final double price;
  final String introduction;
  final IconData icon;
}

class CampusPromotion {
  const CampusPromotion(
    this.id,
    this.productId,
    this.rule,
    this.subtitle, {
    this.endTime,
  });
  final DateTime? endTime;
  bool get isActive => endTime == null || !DateTime.now().isAfter(endTime!);
  String get remainingLabel {
    if (endTime == null) return uiStrings.noEndDateDemo;
    final remaining = endTime!.difference(DateTime.now());
    if (remaining.isNegative) return uiStrings.ended;
    return remaining.inHours < 24
        ? uiStrings.endingSoonDemo
        : uiStrings.dayLeftDemoOtherDaysLeft((remaining.inHours / 24).ceil());
  }

  final int id;
  final int productId;
  final String rule;
  final String subtitle;
}

enum SearchMode {
  smart('smart'),
  all('all'),
  product('product'),
  shop('shop');

  const SearchMode(this.apiValue);

  String get title => switch (this) {
    smart => uiStrings.smartSearch,
    all => uiStrings.allContent,
    product => uiStrings.searchProducts,
    shop => uiStrings.searchMerchants,
  };
  final String apiValue;
}

class SearchHit {
  const SearchHit(
    this.kind,
    this.targetId,
    this.title,
    this.subtitle,
    this.icon,
  );
  final String kind;
  final int targetId;
  final String title;
  final String subtitle;
  final IconData icon;
}

List<SearchHit> searchDemo(String query, SearchMode mode) {
  final q = query.trim().toLowerCase();
  if (q.isEmpty) return [];
  final hits = <SearchHit>[];
  if (mode == SearchMode.all || mode == SearchMode.smart) {
    for (final sale in DemoData.promotions) {
      final product = DemoData.products.firstWhere(
        (p) => p.id == sale.productId,
      );
      if ('${sale.rule} ${sale.subtitle} ${product.name}'
          .toLowerCase()
          .contains(q)) {
        hits.add(
          SearchHit(
            'promotion',
            sale.id,
            sale.rule,
            product.name,
            Icons.sell_rounded,
          ),
        );
      }
    }
  }
  if (mode != SearchMode.shop) {
    for (final product in DemoData.products) {
      if ('${product.name} ${product.introduction}'.toLowerCase().contains(q)) {
        hits.add(
          SearchHit(
            'product',
            product.id,
            product.name,
            '${formatDemoPrice(product.price)} · ${product.introduction}',
            product.icon,
          ),
        );
      }
    }
  }
  if (mode != SearchMode.product) {
    for (final shop in DemoData.shops) {
      if ('${shop.name} ${shop.slogan} ${shop.address}'.toLowerCase().contains(
        q,
      )) {
        hits.add(
          SearchHit('shop', shop.id, shop.name, shop.address, shop.icon),
        );
      }
    }
  }
  return hits;
}
