import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:leave_application/screens/login_screen.dart';

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final formKey = GlobalKey<FormState>();

  bool _obscurePassword = true;
  bool loading = false;

  final nameController = TextEditingController();
  final phoneController = TextEditingController();
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  final departmentController = TextEditingController();
  final roleController = TextEditingController();

  final Color primaryColor = const Color(0xFF102A56);
  final Color secondaryColor = const Color(0xFF173867);

  final Color backgroundColor = const Color(0xFFF4F6FA);

  List<String> selectedWeeklyOff = [];

  final List<String> weekDays = [
    "Monday",
    "Tuesday",
    "Wednesday",
    "Thursday",
    "Friday",
    "Saturday",
    "Sunday",
  ];

  List<Map<String, dynamic>> leaveTypes = [
    {"type": "Cl", "days": 0},
    {"type": "Sl", "days": 0},
    {"type": "coffCl", "days": 0},
  ];

  @override
  void initState() {
    super.initState();

    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);

    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        systemNavigationBarColor: Color(0xFFF4F6FA),
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
    );
  }

  @override
  void dispose() {
    nameController.dispose();
    phoneController.dispose();
    emailController.dispose();
    passwordController.dispose();
    departmentController.dispose();
    roleController.dispose();
    super.dispose();
  }

  bool isValidEmail(String email) {
    return RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(email);
  }

  bool isValidPassword(String password) {
    return RegExp(r'^(?=.*[A-Za-z])(?=.*\d).{8,}$').hasMatch(password);
  }

  void addLeaveType() {
    setState(() {
      leaveTypes.add({"type": "", "days": 0});
    });
  }

  void removeLeaveType(int index) {
    setState(() {
      leaveTypes.removeAt(index);
    });
  }

  Future<void> signup() async {
    if (!formKey.currentState!.validate()) return;

    setState(() => loading = true);

    try {
      final userCredential = await FirebaseAuth.instance
          .createUserWithEmailAndPassword(
            email: emailController.text.trim(),
            password: passwordController.text.trim(),
          );

      final uid = userCredential.user!.uid;

      final Map<String, dynamic> leaveData = {};

      for (final leave in leaveTypes) {
        final type = leave["type"]?.toString().trim() ?? "";
        final days = leave["days"] ?? 0;

        if (type.isNotEmpty) {
          leaveData[type] = days;
        }
      }

      await FirebaseFirestore.instance
          .collection('toatl_leave')
          .doc(uid)
          .set(leaveData);

      String? token;

      try {
        token = await FirebaseMessaging.instance.getToken();
      } catch (e) {
        debugPrint("FCM token error: $e");
      }

      await FirebaseFirestore.instance.collection('users').doc(uid).set({
        "name": nameController.text.trim(),
        "phone": phoneController.text.trim(),
        "email": emailController.text.trim(),
        "department": departmentController.text.trim(),
        "role": roleController.text.trim(),
        "weeklyOff": selectedWeeklyOff,
        "fcmToken": token,
        "createdAt": Timestamp.now(),
      });

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            "Account Created Successfully",
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
          ),
          backgroundColor: Colors.green,
          behavior: SnackBarBehavior.floating,
        ),
      );

      Navigator.pop(context);
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.message ?? "Registration failed"),
          backgroundColor: Colors.redAccent,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString(), style: const TextStyle(fontSize: 12)),
          backgroundColor: Colors.redAccent,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => loading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            // Header
            _buildHeader(),

            // Form Content
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.fromLTRB(16, 10, 10, 25),
                child: Form(
                  key: formKey,
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFFE7EAF0)),
                      boxShadow: [
                        BoxShadow(
                          color: primaryColor.withOpacity(0.045),
                          blurRadius: 15,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Personal Information
                        _sectionTitle(
                          "Personal Information",
                          Icons.person_outline_rounded,
                        ),

                        const SizedBox(height: 15),

                        _label("Full Name"),
                        const SizedBox(height: 6),

                        _input(
                          controller: nameController,
                          hint: "Enter your full name",
                          icon: Icons.person_outline_rounded,
                          validator: (v) {
                            if (v == null || v.trim().isEmpty) {
                              return "Name is required";
                            }
                            return null;
                          },
                        ),

                        const SizedBox(height: 12),

                        _label("Phone Number"),
                        const SizedBox(height: 6),

                        _input(
                          controller: phoneController,
                          hint: "Enter 10 digit phone number",
                          icon: Icons.phone_outlined,
                          keyboard: TextInputType.phone,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                            LengthLimitingTextInputFormatter(10),
                          ],
                          validator: (v) {
                            if (v == null || v.isEmpty) {
                              return "Phone number is required";
                            }

                            if (!RegExp(r'^[0-9]{10}$').hasMatch(v)) {
                              return "Enter valid 10 digit number";
                            }

                            return null;
                          },
                        ),

                        const SizedBox(height: 12),

                        _label("Email Address"),
                        const SizedBox(height: 6),

                        _input(
                          controller: emailController,
                          hint: "Enter your email",
                          icon: Icons.email_outlined,
                          keyboard: TextInputType.emailAddress,
                          validator: (v) {
                            if (v == null || v.isEmpty) {
                              return "Email is required";
                            }

                            if (!isValidEmail(v.trim())) {
                              return "Enter valid email address";
                            }

                            return null;
                          },
                        ),

                        const SizedBox(height: 12),

                        _label("Password"),
                        const SizedBox(height: 6),

                        _input(
                          controller: passwordController,
                          hint: "Minimum 8 characters",
                          icon: Icons.lock_outline_rounded,
                          obscure: _obscurePassword,
                          suffix: IconButton(
                            onPressed: () {
                              setState(() {
                                _obscurePassword = !_obscurePassword;
                              });
                            },
                            icon: Icon(
                              _obscurePassword
                                  ? Icons.visibility_off_outlined
                                  : Icons.visibility_outlined,
                              size: 17,
                              color: const Color(0xFF65748B),
                            ),
                          ),
                          validator: (v) {
                            if (v == null || v.isEmpty) {
                              return "Password is required";
                            }

                            if (!isValidPassword(v)) {
                              return "Minimum 8 characters with letters & numbers";
                            }

                            return null;
                          },
                        ),

                        const SizedBox(height: 22),

                        _divider(),

                        const SizedBox(height: 18),

                        // Work Information
                        _sectionTitle(
                          "Work Information",
                          Icons.work_outline_rounded,
                        ),

                        const SizedBox(height: 15),

                        _label("Department"),
                        const SizedBox(height: 6),

                        _dropdown(
                          hint: "Select department",
                          icon: Icons.apartment_rounded,
                          value: departmentController.text.isEmpty
                              ? null
                              : departmentController.text,
                          items: const [
                            "HR / Admin",
                            "IT",
                            "Digital Marketing",
                            "Graphic Designer",
                            "Berwick Hospital",
                            "IELTS",
                            "Accounts",
                            "Sales",
                          ],
                          onChanged: (v) {
                            setState(() {
                              departmentController.text = v ?? "";
                            });
                          },
                        ),

                        const SizedBox(height: 12),

                        _label("Role"),
                        const SizedBox(height: 6),

                        _dropdown(
                          hint: "Select role",
                          icon: Icons.badge_outlined,
                          value: roleController.text.isEmpty
                              ? null
                              : roleController.text,
                          items: const ["Admin", "Employee", "Manager"],
                          onChanged: (v) {
                            setState(() {
                              roleController.text = v ?? "";
                            });
                          },
                        ),

                        const SizedBox(height: 22),

                        _divider(),

                        const SizedBox(height: 18),

                        // Weekly Off
                        Row(
                          children: [
                            Expanded(
                              child: _sectionTitle(
                                "Weekly Off",
                                Icons.calendar_month_rounded,
                              ),
                            ),
                            Text(
                              "${selectedWeeklyOff.length} selected",
                              style: const TextStyle(
                                fontSize: 10,
                                color: Color(0xFF8993A4),
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 11),

                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          children: weekDays.map((day) {
                            final selected = selectedWeeklyOff.contains(day);

                            return FilterChip(
                              label: Text(day),
                              selected: selected,
                              showCheckmark: true,
                              visualDensity: VisualDensity.compact,
                              materialTapTargetSize:
                                  MaterialTapTargetSize.shrinkWrap,
                              selectedColor: const Color(0xFFE6ECF5),
                              checkmarkColor: primaryColor,
                              backgroundColor: const Color(0xFFF7F8FB),
                              side: BorderSide(
                                color: selected
                                    ? primaryColor
                                    : const Color(0xFFE1E5ED),
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                              labelStyle: TextStyle(
                                fontSize: 10.5,
                                color: selected
                                    ? primaryColor
                                    : const Color(0xFF65748B),
                                fontWeight: selected
                                    ? FontWeight.w600
                                    : FontWeight.w500,
                              ),
                              onSelected: (value) {
                                setState(() {
                                  if (value) {
                                    selectedWeeklyOff.add(day);
                                  } else {
                                    selectedWeeklyOff.remove(day);
                                  }
                                });
                              },
                            );
                          }).toList(),
                        ),

                        const SizedBox(height: 22),

                        _divider(),

                        const SizedBox(height: 18),

                        // Leave Allocation
                        Row(
                          children: [
                            Expanded(
                              child: _sectionTitle(
                                "Leave Allocation",
                                Icons.event_available_outlined,
                              ),
                            ),
                            InkWell(
                              onTap: addLeaveType,
                              borderRadius: BorderRadius.circular(8),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 7,
                                  vertical: 5,
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.add_circle_outline,
                                      color: primaryColor,
                                      size: 16,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      "Add",
                                      style: TextStyle(
                                        color: primaryColor,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 12),

                        ...leaveTypes.asMap().entries.map((entry) {
                          final index = entry.key;
                          final leave = entry.value;

                          return _leaveAllocationItem(
                            index: index,
                            leave: leave,
                          );
                        }),

                        const SizedBox(height: 15),

                        // Submit Button
                        _createAccountButton(),

                        const SizedBox(height: 16),

                        // Login Link
                        Center(
                          child: GestureDetector(
                            onTap: () {
                              Navigator.pushReplacement(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const LoginScreen(),
                                ),
                              );
                            },
                            child: RichText(
                              text: const TextSpan(
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: Color(0xFF8993A4),
                                ),
                                children: [
                                  TextSpan(text: "Already have an account? "),
                                  TextSpan(
                                    text: "Login",
                                    style: TextStyle(
                                      color: Color(0xFF102A56),
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Header
  Widget _buildHeader() {
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF102A56), Color(0xFF173867)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(15),
          bottomRight: Radius.circular(15),
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 16, 17),
          child: Row(
            children: [
              IconButton(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(
                  Icons.arrow_back_ios,
                  color: Colors.white,
                  size: 20,
                ),
              ),
              const SizedBox(width: 5),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Create Account",
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                    SizedBox(height: 3),
                    Text(
                      "Register a new employee",
                      style: TextStyle(fontSize: 11, color: Colors.white70),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Section Heading
  Widget _sectionTitle(String title, IconData icon) {
    return Row(
      children: [
        Icon(icon, size: 16, color: primaryColor),
        const SizedBox(width: 7),
        Text(
          title,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: Color(0xFF102A56),
          ),
        ),
      ],
    );
  }

  // Field Label
  Widget _label(String text) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w600,
        color: Color(0xFF35445B),
      ),
    );
  }

  // Divider
  Widget _divider() {
    return Container(height: 1, color: const Color(0xFFF0F1F5));
  }

  // Text Field
  Widget _input({
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    TextInputType? keyboard,
    List<TextInputFormatter>? inputFormatters,
    bool obscure = false,
    Widget? suffix,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboard,
      inputFormatters: inputFormatters,
      obscureText: obscure,
      validator: validator,
      style: const TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w500,
        color: Color(0xFF202B3C),
      ),
      decoration: _decoration(hint: hint, icon: icon, suffix: suffix),
    );
  }

  // Dropdown
  Widget _dropdown({
    required String hint,
    required IconData icon,
    required List<String> items,
    required String? value,
    required ValueChanged<String?> onChanged,
  }) {
    return DropdownButtonFormField<String>(
      initialValue: value,
      isExpanded: true,
      icon: const Icon(
        Icons.keyboard_arrow_down_rounded,
        size: 19,
        color: Color(0xFF65748B),
      ),
      style: const TextStyle(fontSize: 12, color: Color(0xFF202B3C)),
      decoration: _decoration(hint: hint, icon: icon),
      items: items.map((item) {
        return DropdownMenuItem(
          value: item,
          child: Text(item, style: const TextStyle(fontSize: 12)),
        );
      }).toList(),
      validator: (value) => value == null ? "Please select an option" : null,
      onChanged: onChanged,
    );
  }

  // Input Decoration
  InputDecoration _decoration({
    required String hint,
    required IconData icon,
    Widget? suffix,
  }) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(fontSize: 11.5, color: Color(0xFF9AA3B2)),
      prefixIcon: Icon(icon, size: 17, color: const Color(0xFF65748B)),
      prefixIconConstraints: const BoxConstraints(minWidth: 42, minHeight: 40),
      suffixIcon: suffix,
      suffixIconConstraints: const BoxConstraints(minWidth: 40, minHeight: 40),
      filled: true,
      fillColor: const Color(0xFFF7F8FB),
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(9),
        borderSide: const BorderSide(color: Color(0xFFE1E5ED)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(9),
        borderSide: const BorderSide(color: Color(0xFFE1E5ED)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(9),
        borderSide: const BorderSide(color: Color(0xFF173867), width: 1.2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(9),
        borderSide: const BorderSide(color: Colors.redAccent),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(9),
        borderSide: const BorderSide(color: Colors.redAccent, width: 1.2),
      ),
      errorStyle: const TextStyle(fontSize: 10, color: Colors.redAccent),
    );
  }

  // Leave Allocation Item
  Widget _leaveAllocationItem({
    required int index,
    required Map<String, dynamic> leave,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 9),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFFF7F8FB),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFE7EAF0)),
      ),
      child: Row(
        children: [
          Expanded(
            flex: 3,
            child: TextFormField(
              key: ValueKey("leave_type_$index"),
              initialValue: leave["type"]?.toString() ?? "",
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: Color(0xFF202B3C),
              ),
              decoration: const InputDecoration(
                hintText: "Leave type",
                hintStyle: TextStyle(fontSize: 11, color: Color(0xFF9AA3B2)),
                isDense: true,
                border: InputBorder.none,
                contentPadding: EdgeInsets.symmetric(vertical: 8),
              ),
              onChanged: (value) {
                leaveTypes[index]["type"] = value.trim();
              },
            ),
          ),

          const SizedBox(width: 10),

          Expanded(
            flex: 2,
            child: TextFormField(
              key: ValueKey("leave_days_$index"),
              initialValue: leave["days"].toString(),
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
              decoration: InputDecoration(
                hintText: "Days",
                hintStyle: const TextStyle(
                  fontSize: 11,
                  color: Color(0xFF9AA3B2),
                ),
                isDense: true,
                filled: true,
                fillColor: Colors.white,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 9,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(7),
                  borderSide: const BorderSide(color: Color(0xFFE1E5ED)),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(7),
                  borderSide: const BorderSide(color: Color(0xFFE1E5ED)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(7),
                  borderSide: BorderSide(color: primaryColor),
                ),
              ),
              onChanged: (value) {
                leaveTypes[index]["days"] = int.tryParse(value) ?? 0;
              },
            ),
          ),

          if (leaveTypes.length > 1)
            IconButton(
              onPressed: () => removeLeaveType(index),
              visualDensity: VisualDensity.compact,
              constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
              padding: EdgeInsets.zero,
              icon: const Icon(
                Icons.delete_outline_rounded,
                color: Colors.redAccent,
                size: 18,
              ),
            ),
        ],
      ),
    );
  }

  // Create Account Button
  Widget _createAccountButton() {
    return SizedBox(
      width: double.infinity,
      height: 45,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF102A56), Color(0xFF173867)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(9),
          boxShadow: [
            BoxShadow(
              color: primaryColor.withOpacity(0.18),
              blurRadius: 9,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: ElevatedButton(
          onPressed: loading ? null : signup,
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.transparent,
            disabledBackgroundColor: Colors.transparent,
            foregroundColor: Colors.white,
            shadowColor: Colors.transparent,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(9),
            ),
          ),
          child: loading
              ? const SizedBox(
                  height: 18,
                  width: 18,
                  child: CircularProgressIndicator(
                    color: Colors.white,
                    strokeWidth: 2,
                  ),
                )
              : const Text(
                  "Create Account",
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                ),
        ),
      ),
    );
  }
}
