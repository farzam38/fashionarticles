import 'package:flutter/material.dart';

class ClothingItem {
  final String id;
  final String name;
  final String assetPath;
  final String category;
  final Color? customColor;

  const ClothingItem({
    required this.id,
    required this.name,
    required this.assetPath,
    required this.category,
    this.customColor,
  });
}

/// AR Virtual Try-On Wardrobe with transparent clothing items
/// These are designed specifically for AR overlay positioning
List<ClothingItem> sampleWardrobe = <ClothingItem>[
  const ClothingItem(
    id: 'tshirt-blue',
    name: 'Blue T-Shirt',
    assetPath: 'assets/images/ar_clothing/t_shirt_blue.png',
    category: 'tops',
  ),
  const ClothingItem(
    id: 'tshirt-red',
    name: 'Red T-Shirt',
    assetPath: 'assets/images/ar_clothing/t_shirt_red.png',
    category: 'tops',
  ),
  const ClothingItem(
    id: 'hoodie-gray',
    name: 'Gray Hoodie',
    assetPath: 'assets/images/ar_clothing/hoodie_gray.png',
    category: 'tops',
  ),
  const ClothingItem(
    id: 'dress-black',
    name: 'Black Dress',
    assetPath: 'assets/images/ar_clothing/dress_black.png',
    category: 'dresses',
  ),
  const ClothingItem(
    id: 'dress-red',
    name: 'Red Evening Dress',
    assetPath: 'assets/images/ar_clothing/dress_red.png',
    category: 'dresses',
    customColor: Colors.red,
  ),
  const ClothingItem(
    id: 'dress-blue',
    name: 'Blue Summer Dress',
    assetPath: 'assets/images/ar_clothing/dress_blue.png',
    category: 'dresses',
    customColor: Colors.blue,
  ),
  const ClothingItem(
    id: 'jacket-denim',
    name: 'Denim Jacket',
    assetPath: 'assets/images/ar_clothing/jacket_denim.png',
    category: 'outerwear',
  ),
  const ClothingItem(
    id: 'shirt-formal',
    name: 'Formal Shirt',
    assetPath: 'assets/images/ar_clothing/shirt_formal.png',
    category: 'tops',
  ),
];


