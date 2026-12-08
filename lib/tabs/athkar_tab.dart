import 'package:flutter/material.dart';

class AthkarTab extends StatelessWidget {
  const AthkarTab({super.key});

  @override
  Widget build(BuildContext context) {
    return const SafeArea(
      child: Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.auto_stories_outlined, size: 58, color: Color(0xFF176B5B)),
              SizedBox(height: 14),
              Text('الأذكار', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
              SizedBox(height: 8),
              Text('هذه القائمة محفوظة ضمن التطبيق. سنعمل على الأذكار في مرحلتها.',
                  textAlign: TextAlign.center, style: TextStyle(color: Colors.black54)),
            ],
          ),
        ),
      ),
    );
  }
}
