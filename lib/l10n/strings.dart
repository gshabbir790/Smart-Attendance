/// انگلش / اردو: S.t('English', 'اردو')
class S {
  static bool ur = false;
  static String t(String en, String urdu) => ur ? urdu : en;
}
