import 'package:flutter/material.dart';

const categories = <String>[
  'Food',
  'Transportation',
  'Bills',
  'School',
  'Business',
  'Shopping',
  'Emergency',
  'Savings',
  'Debt Payment',
  'Others',
];

const defaultWallets = <String>['Cash', 'GCash', 'Maya', 'Bank', 'Savings'];

IconData categoryIcon(String category) {
  switch (category) {
    case 'Food':
      return Icons.restaurant_rounded;
    case 'Transportation':
      return Icons.directions_bus_rounded;
    case 'Bills':
      return Icons.receipt_long_rounded;
    case 'School':
      return Icons.school_rounded;
    case 'Business':
      return Icons.storefront_rounded;
    case 'Shopping':
      return Icons.shopping_bag_rounded;
    case 'Emergency':
      return Icons.local_hospital_rounded;
    case 'Savings':
      return Icons.savings_rounded;
    case 'Debt Payment':
      return Icons.credit_card_rounded;
    default:
      return Icons.more_horiz_rounded;
  }
}
