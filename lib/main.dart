import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

const navy = Color(0xFF0A2458);
const gold = Color(0xFFD6A843);
const bg = Color(0xFFF4F6FA);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Firebase.initializeApp();
    runApp(const StockProApp());
  } catch (e) {
    runApp(StartupErrorApp(error: e.toString()));
  }
}

class StockProApp extends StatelessWidget {
  const StockProApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'StockPro',
    theme: ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(seedColor: navy, primary: navy, secondary: gold),
      scaffoldBackgroundColor: bg,
      appBarTheme: const AppBarTheme(backgroundColor: navy, foregroundColor: Colors.white),
      inputDecorationTheme: const InputDecorationTheme(border: OutlineInputBorder()),
    ),
    home: const AuthGate(),
  );
}

class StartupErrorApp extends StatelessWidget {
  final String error;
  const StartupErrorApp({super.key, required this.error});
  @override
  Widget build(BuildContext context) => MaterialApp(home: Scaffold(
    body: Center(child: Padding(padding: const EdgeInsets.all(24),
      child: Text('تعذر تشغيل Firebase:\n$error', textAlign: TextAlign.center)))));
}

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});
  @override
  Widget build(BuildContext context) => StreamBuilder<User?>(
    stream: FirebaseAuth.instance.authStateChanges(),
    builder: (context, snap) {
      if (snap.connectionState == ConnectionState.waiting) {
        return const Scaffold(body: Center(child: CircularProgressIndicator()));
      }
      return snap.hasData ? const HomePage() : const LoginPage();
    });
}

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});
  @override
  State<LoginPage> createState() => _LoginPageState();
}
class _LoginPageState extends State<LoginPage> {
  final email = TextEditingController();
  final password = TextEditingController();
  bool register = false, loading = false, obscure = true;
  String error = '';

  Future<void> submit() async {
    final e = email.text.trim(), p = password.text.trim();
    if (e.isEmpty || p.isEmpty) { setState(() => error = 'أدخل البريد الإلكتروني وكلمة المرور'); return; }
    if (p.length < 6) { setState(() => error = 'كلمة المرور يجب أن تكون 6 أحرف على الأقل'); return; }
    setState(() { loading = true; error = ''; });
    try {
      if (register) {
        await FirebaseAuth.instance.createUserWithEmailAndPassword(email: e, password: p);
      } else {
        await FirebaseAuth.instance.signInWithEmailAndPassword(email: e, password: p);
      }
    } on FirebaseAuthException catch (x) {
      setState(() => error = switch (x.code) {
        'email-already-in-use' => 'هذا البريد مسجل مسبقاً',
        'invalid-email' => 'البريد الإلكتروني غير صحيح',
        'weak-password' => 'كلمة المرور ضعيفة',
        'user-not-found' || 'wrong-password' || 'invalid-credential' => 'البريد أو كلمة المرور غير صحيحة',
        'network-request-failed' => 'تحقق من اتصال الإنترنت',
        _ => 'تعذر إتمام العملية: ${x.code}'
      });
    } catch (_) { setState(() => error = 'حدث خطأ، حاول مرة أخرى'); }
    finally { if (mounted) setState(() => loading = false); }
  }
  @override
  void dispose() { email.dispose(); password.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(child: Center(child: SingleChildScrollView(
      padding: const EdgeInsets.all(24), child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420), child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const Icon(Icons.shopping_cart_rounded, size: 76, color: navy),
            const SizedBox(height: 8),
            const Text('StockPro', textAlign: TextAlign.center,
              style: TextStyle(fontSize: 30, fontWeight: FontWeight.bold, color: navy)),
            const Text('إدارة محلك بذكاء', textAlign: TextAlign.center,
              style: TextStyle(color: Colors.black54)),
            const SizedBox(height: 28),
            TextField(controller: email, keyboardType: TextInputType.emailAddress,
              textDirection: TextDirection.ltr,
              decoration: const InputDecoration(labelText: 'البريد الإلكتروني', prefixIcon: Icon(Icons.email_outlined))),
            const SizedBox(height: 14),
            TextField(controller: password, obscureText: obscure,
              decoration: InputDecoration(labelText: 'كلمة المرور', prefixIcon: const Icon(Icons.lock_outline),
                suffixIcon: IconButton(onPressed: () => setState(() => obscure = !obscure),
                  icon: Icon(obscure ? Icons.visibility : Icons.visibility_off)))),
            const SizedBox(height: 12),
            if (error.isNotEmpty) Text(error, textAlign: TextAlign.center, style: const TextStyle(color: Colors.red)),
            const SizedBox(height: 8),
            SizedBox(height: 50, child: FilledButton(
              onPressed: loading ? null : submit,
              child: loading ? const CircularProgressIndicator() : Text(register ? 'إنشاء حساب' : 'تسجيل الدخول'))),
            TextButton(onPressed: loading ? null : () => setState(() { register = !register; error = ''; }),
              child: Text(register ? 'لديك حساب؟ تسجيل الدخول' : 'ليس لديك حساب؟ إنشاء حساب جديد')),
          ]))))));
}

