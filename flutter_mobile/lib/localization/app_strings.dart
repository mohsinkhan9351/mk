import "dart:convert";

const Map<String, String> kEnglishLanguageNames = <String, String>{
  "english": "English",
  "hindi": "Hindi",
};

const Map<int, int> _windows1252Overrides = <int, int>{
  0x20AC: 0x80,
  0x201A: 0x82,
  0x0192: 0x83,
  0x201E: 0x84,
  0x2026: 0x85,
  0x2020: 0x86,
  0x2021: 0x87,
  0x02C6: 0x88,
  0x2030: 0x89,
  0x0160: 0x8A,
  0x2039: 0x8B,
  0x0152: 0x8C,
  0x017D: 0x8E,
  0x2018: 0x91,
  0x2019: 0x92,
  0x201C: 0x93,
  0x201D: 0x94,
  0x2022: 0x95,
  0x2013: 0x96,
  0x2014: 0x97,
  0x02DC: 0x98,
  0x2122: 0x99,
  0x0161: 0x9A,
  0x203A: 0x9B,
  0x0153: 0x9C,
  0x017E: 0x9E,
  0x0178: 0x9F,
};

List<int> _windows1252Bytes(String value) {
  final bytes = <int>[];
  for (final rune in value.runes) {
    if (rune <= 0x7F || (rune >= 0xA0 && rune <= 0xFF)) {
      bytes.add(rune);
      continue;
    }
    final override = _windows1252Overrides[rune];
    if (override == null) {
      throw FormatException(
          "Character U+${rune.toRadixString(16)} not in cp1252");
    }
    bytes.add(override);
  }
  return bytes;
}

String _decodeMojibake(String value) {
  var decoded = value;
  for (var i = 0; i < 3; i++) {
    try {
      final next = utf8.decode(_windows1252Bytes(decoded));
      if (next == decoded) break;
      decoded = next;
    } catch (_) {
      break;
    }
  }
  return decoded;
}

Map<String, String> _decodeTranslations(Map<String, String> strings) {
  return strings.map(
    (key, value) => MapEntry<String, String>(key, _decodeMojibake(value)),
  );
}

final Map<String, String> kHindiLanguageNames = _decodeTranslations(
  const <String, String>{
    "english": "अंग्रेज़ी",
    "hindi": "हिंदी",
  },
);

const Map<String, String> kEnglishUiStrings = <String, String>{
  "nav_home": "Home",
  "nav_my_cattle": "My Cattle",
  "nav_alerts": "Alerts",
  "nav_profile": "Profile",
  "label_language": "Language",
  "home_check_cow_health": "Check Cow Health",
  "home_scan_cow": "Scan Cow",
  "home_listen_sound": "Listen to Sound",
  "home_hear_health_report": "Hear Health Report",
  "home_features_title": "Features of PRANA-G",
  "home_feature_ai_title": "AI Health Analysis",
  "home_feature_ai_desc": "Advanced deep learning for early disease detection",
  "home_feature_muzzle_desc": "Unique biometric identification for each animal",
  "home_feature_realtime_title": "Real-time Monitoring",
  "home_feature_realtime_desc": "Continuous health tracking without hardware",
  "home_feature_warning_title": "Early Warning System",
  "home_feature_warning_desc": "48-hour predictive alerts for health issues",
  "label_cattle": "Cattle",
  "label_scans": "Scans",
  "label_alerts": "Alerts",
  "PRANA-G AUTH": "PRANA-G AUTH",
  "NEW ACCOUNT": "NEW ACCOUNT",
  "Continue with Google or your email credentials.":
      "Continue with Google or your email credentials.",
  "Create your account": "Create your account",
  "Join PranagAi with secure cloud sync":
      "Join PranagAi with secure cloud sync",
  "Create account": "Create account",
  "Set up your farmer profile and start syncing your data.":
      "Set up your farmer profile and start syncing your data.",
  "Confirm Password": "Confirm Password",
  "Creating account...": "Creating account...",
  "Email verification may be required depending on Supabase settings.":
      "Email verification may be required depending on Supabase settings.",
  "Already have an account?": "Already have an account?",
  "Don't have an account?": "Don't have an account?",
  "Create one": "Create one",
  "Sign in": "Sign in",
  "Encrypted": "Encrypted",
  "Sign up failed:": "Sign up failed:",
  "Passwords do not match.": "Passwords do not match.",
  "Account created successfully.": "Account created successfully.",
  "Account created. Please verify your email, then sign in.":
      "Account created. Please verify your email, then sign in.",
  "Forgot Password?": "Forgot Password?",
  "Password Help": "Password Help",
  "Reset your password": "Reset your password",
  "Enter your email and we'll send you a password reset link.":
      "Enter your email and we'll send you a password reset link.",
  "Send reset link": "Send reset link",
  "Sending reset link...": "Sending reset link...",
  "Email is required.": "Email is required.",
  "Password reset email sent. Check your inbox.":
      "Password reset email sent. Check your inbox.",
  "Password reset failed:": "Password reset failed:",
  "Sign up with Google": "Sign up with Google",
  "Continue with Google to create your account instantly.":
      "Continue with Google to create your account instantly.",
  "or create with email": "or create with email",
  "Recovery Mode": "Recovery Mode",
  "Create a new password for your account.":
      "Create a new password for your account.",
  "New Password": "New Password",
  "Update password": "Update password",
  "Updating password...": "Updating password...",
  "Password must be at least 6 characters.":
      "Password must be at least 6 characters.",
  "Password updated successfully.": "Password updated successfully.",
  "Continue to App": "Continue to App",
  "Back to sign in": "Back to sign in",
  "Update password failed:": "Update password failed:",
  "Use a strong password you have not used before.":
      "Use a strong password you have not used before.",
};

