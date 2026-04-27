import "package:flutter_test/flutter_test.dart";

import "package:pranag_flutter_ui/localization/app_strings.dart";

void main() {
  test("Hindi language names are decoded correctly", () {
    expect(kHindiLanguageNames["english"], "अंग्रेज़ी");
    expect(kHindiLanguageNames["hindi"], "हिंदी");
  });

  test("Hindi UI strings are decoded correctly", () {
    expect(kHindiUiStrings["Just now"], "अभी");
    expect(
      kHindiUiStrings["Welcome to PranagAi"],
      "PranagAi में आपका स्वागत है",
    );
  });

  test("Hindi auth strings are available for both login and sign up", () {
    expect(
      kHindiUiStrings["Create account"],
      "\u0916\u093e\u0924\u093e \u092c\u0928\u093e\u090f\u0902",
    );
    expect(
      kHindiUiStrings["Sign in"],
      "\u0938\u093e\u0907\u0928 \u0907\u0928",
    );
    expect(
      kHindiUiStrings["Confirm Password"],
      "\u092a\u093e\u0938\u0935\u0930\u094d\u0921 \u0915\u0940 \u092a\u0941\u0937\u094d\u091f\u093f \u0915\u0930\u0947\u0902",
    );
    expect(
      kHindiUiStrings["Forgot Password?"],
      "\u092a\u093e\u0938\u0935\u0930\u094d\u0921 \u092d\u0942\u0932 \u0917\u090f?",
    );
    expect(
      kHindiUiStrings["Update password"],
      "\u092a\u093e\u0938\u0935\u0930\u094d\u0921 \u0905\u092a\u0921\u0947\u091f \u0915\u0930\u0947\u0902",
    );
  });
}