class HomePage extends StatelessWidget {
  const HomePage({super.key});
  CollectionReference<Map<String, dynamic>> get products {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    return FirebaseFirestore.instance.collection('users').doc(uid).collection('products');
  }
  int number(dynamic v) => v is num ? v.toInt() : int.tryParse('$v') ?? 0;
  double amount(dynamic v) => v is num ? v.toDouble() : double.tryParse('$v') ?? 0;

  Future<void> productDialog(BuildContext context, {DocumentSnapshot<Map<String,dynamic>>? doc}) async {
    final d = doc?.data() ?? {};
    final name = TextEditingController(text: d['name'] ?? '');
    final sku = TextEditingController(text: d['sku'] ?? '');
    final qty = TextEditingController(text: '${d['quantity'] ?? ''}');
    final buy = TextEditingController(text: '${d['purchasePrice'] ?? ''}');
    final sell = TextEditingController(text: '${d['salePrice'] ?? ''}');
    String? validation;
    await showDialog(context: context, builder: (ctx) => StatefulBuilder(builder: (ctx, refresh) =>
      AlertDialog(title: Text(doc == null ? 'إضافة منتج' : 'تعديل المنتج'),
        content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: name, decoration: const InputDecoration(labelText: 'اسم المنتج')),
          const SizedBox(height: 10),
          TextField(controller: sku, decoration: const InputDecoration(labelText: 'رمز المنتج (اختياري)')),
          const SizedBox(height: 10),
          TextField(controller: qty, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'الكمية')),
          const SizedBox(height: 10),
          TextField(controller: buy, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'سعر الشراء (خاص بك)')),
          const SizedBox(height: 10),
          TextField(controller: sell, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'سعر البيع')),
          if (validation != null) Text(validation!, style: const TextStyle(color: Colors.red)),
        ])),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
          FilledButton(onPressed: () async {
            final q = int.tryParse(qty.text.trim());
            final b = double.tryParse(buy.text.trim());
            final s = double.tryParse(sell.text.trim());
            if (name.text.trim().isEmpty || q == null || q < 0 || b == null || b < 0 || s == null || s < 0) {
              refresh(() => validation = 'تحقق من الاسم والكمية والأسعار'); return;
            }
            final data = <String, dynamic>{
              'name': name.text.trim(), 'sku': sku.text.trim(), 'quantity': q,
              'purchasePrice': b, 'salePrice': s, 'updatedAt': FieldValue.serverTimestamp(),
            };
            if (doc == null) data['createdAt'] = FieldValue.serverTimestamp();
            await products.doc(doc?.id).set(data, SetOptions(merge: true));
            if (ctx.mounted) Navigator.pop(ctx);
          }, child: const Text('حفظ')),
        ])));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('StockPro'), actions: [
      IconButton(tooltip: 'تسجيل الخروج', onPressed: () => FirebaseAuth.instance.signOut(), icon: const Icon(Icons.logout))
    ]),
    floatingActionButton: FloatingActionButton.extended(
      backgroundColor: gold, foregroundColor: navy,
      onPressed: () => productDialog(context), icon: const Icon(Icons.add), label: const Text('إضافة منتج')),
    body: StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(
      stream: products.orderBy('createdAt', descending: true).snapshots(),
      builder: (context, snap) {
        if (snap.hasError) return Center(child: Padding(padding: const EdgeInsets.all(24),
          child: Text('تعذر تحميل المنتجات.\nتأكد من نشر قواعد Firestore المرفقة.\n${snap.error}', textAlign: TextAlign.center)));
        if (!snap.hasData) return const Center(child: CircularProgressIndicator());
        final docs = snap.data!.docs;
        final totalQty = docs.fold<int>(0, (a, d) => a + number(d.data()['quantity']));
        final cost = docs.fold<double>(0, (a, d) => a + number(d.data()['quantity']) * amount(d.data()['purchasePrice']));
        final retail = docs.fold<double>(0, (a, d) => a + number(d.data()['quantity']) * amount(d.data()['salePrice']));
        return ListView(padding: const EdgeInsets.fromLTRB(16, 18, 16, 90), children: [
          const Text('لوحة التحكم', style: TextStyle(fontSize: 23, fontWeight: FontWeight.bold, color: navy)),
          const SizedBox(height: 14),
          GridView.count(shrinkWrap: true, physics: const NeverScrollableScrollPhysics(), crossAxisCount: 2,
            mainAxisSpacing: 10, crossAxisSpacing: 10, childAspectRatio: 1.55, children: [
              statCard('عدد المنتجات', '${docs.length}', Icons.inventory_2_outlined),
              statCard('إجمالي القطع', '$totalQty', Icons.warehouse_outlined),
              statCard('تكلفة المخزون', money(cost), Icons.account_balance_wallet_outlined),
              statCard('قيمة البيع المتوقعة', money(retail), Icons.trending_up),
            ]),
          const SizedBox(height: 22),
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            const Text('المنتجات', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            Text('${docs.length} منتج', style: const TextStyle(color: Colors.black54)),
          ]),
          const SizedBox(height: 8),
          if (docs.isEmpty) const Card(child: Padding(padding: EdgeInsets.all(24),
            child: Column(children: [Icon(Icons.inventory_2_outlined, size: 48, color: navy),
              SizedBox(height: 8), Text('لا توجد منتجات بعد'), Text('اضغط على «إضافة منتج» لبدء تسجيل مخزونك')]))),
          ...docs.map((doc) {
            final d = doc.data();
            return Card(child: ListTile(
              leading: const CircleAvatar(backgroundColor: Color(0xFFE8EDF7), child: Icon(Icons.inventory_2, color: navy)),
              title: Text('${d['name'] ?? 'منتج بدون اسم'}', style: const TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text('الكمية: ${number(d['quantity'])}  •  البيع: ${money(amount(d['salePrice']))}'
                '${(d['sku'] ?? '').toString().isEmpty ? '' : '\nالرمز: ${d['sku']}'}'),
              isThreeLine: (d['sku'] ?? '').toString().isNotEmpty,
              trailing: PopupMenuButton<String>(onSelected: (v) async {
                if (v == 'edit') { await productDialog(context, doc: doc); }
                if (v == 'delete') {
                  final yes = await showDialog<bool>(context: context, builder: (c) => AlertDialog(
                    title: const Text('حذف المنتج؟'), content: const Text('سيتم حذف هذا المنتج من مخزونك.'),
                    actions: [TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('إلغاء')),
                      FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('حذف'))]));
                  if (yes == true) await products.doc(doc.id).delete();
                }
              }, itemBuilder: (_) => const [
                PopupMenuItem(value: 'edit', child: Text('تعديل')),
                PopupMenuItem(value: 'delete', child: Text('حذف')),
              ]),
            ));
          }),
        ]);
      }),
  );

  Widget statCard(String title, String value, IconData icon) => Card(
    child: Padding(padding: const EdgeInsets.all(14), child: Column(
      crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        Icon(icon, color: gold, size: 25), Text(title, style: const TextStyle(color: Colors.black54, fontSize: 12)),
        FittedBox(fit: BoxFit.scaleDown, child: Text(value, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 19, color: navy))),
      ])));
  String money(double v) => '${v.toStringAsFixed(2)} دج';
}
