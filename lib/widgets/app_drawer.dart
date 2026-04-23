import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/theme_provider.dart';

class AppDrawer extends StatelessWidget {
  final List<String> favorites;
  final VoidCallback onFavoritesPressed;
  final VoidCallback onThemeToggle;

  const AppDrawer({
    Key? key,
    required this.favorites,
    required this.onFavoritesPressed,
    required this.onThemeToggle,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Consumer<ThemeProvider>(
      builder: (context, themeProvider, child) {
        final theme = themeProvider.currentTheme;
        final isDark = themeProvider.isDarkMode;

        return Drawer(
          backgroundColor: theme.scaffoldBackgroundColor,
          child: ListView(
            padding: EdgeInsets.zero,
            children: [
              DrawerHeader(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: isDark
                        ? [const Color(0xFF1A2B3C), const Color(0xFF0A1929)]
                        : [Colors.blue, Colors.lightBlue],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Icon(
                      Icons.cloud,
                      size: 60,
                      color: Colors.white,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Weather Browser',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      'Real-time weather data',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
              ListTile(
                leading: Icon(Icons.home, color: theme.primaryColor),
                title: Text(
                  'Home',
                  style: theme.textTheme.bodyLarge,
                ),
                onTap: () {
                  Navigator.pop(context);
                },
              ),
              Divider(color: theme.dividerColor),
              ListTile(
                leading: Icon(Icons.favorite, color: Colors.red),
                title: Text(
                  'Favorites',
                  style: theme.textTheme.bodyLarge,
                ),
                trailing: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.red,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '${favorites.length}',
                    style: const TextStyle(color: Colors.white, fontSize: 12),
                  ),
                ),
                onTap: () {
                  Navigator.pop(context);
                  onFavoritesPressed();
                },
              ),
              Divider(color: theme.dividerColor),
              ListTile(
                leading: Icon(
                  isDark ? Icons.light_mode : Icons.dark_mode,
                  color: isDark ? Colors.amber : Colors.grey[700],
                ),
                title: Text(
                  isDark ? 'Light Mode' : 'Dark Mode',
                  style: theme.textTheme.bodyLarge,
                ),
                trailing: Switch(
                  value: isDark,
                  onChanged: (value) {
                    onThemeToggle();
                  },
                  activeColor: Colors.blue,
                ),
                onTap: onThemeToggle,
              ),
              Divider(color: theme.dividerColor),
              ListTile(
                leading: Icon(Icons.info, color: Colors.green),
                title: Text(
                  'About',
                  style: theme.textTheme.bodyLarge,
                ),
                onTap: () {
                  Navigator.pop(context);
                  _showAboutDialog(context, theme);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  void _showAboutDialog(BuildContext context, ThemeData theme) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: theme.cardColor,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: Row(
            children: [
              Icon(Icons.cloud, color: theme.primaryColor),
              const SizedBox(width: 10),
              Text(
                'About',
                style: theme.textTheme.titleLarge,
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Weather Browser App',
                style: theme.textTheme.titleLarge!.copyWith(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Features:',
                style: theme.textTheme.bodyMedium!.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              _buildFeatureItem(theme, 'Real-time weather data'),
              _buildFeatureItem(theme, 'Favorite cities'),
              _buildFeatureItem(theme, 'Dark/Light theme'),
              _buildFeatureItem(theme, 'Offline storage'),
              const SizedBox(height: 16),
              Text(
                'Version 1.0.0',
                style: theme.textTheme.bodySmall,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text('Close', style: TextStyle(color: theme.primaryColor)),
            ),
          ],
        );
      },
    );
  }

  Widget _buildFeatureItem(ThemeData theme, String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(Icons.check_circle, size: 16, color: Colors.green),
          const SizedBox(width: 8),
          Text(text, style: theme.textTheme.bodyMedium),
        ],
      ),
    );
  }
}