const Map<String, String> _kHindiCoreStrings = <String, String>{
  "nav_home": "होम",
  "nav_my_cattle": "मेरे पशु",
  "nav_alerts": "अलर्ट",
  "nav_profile": "प्रोफाइल",
  "label_language": "भाषा",
  "home_check_cow_health": "गाय का स्वास्थ्य जांचें",
  "home_scan_cow": "गाय स्कैन करें",
  "home_listen_sound": "आवाज़ सुनें",
  "home_hear_health_report": "हेल्थ रिपोर्ट सुनें",
  "home_features_title": "PRANA-G की विशेषताएं",
  "home_feature_ai_title": "एआई स्वास्थ्य विश्लेषण",
  "home_feature_ai_desc": "बीमारी की शुरुआती पहचान के लिए उन्नत डीप लर्निंग",
  "home_feature_muzzle_desc": "हर पशु के लिए यूनिक बायोमेट्रिक पहचान",
  "home_feature_realtime_title": "रियल-टाइम मॉनिटरिंग",
  "home_feature_realtime_desc": "बिना हार्डवेयर के लगातार स्वास्थ्य ट्रैकिंग",
  "home_feature_warning_title": "अर्ली वार्निंग सिस्टम",
  "home_feature_warning_desc": "स्वास्थ्य समस्याओं के लिए 48 घंटे पहले अलर्ट",
  "label_cattle": "पशु",
  "label_scans": "स्कैन",
  "label_alerts": "अलर्ट",
  "Language": "भाषा",
  "English": "अंग्रेज़ी",
  "Hindi": "हिंदी",
  "Latin": "लैटिन",
  "Devanagari": "देवनागरी",
  "Add": "जोड़ें",
  "Cancel": "रद्द करें",
  "Save": "सेव करें",
  "Update": "अपडेट करें",
  "Remove": "हटाएं",
  "Settings": "सेटिंग्स",
  "Profile": "प्रोफाइल",
  "Alerts": "अलर्ट",
  "Cattle": "पशु",
  "Healthy": "स्वस्थ",
  "Critical": "गंभीर",
  "Attention": "ध्यान दें",
  "Warnings": "चेतावनी",
  "CRITICAL": "गंभीर",
  "WARNING": "चेतावनी",
  "HEALTHY": "स्वस्थ",
  "RED": "लाल",
  "YELLOW": "पीला",
  "GREEN": "हरा",
  "Unknown": "अज्ञात",
  "Unknown status": "अज्ञात स्थिति",
  "Not provided": "उपलब्ध नहीं",
  "Scans": "स्कैन",
  "Scan": "स्कैन",
  "Search": "खोजें",
  "Status": "स्थिति",
  "Name": "नाम",
  "Breed": "नस्ल",
  "Location": "स्थान",
  "Model": "मॉडल",
  "Skin": "त्वचा",
  "Muzzle": "थूथन",
  "Acoustic": "ध्वनि",
  "Acoustic:": "ध्वनि:",
  "Skin:": "त्वचा:",
  "Health:": "स्वास्थ्य:",
  "Risk Score:": "जोखिम स्कोर:",
  "Timestamp": "समय",
  "Timestamp:": "समय:",
  "years": "वर्ष",
  "Age": "आयु",
  "Age (years)": "आयु (वर्ष)",
  "Email": "ईमेल",
  "Password": "पासवर्ड",
  "Phone Number": "फोन नंबर",
  "Full Name": "पूरा नाम",
  "or": "या",
  "Files": "फाइलें",
  "Gallery": "गैलरी",
  "Matched": "मिलान हुआ",
  "Unmatched": "मिलान नहीं हुआ",
  "Skipped": "छोड़ा गया",
  "normal": "सामान्य",
  "food": "खाना",
  "cough": "खांसी",
  "estrus": "हीट",
  "healthy": "स्वस्थ",
  "lumpy": "लम्पी",
  "other_issue": "अन्य समस्या",
  "not_run": "नहीं चलाया गया",
  "muzzle_only": "केवल थूथन",
  "assistant_skin_only": "केवल सहायक त्वचा विश्लेषण",
  "ai_assistant": "एआई सहायक",
  "Just now": "अभी",
};

const Map<String, String> _kHindiAuthProfileSettingsStrings = <String, String>{
  "Welcome to PranagAi": "PranagAi में आपका स्वागत है",
  "Secure login with Supabase": "Supabase के साथ सुरक्षित लॉगिन",
  "Secure Login": "सुरक्षित लॉगिन",
  "Continue with Google": "Google से जारी रखें",
  "Opening Google...": "Google खोला जा रहा है...",
  "Sign in with Email": "ईमेल से साइन इन करें",
  "Signing in...": "साइन इन हो रहा है...",
  "Email and password are required.": "ईमेल और पासवर्ड आवश्यक हैं।",
  "Email login failed:": "ईमेल लॉगिन विफल:",
  "Google login failed:": "Google लॉगिन विफल:",
  "By continuing, you agree to our Terms & Privacy Policy":
      "आगे बढ़कर आप हमारी शर्तों और गोपनीयता नीति से सहमत होते हैं।",
  "If account does not exist, it will be created automatically.":
      "यदि खाता मौजूद नहीं है, तो इसे अपने-आप बनाया जाएगा।",
  "No Hardware": "बिना हार्डवेयर",
  "Supabase": "Supabase",
  "Supabase is not configured. Add SUPABASE_URL and SUPABASE_ANON_KEY via --dart-define-from-file.":
      "Supabase कॉन्फ़िगर नहीं है। --dart-define-from-file के जरिए SUPABASE_URL और SUPABASE_ANON_KEY जोड़ें।",
  "Edit Profile": "प्रोफाइल संपादित करें",
  "Update your information": "अपनी जानकारी अपडेट करें",
  "Save Changes": "बदलाव सेव करें",
  "Saving...": "सेव हो रहा है...",
  "Profile updated successfully.": "प्रोफाइल सफलतापूर्वक अपडेट हुई।",
  "Please fill all fields.": "कृपया सभी फ़ील्ड भरें।",
  "Profile Information": "प्रोफाइल जानकारी",
  "Your profile helps personalize your PRANA-G AI experience. All information is securely stored.":
      "आपकी प्रोफाइल PRANA-G AI अनुभव को व्यक्तिगत बनाती है। सारी जानकारी सुरक्षित रूप से संग्रहीत रहती है।",
  "Contact Information": "संपर्क जानकारी",
  "More Options": "अधिक विकल्प",
  "Device Info": "डिवाइस जानकारी",
  "TinyML status & diagnostics": "TinyML स्थिति और डायग्नोस्टिक्स",
  "Help & Support": "मदद और सपोर्ट",
  "FAQs and contact support": "अक्सर पूछे जाने वाले सवाल और सहायता संपर्क",
  "FAQs & customer care": "अक्सर पूछे जाने वाले सवाल और कस्टमर केयर",
  "Terms & Privacy": "शर्तें और गोपनीयता",
  "Legal information": "कानूनी जानकारी",
  "Logout": "लॉगआउट",
  "Health Scans": "हेल्थ स्कैन",
  "Hardware-less DeepTech livestock health":
      "हार्डवेयर-रहित डीपटेक पशुधन स्वास्थ्य",
  "Dairy Farmer": "डेयरी किसान",
  "Premium Member": "प्रीमियम सदस्य",
  "Supabase User": "Supabase उपयोगकर्ता",
  "Free Plan": "फ्री प्लान",
  "User": "उपयोगकर्ता",
  "Settings": "सेटिंग्स",
  "Customize your experience": "अपने अनुभव को अनुकूलित करें",
  "Language Selection": "भाषा चयन",
  "Language changed to": "भाषा बदलकर की गई",
  "Powered by Bhashini - 22+ dialects": "भाषिणी द्वारा समर्थित - 22+ बोलियां",
  "Edge-Offline Sync": "एज-ऑफलाइन सिंक",
  "TinyML on-device processing": "डिवाइस पर TinyML प्रोसेसिंग",
  "All diagnostics run on your device. Data syncs when online.":
      "सभी जांचें आपके डिवाइस पर चलती हैं। ऑनलाइन होने पर डेटा सिंक होता है।",
  "Using cloud-enhanced AI processing. Internet required.":
      "क्लाउड-सक्षम एआई प्रोसेसिंग उपयोग में है। इंटरनेट आवश्यक है।",
  "Voice Output": "वॉइस आउटपुट",
  "Read diagnostics aloud": "जांच परिणाम आवाज़ में सुनाएं",
  "Early Warning Alerts": "अर्ली वार्निंग अलर्ट",
  "48-hour disease detection": "48 घंटे पहले रोग पहचान",
  "Dark Mode": "डार्क मोड",
  "Dark mode enabled": "डार्क मोड चालू किया गया",
  "Light mode enabled": "लाइट मोड चालू किया गया",
  "Offline mode enabled": "ऑफलाइन मोड चालू किया गया",
  "Online mode enabled": "ऑनलाइन मोड चालू किया गया",
  "Dark theme enabled": "डार्क थीम चालू है",
  "Light theme enabled": "लाइट थीम चालू है",
  "Your Smartphone as a Lab": "आपका स्मार्टफोन ही आपकी लैब",
  "Device Model": "डिवाइस मॉडल",
  "OS Version": "ओएस संस्करण",
  "Processor": "प्रोसेसर",
  "Screen Resolution": "स्क्रीन रिज़ॉल्यूशन",
  "Designed for Everyone": "सभी के लिए डिज़ाइन किया गया",
  "PRANA-G AI is built for zero-literacy users. Every diagnostic can be heard in your preferred language via Bhashini integration.":
      "PRANA-G AI कम साक्षरता वाले उपयोगकर्ताओं के लिए बनाया गया है। हर जांच परिणाम भाषिणी इंटीग्रेशन के जरिए आपकी पसंदीदा भाषा में सुना जा सकता है।",
  "Privacy Policy": "गोपनीयता नीति",
  "Data protection & security": "डेटा सुरक्षा और संरक्षण",
};

