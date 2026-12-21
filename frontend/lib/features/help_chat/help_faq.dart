const helpSuggestedQuestions = ['Hi', 'How are you?', 'How do I use this app?'];

const helpFallback = 'I’m not trained to answer that yet.';

String _normalize(String text) => text
    .toLowerCase()
    .replaceAll(RegExp(r"['’]"), '')
    .replaceAll(RegExp(r'[!?.,"]'), ' ')
    .trim()
    .replaceAll(RegExp(r'\s+'), ' ');

String answerHelpQuestion(String question) {
  final normalized = _normalize(question);
  return _answers[_aliases[normalized] ?? normalized] ?? helpFallback;
}

const _scanAnswer =
    'Tap Scan without signing in on the welcome screen and point your camera at the product’s QR code. You can also enter the code using Text Code.';

final _answers = {
  for (final entry in helpFaq.entries) _normalize(entry.key): entry.value,
};

const _aliases = {
  'hello': 'hi',
  'hey': 'hi',
  'good evening': 'good morning',
  'who are you': 'whats your name',
  'how are u': 'how are you',
  'how to use this app': 'how do i use this app to scan a product',
  'how do i use this app': 'how do i use this app to scan a product',
  'how to use truescan': 'how do i use this app to scan a product',
  'how do i use truescan': 'how do i use this app to scan a product',
  'what is truescanner': 'what is truescan',
  'what is true scan': 'what is truescan',
  'why truescan': 'why should i use truescan',
  'why truescanner': 'why should i use truescan',
  'scan qr': 'how do i use this app to scan a product',
  'how do i scan a qr code': 'how do i use this app to scan a product',
  'forgot password': 'how do i reset my password',
};

const helpFaq = <String, String>{
  'Hi!': 'Hi! How can I help?',
  'How are you?': 'I’m doing well. How can I help with TrueScan?',
  'Good morning!': 'Hello! What would you like to know about TrueScan?',
  'What’s your name?': 'I’m TrueScan Help.',
  'What can you help me with?': 'I can help with accounts, QR scanning, verification results, and retailer inventory.',
  'What kind of questions can I ask you?': 'Try “How do I use this app?”, “What does Not Registered mean?”, or “How do I add a product to my inventory?”',
  'Can you show me how to get started?': 'Choose Customer or Shop Owner / Retailer on the welcome screen, then sign in or create your account.',
  'How do I close this chat?': 'Tap the X in the top-right corner of the chat.',

  'What is TrueScan?': 'TrueScan checks product codes against a registry and helps retailers manage stock and expiry dates.',
  'Why should I use TrueScan?': 'You can check a product’s registry entry before buying or stocking it and track expiry dates for shop inventory.',
  'Who is TrueScan for?': 'Customers can check products. Shop owners can also manage inventory and track expiry dates.',
  'How does TrueScan help customers?': 'Scan a QR code or enter its product code to see the registry result and any available details.',
  'How does TrueScan help shop owners?': 'Shop owners can verify product codes and use Shop Tools to add stock and view expiry alerts.',
  'What is the difference between a customer and a retailer account?': 'Customer accounts focus on product verification. Retailer accounts also have Shop Tools and inventory.',
  'What does TrueScan check when I scan a product?': 'It looks up the code in the TrueScan registry and displays the record’s verification status.',
  'What product details can I see after a scan?': 'Depending on the record, you can see the name, brand, batch, manufacturing and expiry dates, and additional details.',
  'Does a registry match prove the physical product is genuine?': 'A match confirms the code has a registry entry. Physical authenticity requires independent checks.',
  'Can I use TrueScan to check a product before buying it?': 'Yes. Scan the pack or enter its product code to see its registry result.',

  'How do I create a customer account?': 'Choose Customer on the welcome screen and tap Sign Up as Customer. Complete the form and follow any email confirmation instructions.',
  'How do I register as a shop owner?': 'Choose Shop Owner / Retailer on the welcome screen and tap Sign Up. Fill in your account and shop details.',
  'How do I sign in?': 'Tap Sign In on the welcome screen and enter your registered email and password.',
  'Do I need an account to scan a product?':
      'You can scan as a guest from the welcome screen. Sign in to access account features such as Shop Tools.',
  'Why do I need to confirm my email?': 'Email confirmation verifies that you can access the address you used to register.',
  'What if I don’t receive the confirmation email?': 'Check your spam folder and email spelling. Use Resend confirmation email when it appears on the sign-in screen.',
  'How do I reset my password?': 'Enter your email on the sign-in screen and tap Forgot password. Follow the instructions in the email.',
  'How do I sign out?': 'Tap Sign Out on the customer screen or open Profile in the retailer workspace to sign out.',

  'How do I use this app to scan a product?': _scanAnswer,
  'Where is the QR scanner?': 'On the customer verification screen, tap QR Code Scan. In the retailer workspace, open the Scan tab and choose QR Code.',
  'How do I allow camera access?': 'Tap Allow when Android asks. If you already denied access, open Settings, find TrueScan under Apps, and allow Camera in Permissions.',
  'What should I do if the camera won’t open?': 'Check TrueScan’s camera permission, close other apps using the camera, and open the scanner again. Text Code is also available.',
  'What should I do if the scanner can’t read the QR code?': 'Hold the phone steady, keep the whole QR code in view, and reduce glare. You can enter the printed code using Text Code.',
  'Can I verify a product without using the camera?':
      'Yes. Choose Text Code, enter the product code, and tap Verify.',
  'Where do I enter a product code manually?':
      'Open the verification screen and select Text Code.',
  'Can I scan the same QR code more than once?': 'Yes. You can scan the same code again to request its current registry result.',
  'Do I need internet to verify a product?': 'Yes. Verification needs an internet connection to look up the code in the live registry.',
  'What should I do if a verification request fails?': 'Check your internet connection and try again. Confirm the code on the result card matches the product you just checked.',
  'What does “Verified Authentic” mean?': 'The scanned code matches a registry entry marked genuine. A code match alone cannot confirm the physical pack.',
  'What does “Not Registered” mean?': 'TrueScan found no matching registry entry for that code. Double-check the code and try again.',
  'What does “Counterfeit Alert” mean?': 'The TrueScan registry flags that code. Check the product with the seller or manufacturer before buying or stocking it.',
  'What does “Demo Registry Match” mean?': 'The code matches a demo product in TrueScan. The accompanying details are for demonstration.',
  'Where can I get the demo QR codes?':
      'Use the TrueScan Demo QR Codes PDF supplied with the demo.',
  'Can I scan a demo QR code from another screen?': 'Yes. Open the QR PDF on another device or print it, then point the TrueScan camera at the code.',

  'Where do I find Shop Tools?': 'Sign in as a retailer and tap Others in the bottom navigation to open Shop Tools.',
  'How do I add a product to my inventory?': 'In Shop Tools, tap Add product, enter the stock details, and tap Save Product.',
  'How do I enter a product’s expiry date?': 'In Add product, enter the expiry date as YYYY-MM-DD. You can leave the field blank if you don’t know the date.',
  'How do I check how many days are left before expiry?': 'Open digital stock in Shop Tools and look for the expiry countdown under the product.',
  'What does “Expires today” mean?': 'The product’s expiry date is today.',
  'When does a product count as “Expiring soon”?': 'TrueScan counts products expiring today or within the next seven calendar days as expiring soon.',
  'What does “Expiry unknown” mean?':
      'The inventory item has no expiry date that TrueScan can read.',
  'How do I refresh my inventory and expiry countdown?': 'Close the inventory list, pull down on Shop Tools to refresh, then reopen digital stock.',
};
