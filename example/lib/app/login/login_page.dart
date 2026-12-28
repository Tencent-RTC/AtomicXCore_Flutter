import 'package:flutter/material.dart';

import '../../common/example_theme.dart';
import '../../common/localization/app_localized.dart';
import '../../common/ui/form_body.dart';
import '../../common/ui/form_input.dart';
import '../../common/ui/notice.dart';
import '../../common/ui/page_title.dart';
import '../../common/ui/submit_button.dart';
import '../app_coordinator.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});
  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  AppCoordinator get account => AccountScope.of(context);
  late final input = TextEditingController(text: account.remembered);

  void _submitLogin() {
    if (account.busy) return;
    FocusScope.of(context).unfocus();
    input.text = input.text.trim();
    account.login(input.text);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: PageTitle.heightOf(context),
        backgroundColor: Colors.white,
        title: PageTitle(l.loginTitle),
      ),
      body: FormBody(
        top: 32,
        horizontal: 24,
        spacing: 14,
        children: [
          Text(
            l.loginAppTitle,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 30, fontWeight: FontWeight.bold),
          ),
          Text(
            l.loginSubtitle,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 17, color: secondaryLabel),
          ),
          const SizedBox(height: 8),
          FormInput(
            label: l.loginUserIDLabel,
            hint: l.loginUserIDPlaceholder,
            inputKey: const Key('login.userID'),
            controller: input,
            enabled: !account.busy,
            height: 52,
            identifier: true,
            action: TextInputAction.go,
            onChanged: account.rememberUserId,
            onSubmitted: _submitLogin,
          ),
          Notice(l.loginTestSignatureHint, center: true),

          SubmitButton(
            account.busy ? l.loginSigningIn : l.loginSignIn,
            key: const Key('login.submit'),
            busy: account.busy,
            onSubmit: _submitLogin,
          ),
          if (account.error case final error?)
            Notice(
              error(l),
              key: const Key('login.error'),
              error: true,
              center: true,
            ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    input.dispose();
    super.dispose();
  }
}
