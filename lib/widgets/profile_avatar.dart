import 'package:flutter/material.dart';

/// Avatar bersama untuk sapaan Dashboard dan halaman Account.
/// URL penuh dipakai langsung; path relatif Laravel diarahkan ke /storage.
class ProfileAvatar extends StatelessWidget {
  const ProfileAvatar({
    super.key,
    required this.name,
    required this.imagePath,
    required this.size,
  });

  final String name;
  final String? imagePath;
  final double size;

  static const Color primary = Color(0xFF2563EB);
  static const Color paleBlue = Color(0xFFEFF6FF);
  static const String serverRoot = 'http://127.0.0.1:8000';

  static String? resolveImageUrl(String? rawPath) {
    final value = rawPath?.trim();
    if (value == null || value.isEmpty) return null;
    if (value.startsWith('https://') || value.startsWith('http://')) {
      return value;
    }

    var path = value.replaceAll('\\', '/');
    while (path.startsWith('/')) {
      path = path.substring(1);
    }
    if (path.isEmpty) return null;
    return path.startsWith('storage/')
        ? '$serverRoot/$path'
        : '$serverRoot/storage/$path';
  }

  @override
  Widget build(BuildContext context) {
    final url = resolveImageUrl(imagePath);
    return Container(
      width: size,
      height: size,
      padding: const EdgeInsets.all(2),
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          colors: [Color(0xFFBFDBFE), paleBlue],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: ClipOval(
        child: url == null
            ? _fallback()
            : Image.network(
                url,
                key: ValueKey(url),
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => _fallback(),
                loadingBuilder: (_, child, progress) => progress == null
                    ? child
                    : _fallback(showLoader: true),
              ),
      ),
    );
  }

  Widget _fallback({bool showLoader = false}) {
    final initial = name.trim().isEmpty ? '' : name.trim()[0].toUpperCase();
    return Container(
      color: paleBlue,
      alignment: Alignment.center,
      child: showLoader
          ? SizedBox(
              width: size * 0.3,
              height: size * 0.3,
              child: const CircularProgressIndicator(
                strokeWidth: 2,
                color: primary,
              ),
            )
          : initial.isEmpty
              ? Icon(Icons.person_outline_rounded, color: primary, size: size * 0.52)
              : Text(
                  initial,
                  style: TextStyle(
                    color: primary,
                    fontSize: size * 0.42,
                    fontWeight: FontWeight.w800,
                  ),
                ),
    );
  }
}