const Map<String, String> _kHindiCattleAlertsStrings = <String, String>{
  "My Cattle": "मेरे पशु",
  "Your Cattle": "आपके पशु",
  "Digital Twin Registry": "डिजिटल ट्विन रजिस्ट्री",
  "Total Cattle": "कुल पशु",
  "Quick Actions": "क्विक एक्शन",
  "Health Scan": "हेल्थ स्कैन",
  "Start AI diagnostic camera": "एआई डायग्नोस्टिक कैमरा शुरू करें",
  "Early Alerts": "शुरुआती अलर्ट",
  "48-hour warning system": "48 घंटे की चेतावनी प्रणाली",
  "Search cattle by name, breed, muzzle ID, location":
      "नाम, नस्ल, मज़ल आईडी या स्थान से पशु खोजें",
  "No cattle found": "कोई पशु नहीं मिला",
  "Add Cattle": "पशु जोड़ें",
  "Edit Cattle": "पशु संपादित करें",
  "Edit Cattle Details": "पशु विवरण संपादित करें",
  "Health Score": "हेल्थ स्कोर",
  "Health Score (0-100)": "हेल्थ स्कोर (0-100)",
  "Please fill all text fields.": "कृपया सभी टेक्स्ट फ़ील्ड भरें।",
  "Age should be a positive number.": "आयु एक धनात्मक संख्या होनी चाहिए।",
  "Health score must be between 0 and 100.":
      "हेल्थ स्कोर 0 और 100 के बीच होना चाहिए।",
  "Cattle added successfully.": "पशु सफलतापूर्वक जोड़ा गया।",
  "Cattle updated successfully.": "पशु सफलतापूर्वक अपडेट हुआ।",
  "Remove Cattle": "पशु हटाएं",
  "Are you sure you want to remove": "क्या आप हटाना चाहते हैं",
  "Excellent Health": "उत्कृष्ट स्वास्थ्य",
  "Needs Attention": "ध्यान देने की आवश्यकता",
  "Digital Twin Active": "डिजिटल ट्विन सक्रिय",
  "Twin Inactive": "ट्विन निष्क्रिय",
  "Last scan:": "आखिरी स्कैन:",
  "new alerts": "नए अलर्ट",
  "All Clear!": "सब ठीक है!",
  "No alerts to show": "दिखाने के लिए कोई अलर्ट नहीं है",
  "Action Required": "कार्रवाई आवश्यक",
  "Early Mastitis Detection": "मास्टाइटिस की शुरुआती पहचान",
  "Acoustic AI detected abnormal vocalizations indicating early stage mastitis. Immediate veterinary consultation recommended.":
      "ध्वनि एआई ने असामान्य आवाज़ें पकड़ी हैं जो शुरुआती मास्टाइटिस का संकेत देती हैं। तुरंत पशु-चिकित्सक से सलाह लें।",
  "Decreased Rumination Activity": "जुगाली गतिविधि में कमी",
  "Rumination levels have dropped by 12% over the past 24 hours. Monitor feeding patterns closely.":
      "पिछले 24 घंटों में जुगाली 12% कम हुई है। खाने की आदतों पर नज़र रखें।",
  "Health Scan Due": "हेल्थ स्कैन लंबित",
  "It has been 24 hours since the last comprehensive health scan for this animal.":
      "इस पशु का अंतिम विस्तृत हेल्थ स्कैन हुए 24 घंटे हो चुके हैं।",
  "Fever Detected": "बुखार पाया गया",
  "Thermal analysis shows elevated body temperature of 103.5F. Immediate attention required.":
      "थर्मल विश्लेषण में शरीर का तापमान 103.5F पाया गया है। तुरंत ध्यान देने की आवश्यकता है।",
};

