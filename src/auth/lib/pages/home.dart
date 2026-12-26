// lib/pages/home.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../services/stock.dart';
import '../services/cart_provider.dart';
import '../services/product.dart';
import '../services/product_service.dart';
import 'cart_page.dart';
import 'admin_dashboard.dart';
import 'chatbot_page.dart';
import 'orders_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _selectedCategoryIndex = 0;
  int _bottomNavIndex = 0; // 0 = Home, 1 = Orders, 2 = Cart
  String _searchQuery = "";
  final TextEditingController _searchController = TextEditingController();
  bool _isLoading = true;

  final List<String> categories = [
    "All Items",
    "Beverage",
    "Dairy",
    "Snacks",
    "Ice Cream",
    "Pastries"
  ];

  final Map<String, IconData> categoryIcons = const {
    "All Items": Icons.grid_view,
    "Beverage": Icons.local_drink,
    "Dairy": Icons.water_drop,
    "Snacks": Icons.cookie,
    "Pastries": Icons.breakfast_dining,
    "Ice Cream": Icons.icecream,
  };

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _isLoading = false);
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF9F9FB),
      // Only show AppBar on Home Tab (Index 0)
      appBar: _bottomNavIndex == 0 ? _buildAppBar(context) : null,

      // SWITCH THE BODY BASED ON SELECTED TAB
      body: _bottomNavIndex == 0
          ? _buildHomeContent()
          : const OrdersPage(),

      floatingActionButton: _bottomNavIndex == 0
          ? Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: FloatingActionButton(
                backgroundColor: const Color(0xFFA52A2A),
                onPressed: () async {
                  final user = FirebaseAuth.instance.currentUser;
                  bool isAdmin = false;
                  if (user != null) {
                    final doc = await FirebaseFirestore.instance
                        .collection('users')
                        .doc(user.uid)
                        .get();
                    if (doc.exists && doc.data()?['role'] == 'admin') {
                      isAdmin = true;
                    }
                  }
                  if (!mounted) return;
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => ChatbotPage(isAdmin: isAdmin)),
                  );
                },
                child: const Icon(Icons.chat_bubble_outline, color: Colors.white),
              ),
            )
          : null,
      floatingActionButtonLocation: FloatingActionButtonLocation.startDocked,

      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _bottomNavIndex,
        onTap: (i) {
          if (i == 2) {
            // Cart is still a separate page push
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const CartPage()),
            );
          } else {
            // Switch tabs
            setState(() => _bottomNavIndex = i);
          }
        },
        selectedItemColor: const Color(0xFFFF324B),
        unselectedItemColor: Colors.grey,
        backgroundColor: Colors.white,
        type: BottomNavigationBarType.fixed,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.flash_on), label: "Home"),
          BottomNavigationBarItem(
              icon: Icon(Icons.inventory_2_outlined), label: "Orders"),
          BottomNavigationBarItem(
              icon: Icon(Icons.shopping_cart_outlined), label: "Cart"),
        ],
      ),
    );
  }

  // --- HELPER METHODS ---

  PreferredSizeWidget _buildAppBar(BuildContext context) {
    return AppBar(
      backgroundColor: Colors.transparent,
      elevation: 0,
      toolbarHeight: 70,
      automaticallyImplyLeading: false,
      title: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text("HELLO",
              style: TextStyle(
                  color: Colors.black,
                  fontSize: 22,
                  fontWeight: FontWeight.bold)),
        ],
      ),
      actions: [
        IconButton(
          icon: const Icon(Icons.admin_panel_settings,
              size: 28, color: Colors.black),
          onPressed: () async {
            final user = FirebaseAuth.instance.currentUser;
            bool isAdmin = false;
            if (user != null) {
              final doc = await FirebaseFirestore.instance
                  .collection('users')
                  .doc(user.uid)
                  .get();
              if (doc.exists && doc.data()?['role'] == 'admin') isAdmin = true;
            }
            if (!mounted) return;
            if (isAdmin) {
              Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => const AdminDashboardPage()));
            } else {
              ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Access denied. Admins only.')));
            }
          },
        ),
        IconButton(
          icon: const Icon(Icons.menu, size: 28, color: Colors.black),
          onPressed: () => Navigator.pushNamed(context, '/settings'),
        ),
        const SizedBox(width: 10),
      ],
    );
  }

  Widget _buildHomeContent() {
    final stockProvider = context.watch<StockProvider>();
    final allProducts = stockProvider.products;

    // CR-03: Use reusable client-side filter helper from ProductService
    final filteredProducts = ProductService.filterProducts(
      products: allProducts,
      query: _searchQuery,
      category: categories[_selectedCategoryIndex],
    );

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        children: [
          // REMOVED: ActiveOrderCard widget
          const SizedBox(height: 10),

          // Search (CR-03: Added controller & clear-filter button)
          TextField(
            controller: _searchController,
            onChanged: (v) => setState(() => _searchQuery = v),
            decoration: InputDecoration(
              hintText: "Search products...",
              filled: true,
              fillColor: const Color(0xFFF0F1F3),
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _searchQuery.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear),
                      tooltip: "Clear search",
                      onPressed: () {
                        _searchController.clear();
                        setState(() => _searchQuery = "");
                      },
                    )
                  : null,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(15),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          const SizedBox(height: 25),

          // Categories
          SizedBox(
            height: 45,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: categories.length,
              separatorBuilder: (_, __) => const SizedBox(width: 10),
              itemBuilder: (context, index) {
                final isSelected = _selectedCategoryIndex == index;
                final category = categories[index];
                return GestureDetector(
                  onTap: () => setState(() => _selectedCategoryIndex = index),
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? const Color(0xFFFF324B)
                          : const Color(0xFFF0F1F3),
                      borderRadius: BorderRadius.circular(25),
                    ),
                    child: Row(
                      children: [
                        Icon(categoryIcons[category] ?? Icons.category,
                            size: 18,
                            color: isSelected ? Colors.white : Colors.black54),
                        const SizedBox(width: 8),
                        Text(category,
                            style: TextStyle(
                                color: isSelected
                                    ? Colors.white
                                    : Colors.black87)),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 25),

          // Grid
          if (_isLoading)
            const Center(child: CircularProgressIndicator())
          else if (filteredProducts.isEmpty)
            const Center(
                child: Padding(
                    padding: EdgeInsets.all(20.0),
                    child: Text("No products found",
                        style: TextStyle(color: Colors.grey))))
          else
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: filteredProducts.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  childAspectRatio: 0.65,
                  crossAxisSpacing: 15,
                  mainAxisSpacing: 15),
              itemBuilder: (context, index) =>
                  _buildProductCard(filteredProducts[index]),
            ),
          const SizedBox(height: 80),
        ],
      ),
    );
  }

  Widget _buildProductCard(Product product) {
    final isOut = product.stock == 0;
    return Consumer<CartProvider>(
      builder: (context, cart, _) {
        return Container(
          decoration: BoxDecoration(
              color: Colors.white, borderRadius: BorderRadius.circular(15)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 5,
                child: ClipRRect(
                  borderRadius:
                      const BorderRadius.vertical(top: Radius.circular(15)),
                  child: product.imagePath.startsWith('http')
                      ? Image.network(product.imagePath,
                          width: double.infinity,
                          fit: BoxFit.cover,
                          errorBuilder: (c, o, s) => Container(
                              color: Colors.grey[200],
                              child: const Icon(Icons.broken_image)))
                      : Image.asset(product.imagePath,
                          width: double.infinity,
                          fit: BoxFit.cover,
                          errorBuilder: (c, o, s) => Container(
                              color: Colors.grey[200],
                              child: const Icon(Icons.image_not_supported))),
                ),
              ),
              Expanded(
                flex: 5,
                child: Padding(
                  padding: const EdgeInsets.all(10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(product.name,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis),
                      Text(product.price),
                      const Spacer(),
                      Text("${product.stock} in stock",
                          style: TextStyle(
                              fontSize: 12,
                              color: isOut ? Colors.red : Colors.grey)),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                              backgroundColor: isOut
                                  ? Colors.grey
                                  : const Color(0xFFFF324B)),
                          onPressed: isOut
                              ? null
                              : () {
                                  if (cart.addToCart(product)) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(
                                            content:
                                                Text("Added ${product.name}"),
                                            duration: const Duration(
                                                milliseconds: 500)));
                                  } else {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                        const SnackBar(
                                            content:
                                                Text("Max stock reached!")));
                                  }
                                },
                          child: Text(isOut ? "Sold Out" : "Add"),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}