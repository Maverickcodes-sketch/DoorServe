import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/models.dart';
import '../providers/state_providers.dart';
import '../utils/app_theme.dart';
import '../widgets/premium_app_bar.dart';
import 'provider_profile_screen.dart';

class ProviderScreen extends ConsumerWidget {
  final Service service;
  const ProviderScreen({super.key, required this.service});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final search = ref.watch(searchProvider);
    final selectedTab = ref.watch(providerTabProvider);
    final favorites = ref.watch(favoritesProvider);
    final providersAsync = ref.watch(dynamicProvidersProvider);

    return Scaffold(
      appBar: PremiumAppBar(
        title: service.name,
        leading: IconButton(icon: const Icon(Icons.chevron_left), onPressed: () => Navigator.pop(context)),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              decoration: InputDecoration(
                hintText: "Search experts...",
                prefixIcon: const Icon(Icons.search, color: AppColors.primary),
                filled: true,
                fillColor: Theme.of(context).cardColor,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
              ),
              onChanged: (value) => ref.read(searchProvider.notifier).state = value,
            ),
          ),
          Expanded(
            child: providersAsync.when(
              data: (providersList) {
                final filtered = providersList.where((p) {
                  final matchesSearch = p.serviceCategory.toLowerCase() == service.name.toLowerCase() &&
                      p.name.toLowerCase().contains(search.toLowerCase());
                  if (selectedTab == 1) return matchesSearch && favorites.contains(p.uid);
                  return matchesSearch;
                }).toList();

                if (filtered.isEmpty) {
                  return const Center(child: Text("No experts found.", style: TextStyle(color: Colors.grey)));
                }

                return ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: filtered.length,
                  itemBuilder: (context, index) => ProviderCard(provider: filtered[index]),
                );
              },
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (err, stack) => Center(child: Text("Error: $err")),
            ),
          ),
        ],
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: selectedTab,
        onTap: (index) => ref.read(providerTabProvider.notifier).state = index,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.grid_view_rounded), label: "All Experts"),
          BottomNavigationBarItem(icon: Icon(Icons.favorite_rounded), label: "Favorites"),
        ],
      ),
    );
  }
}

class ProviderCard extends ConsumerStatefulWidget {
  final ProviderModel provider;
  const ProviderCard({super.key, required this.provider});

  @override
  ConsumerState<ProviderCard> createState() => _ProviderCardState();
}

class _ProviderCardState extends ConsumerState<ProviderCard> {
  final bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    final p = widget.provider;
    final isFav = ref.watch(favoritesProvider).contains(p.uid);

    return AnimatedScale(
      scale: _isPressed ? 0.98 : 1.0,
      duration: const Duration(milliseconds: 100),
      child: Card(
        margin: const EdgeInsets.only(bottom: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ProviderProfileScreen(provider: p))),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Hero(
                  tag: p.uid,
                  child: CircleAvatar(
                    radius: 32,
                    backgroundImage: p.image.isNotEmpty
                        ? NetworkImage(p.image)
                        : const NetworkImage("https://randomuser.me/api/portraits/lego/1.jpg"),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(p.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17)),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          const Icon(Icons.star_rounded, color: Colors.orange, size: 18),
                          const SizedBox(width: 4),
                          Text("${p.rating.toStringAsFixed(1)}", style: const TextStyle(fontWeight: FontWeight.w600)),
                          const SizedBox(width: 12),
                          Text("₹${p.fee}", style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.primary)),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: p.isAvailable ? Colors.green.withOpacity(0.1) : Colors.red.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          p.isAvailable ? "Available Now" : "Currently Busy",
                          style: TextStyle(
                            color: p.isAvailable ? Colors.green : Colors.red,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Column(
                  children: [
                    IconButton(
                      icon: Icon(isFav ? Icons.favorite_rounded : Icons.favorite_border_rounded, color: Colors.red),
                      onPressed: () {
                        final favs = {...ref.read(favoritesProvider)};
                        if (isFav) {
                          favs.remove(p.uid);
                        } else {
                          favs.add(p.uid);
                        }
                        ref.read(favoritesProvider.notifier).state = favs;
                      },
                    ),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        minimumSize: const Size(80, 36),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ProviderProfileScreen(provider: p))),
                      child: const Text("Book", style: TextStyle(fontWeight: FontWeight.bold)),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