const Map<String, String> _kHindiSupportPrivacyStrings = <String, String>{
  "We're here to help you": "हम आपकी मदद के लिए यहां हैं",
  "Need Immediate Help?": "तुरंत मदद चाहिए?",
  "Our support team is available 24/7": "हमारी सपोर्ट टीम 24/7 उपलब्ध है",
  "Call Us": "हमें कॉल करें",
  "WhatsApp": "व्हाट्सऐप",
  "Email": "ईमेल",
  "Frequently Asked Questions": "अक्सर पूछे जाने वाले सवाल",
  "Learning Resources": "सीखने के संसाधन",
  "Send Feedback": "फीडबैक भेजें",
  "Help us improve PRANA-G AI by sharing your experience and suggestions.":
      "अपना अनुभव और सुझाव साझा करके PRANA-G AI को बेहतर बनाने में मदद करें।",
  "Submit Feedback": "फीडबैक सबमिट करें",
  "User Guide": "यूज़र गाइड",
  "Complete step-by-step manual": "पूरा चरण-दर-चरण मार्गदर्शक",
  "Video Tutorials": "वीडियो ट्यूटोरियल",
  "Learn with visual demonstrations": "दृश्य प्रदर्शन के साथ सीखें",
  "Audio Instructions": "ऑडियो निर्देश",
  "Voice-guided help for all features": "सभी फीचर्स के लिए आवाज़ आधारित सहायता",
  "How does hardware-less detection work?":
      "हार्डवेयर-रहित डिटेक्शन कैसे काम करता है?",
  "Hindi: Hardware-rahit detection kaise kaam karta hai?":
      "हिंदी: हार्डवेयर-रहित डिटेक्शन कैसे काम करता है?",
  "PRANA-G AI uses your smartphone camera and microphone to capture biometric data, analyze gait patterns, and process vocalizations. TinyML models run on-device, eliminating the need for collars or ear tags.":
      "PRANA-G AI आपके स्मार्टफोन के कैमरा और माइक्रोफोन से बायोमेट्रिक डेटा लेता है, चाल के पैटर्न का विश्लेषण करता है और आवाज़ों को प्रोसेस करता है। TinyML मॉडल डिवाइस पर चलते हैं, इसलिए कॉलर या ईयर टैग की जरूरत नहीं होती।",
  "Is internet required for diagnostics?":
      "क्या जांच के लिए इंटरनेट आवश्यक है?",
  "Hindi: Nidan ke liye internet avashyak hai?":
      "हिंदी: निदान के लिए इंटरनेट आवश्यक है?",
  "No. Enable Offline Mode in Settings to use TinyML Edge processing. All AI diagnostics run locally and data syncs when you reconnect.":
      "नहीं। TinyML Edge प्रोसेसिंग उपयोग करने के लिए सेटिंग्स में Offline Mode चालू करें। सभी एआई जांचें लोकल चलती हैं और दोबारा कनेक्ट होने पर डेटा सिंक होता है।",
  "How accurate is the Muzzle-ID recognition?":
      "Muzzle-ID पहचान कितनी सटीक है?",
  "Hindi: Muzzle-ID pehchan kitni sahi hai?":
      "हिंदी: Muzzle-ID पहचान कितनी सटीक है?",
  "Muzzle-ID accuracy is comparable to human fingerprints. Each cow's nose pattern is unique and remains stable throughout its lifetime.":
      "Muzzle-ID की सटीकता इंसानी फिंगरप्रिंट जैसी है। हर गाय की नाक का पैटर्न अलग होता है और जीवन भर स्थिर रहता है।",
  "What diseases can be detected 48 hours early?":
      "कौन सी बीमारियां 48 घंटे पहले पकड़ी जा सकती हैं?",
  "Hindi: Kaun si bimariyan 48 ghante pehle detect hoti hain?":
      "हिंदी: कौन सी बीमारियां 48 घंटे पहले पता चलती हैं?",
  "Mastitis, Ketosis, Lameness, Respiratory infections, and Heat stress. Acoustic AI detects subtle changes before visible symptoms.":
      "मास्टाइटिस, कीटोसिस, लंगड़ापन, श्वसन संक्रमण और हीट स्ट्रेस। Acoustic AI दिखने वाले लक्षणों से पहले सूक्ष्म बदलाव पहचान लेता है।",
  "Does PRANA-G support my language?": "क्या PRANA-G मेरी भाषा सपोर्ट करता है?",
  "Hindi: Kya PRANA-G meri bhasha support karta hai?":
      "हिंदी: क्या PRANA-G मेरी भाषा सपोर्ट करता है?",
  "Yes. Via Bhashini integration, we support 22+ Indian languages. All diagnostics can be heard via voice output.":
      "हाँ। भाषिणी इंटीग्रेशन के जरिए हम 22+ भारतीय भाषाओं को सपोर्ट करते हैं। सभी जांच परिणाम वॉइस आउटपुट से सुने जा सकते हैं।",
  "Your data, your control": "आपका डेटा, आपका नियंत्रण",
  "Privacy-First Design": "गोपनीयता-प्रथम डिज़ाइन",
  "PRANA-G AI is built with privacy at its core. As a hardware-less solution, we minimize data collection and maximize user control.":
      "PRANA-G AI को गोपनीयता को केंद्र में रखकर बनाया गया है। हार्डवेयर-रहित समाधान होने के कारण यह डेटा संग्रह को कम और उपयोगकर्ता नियंत्रण को अधिक रखता है।",
  "Data Encryption": "डेटा एन्क्रिप्शन",
  "All cattle health data is encrypted end-to-end using industry-standard AES-256 encryption. Your biometric muzzle-ID data is never stored in plain text.":
      "सभी पशु स्वास्थ्य डेटा को उद्योग-मानक AES-256 एन्क्रिप्शन से एंड-टू-एंड सुरक्षित किया जाता है। आपका बायोमेट्रिक muzzle-ID डेटा कभी भी साधारण टेक्स्ट में स्टोर नहीं होता।",
  "Data Storage": "डेटा स्टोरेज",
  "Health records are stored securely on Indian servers complying with Data Protection Laws. You have full ownership and control of your data.":
      "हेल्थ रिकॉर्ड भारतीय सर्वरों पर डेटा सुरक्षा कानूनों के अनुरूप सुरक्षित रूप से रखे जाते हैं। आपके डेटा का पूरा स्वामित्व और नियंत्रण आपके पास है।",
  "Data Collection": "डेटा संग्रह",
  "We collect only essential data: cattle biometric IDs, health scan results, and device diagnostics. No personal identification is linked to cattle data without consent.":
      "हम केवल आवश्यक डेटा एकत्र करते हैं: पशु बायोमेट्रिक आईडी, हेल्थ स्कैन परिणाम और डिवाइस डायग्नोस्टिक्स। आपकी सहमति के बिना कोई व्यक्तिगत पहचान पशु डेटा से नहीं जोड़ी जाती।",
  "Third-Party Sharing": "तृतीय-पक्ष साझा करना",
  "We never sell your data. Information is only shared with veterinary partners when you explicitly request health consultations.":
      "हम आपका डेटा कभी नहीं बेचते। जानकारी केवल तभी पशु-चिकित्सा साझेदारों के साथ साझा की जाती है जब आप स्पष्ट रूप से स्वास्थ्य परामर्श मांगते हैं।",
  "Offline Processing": "ऑफलाइन प्रोसेसिंग",
  "With TinyML Edge mode, all AI diagnostics run on your device. Data syncs only when you are online and authorize it.":
      "TinyML Edge मोड में सभी एआई जांचें आपके डिवाइस पर चलती हैं। डेटा तभी सिंक होता है जब आप ऑनलाइन हों और अनुमति दें।",
  "Your Rights": "आपके अधिकार",
  "Access": "एक्सेस",
  "Request a copy of all your cattle health data at any time":
      "किसी भी समय अपने सभी पशु स्वास्थ्य डेटा की कॉपी मांगें",
  "Delete": "डिलीट",
  "Request permanent deletion of your account and all associated data":
      "अपने खाते और उससे जुड़े सभी डेटा को स्थायी रूप से हटाने का अनुरोध करें",
  "Export": "एक्सपोर्ट",
  "Download health records in CSV or JSON format for analysis":
      "विश्लेषण के लिए हेल्थ रिकॉर्ड CSV या JSON प्रारूप में डाउनलोड करें",
  "Opt-Out": "ऑप्ट-आउट",
  "Disable cloud sync and use 100% offline TinyML mode":
      "क्लाउड सिंक बंद करें और 100% ऑफलाइन TinyML मोड का उपयोग करें",
  "Questions or Concerns?": "कोई प्रश्न या चिंता है?",
  "Contact our privacy team at privacy@prana-g.ai or call our helpline for assistance.":
      "सहायता के लिए हमारी प्राइवेसी टीम से privacy@prana-g.ai पर संपर्क करें या हमारी हेल्पलाइन पर कॉल करें।",
  "Visit Help & Support": "मदद और सपोर्ट देखें",
  "Last Updated: February 3, 2026": "आखिरी अपडेट: 3 फरवरी 2026",
};

