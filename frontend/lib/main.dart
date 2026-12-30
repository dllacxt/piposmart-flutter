import 'dart:async';
import 'dart:convert' show utf8;
import 'dart:ui' show ImageFilter;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:qr_flutter/qr_flutter.dart';

import 'api.dart';

part 'login.dart';
part 'dashboard.dart';
part 'orders.dart';
part 'editor.dart';
part 'scanner.dart';
part 'account.dart';
part 'operations.dart';
part 'extra_pages.dart';
part 'notifications.dart';

const red = Color(0xffc30716),
    ink = Color(0xff211e26),
    grey = Color(0xff736f78),
    paper = Color(0xfff4f4f6),
    white = Colors.white;
const colors = [
  Color(0xff7330bb),
  Color(0xff007b90),
  Color(0xffa46000),
  Color(0xff147d4b),
];
final currency = NumberFormat.currency(
  locale: 'id_ID',
  symbol: 'Rp ',
  decimalDigits: 0,
);
String money(num n) => currency.format(n);
String code(int id) => 'TR/${id.toString().padLeft(5, '0')}';
DateTime date(int seconds) =>
    DateTime.fromMillisecondsSinceEpoch(seconds * 1000);
String stamp(int seconds) =>
    DateFormat('dd MMM yyyy, HH:mm', 'id_ID').format(date(seconds));
Text txt(
  String text, [
  double size = 14,
  FontWeight weight = FontWeight.w400,
  Color color = ink,
]) => Text(
  text,
  style: TextStyle(
    fontSize: size,
    fontWeight: weight,
    color: color,
    height: 1.32,
  ),
);
const bold = FontWeight.w700, medium = FontWeight.w500;
Widget gap(double h) => SizedBox(height: h, width: h);

class PipoMark extends StatelessWidget {
  final double size;
  final Color color;
  const PipoMark({super.key, this.size = 38, this.color = red});
  @override
  Widget build(BuildContext context) =>
      RaisedImage(path: 'assets/piposmart-mark.png', size: size, color: color);
}

class RaisedImage extends StatelessWidget {
  final String path;
  final double size;
  final Color? color;
  const RaisedImage({
    super.key,
    required this.path,
    required this.size,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    Widget picture(Color? tint) => Image.asset(
      path,
      width: size,
      height: size,
      fit: BoxFit.contain,
      color: tint,
      excludeFromSemantics: true,
    );
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          Positioned(
            left: 0,
            top: 2,
            child: ImageFiltered(
              imageFilter: ImageFilter.blur(sigmaX: 1.5, sigmaY: 1.5),
              child: picture(const Color(0x55000000)),
            ),
          ),
          Positioned(
            left: 0,
            top: 0.8,
            child: picture(const Color(0x33000000)),
          ),
          picture(color),
        ],
      ),
    );
  }
}

Widget art(String key, double size) => Image.asset(
  'assets/$key.${['laundry', 'machine'].contains(key) ? 'png' : 'webp'}',
  width: size,
  height: size,
  fit: BoxFit.contain,
  excludeFromSemantics: true,
);
Widget box(
  Widget child, {
  double pad = 16,
  Color color = white,
  double radius = 18,
}) => Container(
  padding: EdgeInsets.all(pad),
  decoration: BoxDecoration(
    color: color,
    borderRadius: BorderRadius.circular(radius),
    boxShadow: const [
      BoxShadow(color: Color(0x0c1f1825), blurRadius: 12, offset: Offset(0, 3)),
    ],
  ),
  child: child,
);
Widget marker(String value, Color color) => Container(
  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
  decoration: BoxDecoration(
    color: color.withValues(alpha: .10),
    borderRadius: BorderRadius.circular(9),
  ),
  child: txt(value, 12, bold, color),
);
Widget retry(Object error, VoidCallback action) => Center(
  child: Padding(
    padding: const EdgeInsets.all(24),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.cloud_off_rounded, size: 40, color: grey),
        gap(12),
        Text('$error', textAlign: TextAlign.center),
        gap(14),
        FilledButton(onPressed: action, child: const Text('Coba lagi')),
      ],
    ),
  ),
);
void toast(BuildContext context, String message) =>
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 2),
        ),
      );
Future<bool> confirm(
  BuildContext context,
  String title,
  String body,
  String action,
) async =>
    await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(action),
          ),
        ],
      ),
    ) ??
    false;

void main() => runApp(const Piposmart());

class Piposmart extends StatefulWidget {
  const Piposmart({super.key});
  @override
  State<Piposmart> createState() => _PiposmartState();
}

class _PiposmartState extends State<Piposmart> {
  final api = Api();
  final navigator = GlobalKey<NavigatorState>();
  bool signed = false;
  @override
  void initState() {
    super.initState();
    api.onExpired = exit;
  }

  void exit() {
    navigator.currentState?.popUntil((r) => r.isFirst);
    if (mounted) setState(() => signed = false);
  }

  @override
  Widget build(BuildContext context) {
    final theme = ThemeData(
      colorScheme: ColorScheme.fromSeed(
        seedColor: red,
        primary: red,
        surface: white,
      ),
      fontFamily: 'Roboto',
      scaffoldBackgroundColor: paper,
      appBarTheme: const AppBarTheme(
        backgroundColor: red,
        foregroundColor: white,
        centerTitle: false,
        scrolledUnderElevation: 0,
        titleTextStyle: TextStyle(fontSize: 20, fontWeight: bold, color: white),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(48, 48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(fontWeight: bold, fontSize: 15),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: white,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xffdad8df)),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: Color(0xffebe9ef),
        thickness: 1,
      ),
    );
    return MaterialApp(
      navigatorKey: navigator,
      title: 'Piposmart',
      theme: theme,
      debugShowCheckedModeBanner: false,
      locale: const Locale('id', 'ID'),
      supportedLocales: const [Locale('id', 'ID')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      builder: (context, child) => ColoredBox(
        color: const Color(0xffe8e8ed),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: child,
          ),
        ),
      ),
      home: signed
          ? Shell(api, exit)
          : Login(api, () => setState(() => signed = true)),
    );
  }
}
