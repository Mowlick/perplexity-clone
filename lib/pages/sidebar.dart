// sidebar.dart
import 'package:flutter/material.dart';
import 'package:perplexity/theme/appcolors.dart';
import 'package:perplexity/widgets/createbutton.dart';
import 'package:perplexity/widgets/sidebarbutton.dart';

class SideBar extends StatefulWidget {
  const SideBar({super.key});

  @override
  State<SideBar> createState() => _SideBarState();
}

class _SideBarState extends State<SideBar> {
  bool isHovering = false;
  String? activeTab;
  String? hoveredMenu;
  OverlayEntry? _overlayEntry;

  @override
  void initState() {
    super.initState();
    activeTab = "Home"; // highlight Home at startup
  }

  @override
  void dispose() {
    _removeOverlay();
    super.dispose();
  }

  void _removeOverlay() {
    if (_overlayEntry != null) {
      _overlayEntry!.remove();
      _overlayEntry = null;
    }
  }

  void _createOverlay() {
    _removeOverlay();

    final renderBox = context.findRenderObject() as RenderBox;
    final position = renderBox.localToGlobal(Offset.zero);

    _overlayEntry = OverlayEntry(
      builder: (context) => Positioned(
        left: position.dx + renderBox.size.width,
        top: position.dy,
        bottom: 0, // extend full height
        child: MouseRegion(
          onEnter: (_) => setState(() => isHovering = true),
          onExit: (_) {
            setState(() {
              isHovering = false;
              hoveredMenu = null;
            });
            _removeOverlay();
          },
          child: Material(
            color: Colors.transparent,
            child: Container(
              width: 220, // fixed column width
              color: AppColors.sideNav,
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: _buildSubMenu(hoveredMenu),
              ),
            ),
          ),
        ),
      ),
    );

    Overlay.of(context).insert(_overlayEntry!);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 70,
      color: AppColors.sideNav,
      child: Column(
        children: [
          const SizedBox(height: 15),
          ClipRRect(
            child: Image.asset(
              "assets/perplexitylogo.png",
              width: 50,
              height: 50,
              fit: BoxFit.contain,
            ),
          ),
          const SizedBox(height: 25),

          // Create Button
          CreateButton(
            isCollapsed: true,
            onTap: () {},
          ),
          const SizedBox(height: 25),

          // Menu Items
          _buildMenuItem("Home", Icons.search),
          _buildMenuItem("Discover", Icons.auto_awesome),
          _buildMenuItem("Spaces", Icons.language),

          const Spacer(),

          // Sign In Button
          Padding(
            padding: const EdgeInsets.only(bottom: 20),
            child: InkWell(
              borderRadius: BorderRadius.circular(24),
              onTap: () {},
              child: Column(
                children: [
                  Container(
                    decoration: const BoxDecoration(
                      color: AppColors.accent,
                      shape: BoxShape.circle,
                    ),
                    padding: const EdgeInsets.all(6),
                    child: const Icon(
                      Icons.person_outlined,
                      color: Colors.black,
                      size: 20,
                    ),
                  ),
                  Text(
                    "Sign In",
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.accent,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // --- MENU ITEM BUILDER ---
  Widget _buildMenuItem(String name, IconData icon, {bool hasSubMenu = true}) {
    return MouseRegion(
      onEnter: (_) {
        if (!hasSubMenu) return;
        // 🚫 No setState here — avoid rebuilding the button while user is about to click
        hoveredMenu = name;

        if (_overlayEntry == null) {
          _createOverlay();
        } else {
          // Just rebuild the overlay with the new hovered menu
          _overlayEntry!.markNeedsBuild();
        }
      },
      onExit: (_) {
        // Do nothing here; overlay closes itself when mouse leaves it
        // (onExit in the overlay's MouseRegion)
      },
      child: SideBarButton(
        isCollapsed: true,
        icon: icon,
        text: name,
        isActive: activeTab == name,
        onTap: () {
          setState(() {
            activeTab = name; // ✅ click sets active tab
          });
        },
      ),
    );
  }

  // --- SUBMENU BUILDER ---
  Widget _buildSubMenu(String? menu) {
    if (menu == null) return const SizedBox.shrink();

    if (menu == "Home") {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader(menu, Icons.edit_outlined),
          const Divider(color: Colors.white24, thickness: 0.5),
          const SizedBox(height: 20),
          _subItem(Icons.bar_chart_outlined, "Finance"),
          _subItem(Icons.flight_outlined, "Travel"),
          _subItem(Icons.menu_book_outlined, "Academic"),
          const SizedBox(height: 20),
          Text(
            "Library",
            style: TextStyle(
              color: Colors.white54,
              fontWeight: FontWeight.bold,
              fontSize: 12,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: const [
              Icon(Icons.add, size: 16, color: Colors.white70),
              SizedBox(width: 6),
              Flexible(
                child: Text(
                  "Create a Thread",
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 14,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ],
          ),
        ],
      );
    }

    if (menu == "Discover") {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader(menu, Icons.tune_outlined),
          const Divider(color: Colors.white24, thickness: 0.5),
          const SizedBox(height: 10),
          Text(
            "Topics",
            style: TextStyle(
              color: Colors.white54,
              fontWeight: FontWeight.bold,
              fontSize: 12,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(height: 10),
          _subItem(Icons.star_border, "Top"),
          _subItem(Icons.public, "Tech & Science"),
          _subItem(Icons.attach_money, "Finance"),
          _subItem(Icons.palette_outlined, "Arts & Culture"),
          _subItem(Icons.sports_soccer_outlined, "Sports"),
          _subItem(Icons.tv_outlined, "Entertainment"),
        ],
      );
    }

    if (menu == "Spaces") {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader(menu, Icons.edit_outlined),
          const Divider(color: Colors.white24, thickness: 0.5),
          const SizedBox(height: 10),
          _subItem(Icons.info_outline, "Welcome"),
          const SizedBox(height: 10),
          Row(
            children: const [
              Icon(Icons.add, size: 16, color: Colors.white70),
              SizedBox(width: 6),
              Flexible(
                child: Text(
                  "Create a Space",
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 14,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ],
          ),
        ],
      );
    }

    return const SizedBox.shrink();
  }

  // --- HEADER + SUBITEM HELPERS ---
  Widget _buildHeader(String title, IconData icon) {
    return Row(
      children: [
        Icon(icon, color: Colors.white, size: 18),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            title,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 15,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ),
      ],
    );
  }

  Widget _subItem(IconData icon, String label) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Icon(icon, size: 16, color: Colors.white70),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              label,
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 14,
                fontWeight: FontWeight.w100,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