const Map<String, String> _kHindiScanningStrings = <String, String>{
  "Health Records": "हेल्थ रिकॉर्ड",
  "No health logs yet.": "अभी तक कोई हेल्थ लॉग नहीं है।",
  "Failed to load records:": "रिकॉर्ड लोड नहीं हो सके:",
  "Failed to load resources:": "संसाधन लोड नहीं हो सके:",
  "Offline Image Analysis": "ऑफलाइन इमेज विश्लेषण",
  "Open Records": "रिकॉर्ड खोलें",
  "Run Analysis": "विश्लेषण चलाएं",
  "Target Cow (optional for muzzle match)":
      "लक्षित गाय (थूथन मिलान के लिए वैकल्पिक)",
  "No image selected": "कोई इमेज चयनित नहीं है",
  "Please select stored image first.": "कृपया पहले संग्रहित इमेज चुनें।",
  "No cow found. Register a cow from workflow first.":
      "कोई गाय नहीं मिली। पहले वर्कफ़्लो से गाय रजिस्टर करें।",
  "Offline Skin Analysis": "ऑफलाइन त्वचा विश्लेषण",
  "Skin analysis complete.": "त्वचा विश्लेषण पूरा हुआ।",
  "log saved.": "लॉग सेव हो गया।",
  "Muzzle not detected in selected image.": "चयनित इमेज में थूथन नहीं मिला।",
  "No matching cow found. Select cow for log append.":
      "मेल खाती गाय नहीं मिली। लॉग जोड़ने के लिए गाय चुनें।",
  "Cow identity verified from stored image.":
      "संग्रहित इमेज से गाय की पहचान सत्यापित हुई।",
  "Identity uncertain. Capture fresh muzzle image.":
      "पहचान स्पष्ट नहीं है। नई थूथन इमेज लें।",
  "Muzzle verification uncertain": "थूथन सत्यापन अनिश्चित",
  "Stored image verification below threshold.":
      "संग्रहित इमेज का सत्यापन सीमा से नीचे है।",
  "Muzzle analysis complete.": "थूथन विश्लेषण पूरा हुआ।",
  "log appended.": "लॉग जोड़ा गया।",
  "Offline image analysis failed:": "ऑफलाइन इमेज विश्लेषण विफल:",
  "Critical Risk": "उच्च गंभीर जोखिम",
  "High Risk": "उच्च जोखिम",
  "Moderate Risk": "मध्यम जोखिम",
  "Stable": "स्थिर",
  "Muzzle Verified": "थूथन सत्यापित",
  "Muzzle Uncertain": "थूथन अनिश्चित",
  "Immediate vet consultation, isolation check, and close monitoring in next 24h.":
      "तुरंत पशु-चिकित्सक से संपर्क करें, अलग निगरानी रखें और अगले 24 घंटों तक करीबी मॉनिटरिंग करें।",
  "Veterinary review recommended as soon as possible and repeat scan in 6 hours.":
      "जितनी जल्दी हो सके पशु-चिकित्सकीय जांच कराएं और 6 घंटे में दोबारा स्कैन करें।",
  "Observe feeding, activity, and symptoms. Re-scan in 12 hours.":
      "खाने, गतिविधि और लक्षणों पर नज़र रखें। 12 घंटे में दोबारा स्कैन करें।",
  "No immediate action needed. Continue routine monitoring and daily scans.":
      "तुरंत किसी कार्रवाई की जरूरत नहीं है। नियमित मॉनिटरिंग और दैनिक स्कैन जारी रखें।",
  "Lumpy skin indicators found. Acoustic skipped. Immediate veterinary consult advised.":
      "लम्पी स्किन के संकेत मिले हैं। ध्वनि चरण छोड़ा गया। तुरंत पशु-चिकित्सकीय सलाह लें।",
  "High skin risk detected. Acoustic skipped. Vet review recommended.":
      "त्वचा में उच्च जोखिम मिला है। ध्वनि चरण छोड़ा गया। पशु-चिकित्सक से जांच कराएं।",
  "Moderate skin risk. Acoustic skipped. Re-scan within 12 hours.":
      "त्वचा में मध्यम जोखिम है। ध्वनि चरण छोड़ा गया। 12 घंटे के भीतर फिर से स्कैन करें।",
  "Skin appears stable. Continue regular monitoring.":
      "त्वचा स्थिर दिख रही है। नियमित मॉनिटरिंग जारी रखें।",
  "Initialization failed. Please restart app.":
      "शुरुआती लोडिंग विफल हुई। कृपया ऐप फिर से शुरू करें।",
  "Existing cattle found. Continue with skin scan.":
      "मौजूदा पशु मिल गया। अब त्वचा स्कैन जारी रखें।",
  "New cattle registered.": "नया पशु रजिस्टर हो गया।",
  "Muzzle scan failed. Please retry with clear image and good lighting.":
      "थूथन स्कैन विफल हुआ। कृपया साफ इमेज और अच्छी रोशनी के साथ दोबारा प्रयास करें।",
  "Identify cow first.": "पहले गाय की पहचान करें।",
  "Please capture/select skin image.": "कृपया त्वचा की इमेज कैप्चर/चयन करें।",
  "Skin scan completed. Run acoustic AI now.":
      "त्वचा स्कैन पूरा हुआ। अब Acoustic AI चलाएं।",
  "Skin scan failed. Please retry.":
      "त्वचा स्कैन विफल हुआ। कृपया फिर प्रयास करें।",
  "Microphone permission denied.": "माइक्रोफोन अनुमति अस्वीकार कर दी गई।",
  "Audio recording failed.": "ऑडियो रिकॉर्डिंग विफल हुई।",
  "Skin scan required before acoustic.":
      "Acoustic चरण से पहले त्वचा स्कैन आवश्यक है।",
  "Record/select WAV first, or press skip.":
      "पहले WAV रिकॉर्ड/चयन करें, या स्किप दबाएं।",
  "Acoustic analysis failed.": "ध्वनि विश्लेषण विफल हुआ।",
  "Unable to create health report.": "हेल्थ रिपोर्ट नहीं बन सकी।",
  "Health Report Ready": "हेल्थ रिपोर्ट तैयार है",
  "Record saved for this muzzle ID.":
      "इस muzzle ID के लिए रिकॉर्ड सेव कर दिया गया है।",
  "Health Risk": "स्वास्थ्य जोखिम",
  "No Muzzle Detected": "थूथन नहीं मिला",
  "The frame does not clearly contain a muzzle. Please retry.":
      "फ्रेम में थूथन स्पष्ट रूप से नहीं दिख रहा। कृपया फिर प्रयास करें।",
  "Scan Error": "स्कैन त्रुटि",
  "Quick Health Check": "त्वरित स्वास्थ्य जांच",
  "Step 2 - Skin Scan": "चरण 2 - त्वचा स्कैन",
  "Start with muzzle identification": "थूथन पहचान से शुरू करें",
  "Capture cattle skin image": "पशु की त्वचा की इमेज लें",
  "Muzzle-ID Scanner": "Muzzle-ID स्कैनर",
  "Skin Scanner": "त्वचा स्कैनर",
  "Capture cow muzzle for biometric ID":
      "बायोमेट्रिक आईडी के लिए गाय का थूथन कैप्चर करें",
  "Capture clear skin patch image": "त्वचा के साफ हिस्से की इमेज लें",
  "Muzzle-ID": "Muzzle-ID",
  "Skin Scan": "त्वचा स्कैन",
  "Open Camera": "कैमरा खोलें",
  "Capture Skin": "त्वचा कैप्चर करें",
  "Upload from Gallery": "गैलरी से अपलोड करें",
  "Select Skin from Gallery": "गैलरी से त्वचा इमेज चुनें",
  "Muzzle Scanner": "थूथन स्कैनर",
  "Point camera at cow muzzle": "कैमरा गाय के थूथन की ओर रखें",
  "Point camera at cattle skin patch": "कैमरा पशु की त्वचा के हिस्से पर रखें",
  "Align target within frame": "लक्ष्य को फ्रेम के अंदर रखें",
  "Confirm Scan": "स्कैन की पुष्टि करें",
  "Confirm Skin Scan": "त्वचा स्कैन की पुष्टि करें",
  "Review and submit": "समीक्षा करें और सबमिट करें",
  "Review skin image": "त्वचा इमेज की समीक्षा करें",
  "After skin scan, Acoustic AI step will start.":
      "त्वचा स्कैन के बाद Acoustic AI चरण शुरू होगा।",
  "Analyze Muzzle": "थूथन विश्लेषण करें",
  "Analyze Skin": "त्वचा विश्लेषण करें",
  "Acoustic AI": "Acoustic AI",
  "Cow ID": "गाय आईडी",
  "Skin Result": "त्वचा परिणाम",
  "No audio selected": "कोई ऑडियो चयनित नहीं है",
  "Stop": "रोकें",
  "Record": "रिकॉर्ड करें",
  "Select WAV": "WAV चुनें",
  "Run Acoustic AI": "Acoustic AI चलाएं",
  "Skip Acoustic": "Acoustic छोड़ें",
  "Analyzing Muzzle...": "थूथन का विश्लेषण हो रहा है...",
  "Analyzing Skin...": "त्वचा का विश्लेषण हो रहा है...",
  "Analyzing Acoustic...": "ध्वनि का विश्लेषण हो रहा है...",
  "Running AI detection & embedding": "एआई डिटेक्शन और एम्बेडिंग चल रही है",
  "Running skin model inference": "त्वचा मॉडल इंफरेंस चल रहा है",
  "Extracting MFCC and running acoustic model":
      "MFCC निकाला जा रहा है और acoustic मॉडल चल रहा है",
  "Muzzle Detection": "थूथन पहचान",
  "Feature Extraction": "फ़ीचर एक्सट्रैक्शन",
  "Database Matching": "डेटाबेस मिलान",
  "Preprocessing": "प्रीप्रोसेसिंग",
  "Skin Inference": "त्वचा इंफरेंस",
  "Risk Scoring": "जोखिम स्कोरिंग",
  "Audio Listening": "ऑडियो सुनना",
  "MFCC Extraction": "MFCC एक्सट्रैक्शन",
  "Acoustic Inference": "Acoustic इंफरेंस",
  "Scan Result": "स्कैन परिणाम",
  "Muzzle ID": "थूथन आईडी",
  "Match Confidence": "मिलान भरोसा",
  "Health Status": "स्वास्थ्य स्थिति",
  "Risk Level": "जोखिम स्तर",
  "Recommendations": "सुझाव",
  "View Records": "रिकॉर्ड देखें",
  "Scan Again": "फिर से स्कैन करें",
  "Go Home": "होम पर जाएं",
  "New Cattle Registration": "नया पशु पंजीकरण",
  "All fields are required.": "सभी फ़ील्ड आवश्यक हैं।",
};

