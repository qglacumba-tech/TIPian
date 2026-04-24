import 'package:flutter/material.dart';
import 'package:tipian/features/auth/presentation/sign_up_page.dart';

// ==========================================
// 1. DATA (THE CONTENT OF YOUR SCREENS)
// ==========================================
class OnboardingContent {
  String title;
  String description;
  String imagePath;

  OnboardingContent({
    required this.title,
    required this.description,
    required this.imagePath,
  });
}

// 📝 EDIT TEXT AND ICONS HERE:
List<OnboardingContent> contents = [
  OnboardingContent(
    title: 'Connect with T.I.P.ians',
    description:
        'Join your exclusive digital campus. Message your blockmates, meet new friends, and build your network.',
    imagePath: 'assets/onboarding.png',
  ),
  OnboardingContent(
    title: 'Navigate with Ease',
    description:
        'Never get lost. Find your next classroom, the nearest printing shop, or the best fast-food spots right outside the campus.',
    imagePath: 'assets/onboarding1.png',
  ),
  OnboardingContent(
    title: 'Your Digital Freedom Wall',
    description:
        'Stay updated with official school announcements and jump into trending campus discussions. Have your voice heard!',
    imagePath: 'assets/onboarding2.png',
  ),
];

// ==========================================
// 2. THE SCREEN UI & BEHAVIOR
// ==========================================
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  int currentIndex = 0;
  late PageController _controller;

  @override
  void initState() {
    super.initState();
    _controller = PageController(initialPage: 0);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Widget buildDot(int index, BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      height: 10,
      width: currentIndex == index ? 25 : 10,
      margin: const EdgeInsets.only(right: 5),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        color: currentIndex == index ? Color(0xFFFFC50D) : Colors.grey.shade300,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: PageView.builder(
                controller: _controller,
                itemCount: contents.length,
                onPageChanged: (int index) {
                  setState(() {
                    currentIndex = index;
                  });
                },
                itemBuilder: (_, i) {
                  return Padding(
                    padding: const EdgeInsets.all(40.0),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Image.asset(
                          contents[i].imagePath,
                          height: 250,
                          fit: BoxFit.contain,
                        ),
                        const SizedBox(height: 40),
                        Text(
                          contents[i].title,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF000000),
                          ),
                        ),
                        const SizedBox(height: 20),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          child: Text(
                            contents[i].description,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 16,
                              color: Colors.black54,
                              height: 1.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),

            // ==========================================
            // 3. BOTTOM BUTTONS (SKIP, DOTS, NEXT)
            // ==========================================
            Padding(
              padding: const EdgeInsets.all(20.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // SKIP BUTTON
                  TextButton(
                    onPressed: () {
                      // Navigate directly to HomeScreen and remove Onboarding from stack
                      Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const SignUpPage(),
                        ),
                      );
                    },
                    child: const Text(
                      "SKIP",
                      style: TextStyle(color: Colors.grey),
                    ),
                  ),

                  // DOTS INDICATOR
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(
                      contents.length,
                      (index) => buildDot(index, context),
                    ),
                  ),

                  // NEXT / START BUTTON
                  ElevatedButton(
                    onPressed: () {
                      if (currentIndex == contents.length - 1) {
                        // User is on the last page. Navigate to HomeScreen!
                        Navigator.pushReplacement(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const SignUpPage(),
                          ),
                        );
                      } else {
                        // Not on the last page, just animate to the next screen
                        _controller.nextPage(
                          duration: const Duration(milliseconds: 300),
                          curve: Curves.easeInOut,
                        );
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Color(0xFFFFC50D),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                    ),
                    child: Text(
                      currentIndex == contents.length - 1 ? "START" : "NEXT",
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
