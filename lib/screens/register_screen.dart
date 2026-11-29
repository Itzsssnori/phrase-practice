import 'package:material_ui/material_ui.dart';
import '../widgets/auth_portal_view.dart';

/// User registration screen.
class RegisterScreen extends StatelessWidget {
  const RegisterScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const AuthPortalView(initialIsSignUp: true);
  }
}