const Map<String, String> _kHindiAiAssistantStrings = <String, String>{
  "AI Assistant": "एआई सहायक",
  "Assistant initialization failed:": "एआई सहायक शुरू नहीं हो सका:",
  "Unable to analyze local reports:": "लोकल रिपोर्ट का विश्लेषण नहीं हो सका:",
  "Herd Summary": "झुंड सारांश",
  "Total Cattle": "कुल पशु",
  "Unread Alerts": "अनपढ़े अलर्ट",
  "No health logs found yet.": "अभी तक कोई हेल्थ लॉग नहीं मिला।",
  "Highest current risk:": "वर्तमान में सबसे अधिक जोखिम:",
  "Recent reports:": "हाल की रिपोर्टें:",
  "Recent reports: none": "हाल की रिपोर्टें: कोई नहीं",
  "Action: Assistant gallery analysis recommended for high-risk cattle.":
      "कार्रवाई: उच्च-जोखिम वाले पशु के लिए सहायक गैलरी विश्लेषण सुझाया जाता है।",
  "Action: Continue routine offline monitoring.":
      "कार्रवाई: नियमित ऑफलाइन मॉनिटरिंग जारी रखें।",
  "Select a cattle target first.": "पहले कोई लक्षित पशु चुनें।",
  "Assistant image analysis failed:": "सहायक इमेज विश्लेषण विफल:",
  "AI Assistant Risk": "एआई सहायक जोखिम",
  "Assistant updated report for": "सहायक ने रिपोर्ट अपडेट की",
  "Result": "परिणाम",
  "Source": "स्रोत",
  "Source: Offline model": "स्रोत: ऑफलाइन मॉडल",
  "Source: Offline model (cloud response unavailable)":
      "स्रोत: ऑफलाइन मॉडल (क्लाउड प्रतिक्रिया उपलब्ध नहीं)",
  "Source: Gemini + Offline fusion": "स्रोत: Gemini + ऑफलाइन फ्यूजन",
  "Gemini Recommendation:": "Gemini सुझाव:",
  "Gemini Observation:": "Gemini अवलोकन:",
  "Assistant Mode": "सहायक मोड",
  "Use AI for image risk decision": "इमेज जोखिम निर्णय के लिए AI का उपयोग करें",
  "AI will verify image and can override GREEN to YELLOW/RED.":
      "AI इमेज की पुष्टि करेगा और GREEN को YELLOW/RED में बदल सकता है।",
  "Local Data Insight": "लोकल डेटा इनसाइट",
  "Chat + Attachment": "चैट + अटैचमेंट",
  "No assistant messages yet.": "अभी तक कोई सहायक संदेश नहीं है।",
  "Upload attachment": "अटैचमेंट अपलोड करें",
  "Message": "संदेश",
  "Send": "भेजें",
  "Assistant is analyzing...": "सहायक विश्लेषण कर रहा है...",
  "source:": "स्रोत:",
  "Assistant Image Analysis": "सहायक इमेज विश्लेषण",
  "Target Cattle": "लक्षित पशु",
  "Clear chat": "चैट साफ करें",
  "Chat cleared. Ask anything or attach image/report.":
      "चैट साफ कर दी गई है। कुछ भी पूछें या इमेज/रिपोर्ट जोड़ें।",
};

