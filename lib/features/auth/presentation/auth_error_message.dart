import 'package:firebase_auth/firebase_auth.dart';

String authErrorMessage(Object error) {
  if (error is! FirebaseAuthException) {
    return 'Beklenmeyen bir hata: $error';
  }

  final raw = error.message?.trim();
  final messageIsVague =
      raw == null || raw.isEmpty || raw.toLowerCase() == 'error';

  return switch (error.code) {
    'email-already-in-use' => 'Bu e-posta adresiyle kayıtlı bir hesap var.',
    'invalid-email' => 'E-posta adresi geçerli değil.',
    'invalid-credential' => 'E-posta veya şifre hatalı.',
    'operation-not-allowed' =>
      'E-posta/şifre girişi Firebase’de kapalı. Console → Authentication → Sign-in method → E-posta/şifre: Etkinleştir.',
    'too-many-requests' =>
      'Çok fazla deneme yapıldı. Lütfen biraz sonra tekrar deneyin.',
    'user-disabled' => 'Bu kullanıcı hesabı devre dışı bırakılmış.',
    'user-not-found' => 'Bu e-posta ile kayıtlı kullanıcı bulunamadı.',
    'weak-password' => 'Şifre daha güçlü olmalı (Firebase genelde en az 6 karakter ister).',
    'wrong-password' => 'E-posta veya şifre hatalı.',
    'invalid-api-key' =>
      'API anahtarı geçersiz veya bu platform için yetkili değil. Firebase Console’da Web uygulaması ekleyip firebase_options.dart içindeki web değerlerini güncelleyin.',
    'app-not-authorized' =>
      'Bu istemci Firebase’de yetkili değil. Web için projede Web uygulaması tanımlı mı kontrol edin.',
    'network-request-failed' =>
      'Ağ isteği başarısız. İnternet veya güvenlik duvarı / CORS engelini kontrol edin.',
    'configuration-not-found' =>
      'Firebase Kimlik Doğrulama bu projede henüz hazır değil veya web isteği engelleniyor.\n\n'
      '1) Firebase Console → **Authentication** → ilk kez ise **Başlayın / Get started**.\n'
      '2) **Sign-in method** → **E-posta/şifre** → **Etkinleştir**.\n'
      '3) Authentication → **Ayarlar** → **Yetkili alanlar** içinde **localhost** olduğundan emin olun.\n'
      '4) Google Cloud Console → **API\'ler ve Hizmetler** → **Identity Toolkit API** açık mı bakın.\n'
      '5) **Kimlik Bilgileri** → tarayıcı (Browser) API anahtarınız **yalnızca Android** ile kısıtlıysa web’i engeller; kısıtlamayı kaldırın veya **HTTP yönlendiren** olarak localhost ekleyin.',
    _ => messageIsVague
        ? 'Kimlik doğrulama hatası (${error.code}). Web’de çoğunlukla sebep: '
            'Firebase Console’da projeye **Web uygulaması** eklenmemiş veya '
            '`lib/firebase_options.dart` içindeki `web.appId` hâlâ yer tutucu / yanlış. '
            'Proje ayarlarından Web uygulamasının `appId` değerini yapıştırın; '
            'E-posta/şifre girişinin de açık olduğundan emin olun.'
        : '${error.code}: $raw',
  };
}