const Map<String, String> _kHindiAuthFlowStrings = <String, String>{
  "PRANA-G AUTH": "PRANA-G \u0911\u0925",
  "NEW ACCOUNT": "\u0928\u092f\u093e \u0905\u0915\u093e\u0909\u0902\u091f",
  "Continue with Google or your email credentials.":
      "Google \u092f\u093e \u0905\u092a\u0928\u0947 \u0908\u092e\u0947\u0932 \u0915\u094d\u0930\u0947\u0921\u0947\u0902\u0936\u093f\u092f\u0932\u094d\u0938 \u0915\u0947 \u0938\u093e\u0925 \u091c\u093e\u0930\u0940 \u0930\u0916\u0947\u0902.",
  "Create your account":
      "\u0905\u092a\u0928\u093e \u0916\u093e\u0924\u093e \u092c\u0928\u093e\u090f\u0902",
  "Join PranagAi with secure cloud sync":
      "\u0938\u0941\u0930\u0915\u094d\u0937\u093f\u0924 \u0915\u094d\u0932\u093e\u0909\u0921 \u0938\u093f\u0902\u0915 \u0915\u0947 \u0938\u093e\u0925 PranagAi \u0938\u0947 \u091c\u0941\u0921\u093c\u0947\u0902.",
  "Create account": "\u0916\u093e\u0924\u093e \u092c\u0928\u093e\u090f\u0902",
  "Set up your farmer profile and start syncing your data.":
      "\u0905\u092a\u0928\u0940 \u092b\u093e\u0930\u094d\u092e\u0930 \u092a\u094d\u0930\u094b\u092b\u093e\u0907\u0932 \u0938\u0947\u091f \u0915\u0930\u0947\u0902 \u0914\u0930 \u0905\u092a\u0928\u093e \u0921\u0947\u091f\u093e \u0938\u093f\u0902\u0915 \u0915\u0930\u0928\u093e \u0936\u0941\u0930\u0942 \u0915\u0930\u0947\u0902.",
  "Confirm Password":
      "\u092a\u093e\u0938\u0935\u0930\u094d\u0921 \u0915\u0940 \u092a\u0941\u0937\u094d\u091f\u093f \u0915\u0930\u0947\u0902",
  "Creating account...":
      "\u0916\u093e\u0924\u093e \u092c\u0928\u093e\u092f\u093e \u091c\u093e \u0930\u0939\u093e \u0939\u0948...",
  "Email verification may be required depending on Supabase settings.":
      "Supabase \u0938\u0947\u091f\u093f\u0902\u0917\u094d\u0938 \u0915\u0947 \u0905\u0928\u0941\u0938\u093e\u0930 \u0908\u092e\u0947\u0932 \u0935\u0947\u0930\u093f\u092b\u093f\u0915\u0947\u0936\u0928 \u0915\u0940 \u0906\u0935\u0936\u094d\u092f\u0915\u0924\u093e \u0939\u094b \u0938\u0915\u0924\u0940 \u0939\u0948.",
  "Already have an account?":
      "\u0915\u094d\u092f\u093e \u0906\u092a\u0915\u093e \u092a\u0939\u0932\u0947 \u0938\u0947 \u0905\u0915\u093e\u0909\u0902\u091f \u0939\u0948?",
  "Don't have an account?":
      "\u0915\u094d\u092f\u093e \u0906\u092a\u0915\u093e \u0905\u0915\u093e\u0909\u0902\u091f \u0928\u0939\u0940\u0902 \u0939\u0948?",
  "Create one": "\u090f\u0915 \u092c\u0928\u093e\u090f\u0902",
  "Sign in": "\u0938\u093e\u0907\u0928 \u0907\u0928",
  "Encrypted":
      "\u090f\u0928\u094d\u0915\u094d\u0930\u093f\u092a\u094d\u091f\u0947\u0921",
  "Sign up failed:":
      "\u0938\u093e\u0907\u0928 \u0905\u092a \u0935\u093f\u092b\u0932:",
  "Passwords do not match.":
      "\u092a\u093e\u0938\u0935\u0930\u094d\u0921 \u092e\u0947\u0932 \u0928\u0939\u0940\u0902 \u0916\u093e\u0924\u0947.",
  "Account created successfully.":
      "\u0916\u093e\u0924\u093e \u0938\u092b\u0932\u0924\u093e\u092a\u0942\u0930\u094d\u0935\u0915 \u092c\u0928 \u0917\u092f\u093e.",
  "Account created. Please verify your email, then sign in.":
      "\u0916\u093e\u0924\u093e \u092c\u0928 \u0917\u092f\u093e \u0939\u0948. \u0915\u0943\u092a\u092f\u093e \u0905\u092a\u0928\u093e \u0908\u092e\u0947\u0932 \u0938\u0924\u094d\u092f\u093e\u092a\u093f\u0924 \u0915\u0930\u0947\u0902, \u092b\u093f\u0930 \u0938\u093e\u0907\u0928 \u0907\u0928 \u0915\u0930\u0947\u0902.",
  "Forgot Password?":
      "\u092a\u093e\u0938\u0935\u0930\u094d\u0921 \u092d\u0942\u0932 \u0917\u090f?",
  "Password Help":
      "\u092a\u093e\u0938\u0935\u0930\u094d\u0921 \u0938\u0939\u093e\u092f\u0924\u093e",
  "Reset your password":
      "\u0905\u092a\u0928\u093e \u092a\u093e\u0938\u0935\u0930\u094d\u0921 \u0930\u0940\u0938\u0947\u091f \u0915\u0930\u0947\u0902",
  "Enter your email and we'll send you a password reset link.":
      "\u0905\u092a\u0928\u093e \u0908\u092e\u0947\u0932 \u0926\u0930\u094d\u091c \u0915\u0930\u0947\u0902, \u0939\u092e \u0906\u092a\u0915\u094b \u092a\u093e\u0938\u0935\u0930\u094d\u0921 \u0930\u0940\u0938\u0947\u091f \u0932\u093f\u0902\u0915 \u092d\u0947\u091c\u0947\u0902\u0917\u0947.",
  "Send reset link":
      "\u0930\u0940\u0938\u0947\u091f \u0932\u093f\u0902\u0915 \u092d\u0947\u091c\u0947\u0902",
  "Sending reset link...":
      "\u0930\u0940\u0938\u0947\u091f \u0932\u093f\u0902\u0915 \u092d\u0947\u091c\u0940 \u091c\u093e \u0930\u0939\u0940 \u0939\u0948...",
  "Email is required.":
      "\u0908\u092e\u0947\u0932 \u0906\u0935\u0936\u094d\u092f\u0915 \u0939\u0948.",
  "Password reset email sent. Check your inbox.":
      "\u092a\u093e\u0938\u0935\u0930\u094d\u0921 \u0930\u0940\u0938\u0947\u091f \u0908\u092e\u0947\u0932 \u092d\u0947\u091c \u0926\u0940 \u0917\u0908 \u0939\u0948\u0964 \u0905\u092a\u0928\u093e \u0907\u0928\u092c\u0949\u0915\u094d\u0938 \u091c\u093e\u0902\u091a\u0947\u0902.",
  "Password reset failed:":
      "\u092a\u093e\u0938\u0935\u0930\u094d\u0921 \u0930\u0940\u0938\u0947\u091f \u0935\u093f\u092b\u0932:",
  "Sign up with Google":
      "Google \u0915\u0947 \u0938\u093e\u0925 \u0938\u093e\u0907\u0928 \u0905\u092a \u0915\u0930\u0947\u0902",
  "Continue with Google to create your account instantly.":
      "\u0924\u0941\u0930\u0902\u0924 \u0916\u093e\u0924\u093e \u092c\u0928\u093e\u0928\u0947 \u0915\u0947 \u0932\u093f\u090f Google \u0915\u0947 \u0938\u093e\u0925 \u091c\u093e\u0930\u0940 \u0930\u0916\u0947\u0902.",
  "or create with email":
      "\u092f\u093e \u0908\u092e\u0947\u0932 \u0938\u0947 \u0916\u093e\u0924\u093e \u092c\u0928\u093e\u090f\u0902",
  "Recovery Mode": "\u0930\u093f\u0915\u0935\u0930\u0940 \u092e\u094b\u0921",
  "Create a new password for your account.":
      "\u0905\u092a\u0928\u0947 \u0905\u0915\u093e\u0909\u0902\u091f \u0915\u0947 \u0932\u093f\u090f \u0928\u092f\u093e \u092a\u093e\u0938\u0935\u0930\u094d\u0921 \u092c\u0928\u093e\u090f\u0902.",
  "New Password":
      "\u0928\u092f\u093e \u092a\u093e\u0938\u0935\u0930\u094d\u0921",
  "Update password":
      "\u092a\u093e\u0938\u0935\u0930\u094d\u0921 \u0905\u092a\u0921\u0947\u091f \u0915\u0930\u0947\u0902",
  "Updating password...":
      "\u092a\u093e\u0938\u0935\u0930\u094d\u0921 \u0905\u092a\u0921\u0947\u091f \u0939\u094b \u0930\u0939\u093e \u0939\u0948...",
  "Password must be at least 6 characters.":
      "\u092a\u093e\u0938\u0935\u0930\u094d\u0921 \u0915\u092e \u0938\u0947 \u0915\u092e 6 \u0905\u0915\u094d\u0937\u0930\u094b\u0902 \u0915\u093e \u0939\u094b\u0928\u093e \u091a\u093e\u0939\u093f\u090f.",
  "Password updated successfully.":
      "\u092a\u093e\u0938\u0935\u0930\u094d\u0921 \u0938\u092b\u0932\u0924\u093e\u092a\u0942\u0930\u094d\u0935\u0915 \u0905\u092a\u0921\u0947\u091f \u0939\u094b \u0917\u092f\u093e.",
  "Continue to App":
      "\u0910\u092a \u092e\u0947\u0902 \u091c\u093e\u0930\u0940 \u0930\u0916\u0947\u0902",
  "Back to sign in":
      "\u0938\u093e\u0907\u0928 \u0907\u0928 \u092a\u0930 \u0935\u093e\u092a\u0938 \u091c\u093e\u090f\u0902",
  "Update password failed:":
      "\u092a\u093e\u0938\u0935\u0930\u094d\u0921 \u0905\u092a\u0921\u0947\u091f \u0935\u093f\u092b\u0932:",
  "Use a strong password you have not used before.":
      "\u0905\u0948\u0938\u093e \u092e\u091c\u092c\u0942\u0924 \u092a\u093e\u0938\u0935\u0930\u094d\u0921 \u0909\u092a\u092f\u094b\u0917 \u0915\u0930\u0947\u0902 \u091c\u093f\u0938\u0947 \u0906\u092a\u0928\u0947 \u092a\u0939\u0932\u0947 \u0907\u0938\u094d\u0924\u0947\u092e\u093e\u0932 \u0928 \u0915\u093f\u092f\u093e \u0939\u094b.",
};

final Map<String, String> kHindiUiStrings = _decodeTranslations(
  <String, String>{
    ..._kHindiCoreStrings,
    ..._kHindiAuthProfileSettingsStrings,
    ..._kHindiAuthFlowStrings,
    ..._kHindiCattleAlertsStrings,
    ..._kHindiSupportPrivacyStrings,
    ..._kHindiScanningStrings,
    ..._kHindiAiAssistantStrings,
  },
);
