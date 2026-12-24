//
//  AppLocalization.swift
//  NlpMusicRecomSystem
//
//  Runtime EN / TR localization.
//
//  - `LanguageManager` holds the selected language (persisted in UserDefaults).
//    It is `@Observable`, so any SwiftUI view that reads an `AppStrings` value in its
//    body re-renders automatically when the language changes — no app restart / sign-out.
//  - `AppStrings` holds every user-facing text as `L("English", "Türkçe")`.
//    Search key for a text: `L("English text"`.
//

import Foundation
import SwiftUI

// MARK: - AppLanguage

enum AppLanguage: String, CaseIterable, Identifiable {
    case en
    case tr

    var id: String { rawValue }

    /// Short label shown on the language switch button.
    var shortLabel: String {
        switch self {
        case .en: return "ENG"
        case .tr: return "TR"
        }
    }
}

// MARK: - LanguageManager

@Observable
final class LanguageManager {
    static let shared = LanguageManager()

    private static let storageKey = "app.selectedLanguage"

    var language: AppLanguage {
        didSet {
            guard language != oldValue else { return }
            UserDefaults.standard.set(language.rawValue, forKey: Self.storageKey)
        }
    }

    private init() {
        if let saved = UserDefaults.standard.string(forKey: Self.storageKey),
           let lang = AppLanguage(rawValue: saved) {
            language = lang
        } else {
            // First launch: follow the device language (Turkish → TR, otherwise ENG).
            let preferred = Locale.preferredLanguages.first ?? "en"
            language = preferred.hasPrefix("tr") ? .tr : .en
        }
    }
}

/// Picks the text for the current language. Reading it inside a view body makes that view
/// refresh when the language changes.
func L(_ en: String, _ tr: String) -> String {
    LanguageManager.shared.language == .tr ? tr : en
}

// MARK: - AppStrings

enum AppStrings {

    // MARK: Tabs
    enum Tabs {
        static var home: String { L("Home", "Ana Sayfa") }
        static var chat: String { L("Chat", "Sohbet") }
        static var discovery: String { L("Discovery", "Keşfet") }
        static var library: String { L("Library", "Kitaplık") }
        static var profile: String { L("Profile", "Profil") }
    }

    // MARK: Landing / Home
    enum Landing {
        static var appName: String { "Reesona" }
        static var heroHeadline: String {
            L("AI-Powered Music\nSanctuary", "Yapay Zeka Destekli\nMüzik Sığınağın")
        }
        static var heroSubheadline: String {
            L("Discover new sounds curated specifically\nfor your mood and taste by advanced\nartificial intelligence.",
              "Gelişmiş yapay zeka ile tam da ruh haline ve müzik zevkine göre seçilmiş yepyeni sesleri keşfet.")
        }
        static var startDiscovery: String { L("Start Discovery", "Keşfe Başla") }
        static var chatWithAI: String { L("Chat with AI", "Yapay Zekayla Sohbet Et") }
        static var loadingRecommendations: String { L("Loading recommendations...", "Öneriler yükleniyor...") }
        static var recommendedForYou: String { L("Recommended for You", "Sana Özel Öneriler") }
        static var bannerNewMusic: String { L("New Music", "Yeni Müzikler") }
        static var bannerChillVibes: String { L("Chill Vibes", "Sakin Ritimler") }
        static var bannerAcoustic: String { L("Acoustic", "Akustik") }
    }

    // MARK: Onboarding
    enum Onboarding {
        static var continueButton: String { L("Continue", "Devam Et") }
        static var getStartedButton: String { L("Get Started", "Başlayalım") }
        static var backAccessibility: String { L("Back", "Geri") }
        static func progressAccessibility(current: Int, total: Int) -> String {
            L("Step \(current) of \(total)", "Adım \(current) / \(total)")
        }

        enum MoodPage {
            static var headline: String { L("Just Tell Us How You Feel", "Nasıl Hissettiğini Anlatman Yeterli") }
            static var subheadline: String {
                L("Describe your mood in your own words. Our AI understands it and builds a playlist that fits you.",
                  "Ruh halini kendi cümlelerinle yaz. Yapay zekamız seni anlasın ve sana uygun bir çalma listesi hazırlasın.")
            }
            static var imagePlaceholder: String { L("Chat preview", "Sohbet önizlemesi") }
        }

        enum SwipePage {
            static var headline: String { L("Swipe to Discover", "Kaydır ve Keşfet") }
            static var subheadline: String {
                L("Swipe right on songs you love, left on the ones you don't. Give it a try on the card below!",
                  "Sevdiğin şarkıları sağa, sevmediklerini sola kaydır. Hemen aşağıdaki kartta dene!")
            }
            static var hintSkip: String { L("Skip", "Geç") }
            static var hintLike: String { L("Like", "Beğen") }
            static var likedFeedback: String { L("Liked! You'll get more like this.", "Beğendin! Benzerlerini daha çok göreceksin.") }
            static var dislikedFeedback: String { L("Skipped. You'll see fewer like this.", "Geçtin. Benzerlerini daha az göreceksin.") }
            static var demoSongTitle: String { "After Hours" }
            static var demoArtist: String { "Lea Laurent" }
        }
    }

    // MARK: AI data sharing consent (KVKK m.5/1, m.9 · App Store 5.1.2(i))
    enum AIConsent {
        static var promptTitle: String { L("Share Your Messages with Google Gemini?", "Mesajların Google Gemini ile Paylaşılsın mı?") }
        static var promptMessage: String {
            L("Mood Chat uses a third-party AI service. We need your permission before anything is sent to it.",
              "Ruh Hali Sohbeti üçüncü taraf bir yapay zekâ hizmeti kullanır. Bu hizmete herhangi bir veri göndermeden önce iznine ihtiyacımız var.")
        }
        static var whatTitle: String { L("What is sent", "Ne gönderilir?") }
        static var whatDetail: String {
            L("The text of the messages you write in Mood Chat. Please don't include personal or sensitive information.",
              "Ruh Hali Sohbeti'nde yazdığın mesajların metni. Lütfen kişisel veya hassas bilgi yazma.")
        }
        static var whoTitle: String { L("Who receives it", "Kime gönderilir?") }
        static var whoDetail: String {
            L("Google LLC, through its Gemini AI service. Messages pass through our own server, which does not store them.",
              "Gemini yapay zekâ hizmeti aracılığıyla Google LLC'ye. Mesajlar kendi sunucumuzdan geçer, sunucumuzda saklanmaz.")
        }
        static var whyTitle: String { L("Why", "Neden gönderilir?") }
        static var whyDetail: String {
            L("To understand your mood, write a short reply and find music that fits.",
              "Ruh halini anlamak, kısa bir yanıt yazmak ve sana uygun müziği bulmak için.")
        }
        static var useTitle: String { L("How Google may use it", "Google bunu nasıl kullanabilir?") }
        static var useDetail: String {
            L("We use the free version of Gemini. Google may use your messages and the replies to improve its products and AI models, and human reviewers may read them.",
              "Gemini'nin ücretsiz sürümünü kullanıyoruz. Google, mesajlarını ve yanıtları ürünlerini ve yapay zekâ modellerini geliştirmek için kullanabilir; bunları insan incelemeciler okuyabilir.")
        }
        static var neverTitle: String { L("What is never sent to Google Gemini", "Google Gemini'ye asla gönderilmeyenler") }
        static var neverDetail: String {
            L("Your email, Apple ID, user ID, favorites and Apple Music data.",
              "E-postan, Apple kimliğin, kullanıcı kimliğin, favorilerin ve Apple Music verilerin.")
        }
        static var choiceTitle: String { L("Your choice", "Seçim senin") }
        static var choiceDetail: String {
            L("If you choose Not Now, only Mood Chat stays off. You can change this anytime in Profile.",
              "Şimdi Değil dersen yalnızca Ruh Hali Sohbeti kapalı kalır. Bunu istediğin zaman Profil'den değiştirebilirsin.")
        }
        static var googleTerms: String { L("Google Gemini API Terms", "Google Gemini API Şartları") }
        static var allow: String { L("Allow", "İzin Ver") }
        static var notNow: String { L("Not Now", "Şimdi Değil") }

        static var disabledTitle: String { L("AI Data Sharing Is Off", "Yapay Zekâ Veri Paylaşımı Kapalı") }
        static var disabledMessage: String {
            L("Your message was not sent. You can turn on \"AI Data Sharing Permission\" from the Profile screen.",
              "Mesajınız gönderilmedi. Profil ekranındaki \"Yapay Zekâ Veri Paylaşım İzni\" seçeneğini açabilirsiniz.")
        }

        static var toggleTitle: String { L("AI Data Sharing Permission", "Yapay Zekâ Veri Paylaşım İzni") }

        // Shown instead of the Chat tab while consent is not granted.
        static var lockedTitle: String { L("Mood Chat Is Off", "Ruh Hali Sohbeti Kapalı") }
        static var lockedMessage: String {
            L("Mood Chat needs your permission to share your messages with Google Gemini.",
              "Ruh Hali Sohbeti'nin çalışması için mesajlarının Google Gemini ile paylaşılmasına izin vermen gerekir.")
        }
        static var lockedAllowButton: String { L("Allow AI Data Sharing", "Yapay Zekâ Veri Paylaşımına İzin Ver") }
        static var toggleDescription: String {
            L("Allows the text of your Mood Chat messages to be sent to Google LLC (Gemini AI). When off, nothing is sent.",
              "Ruh Hali Sohbeti mesajlarının metninin Google LLC'ye (Gemini yapay zekâsı) gönderilmesine izin verir. Kapalıyken hiçbir şey gönderilmez.")
        }
    }

    // MARK: Mood input
    enum MoodInput {
        static var title: String { L("Mood Discovery", "Ruh Haliyle Keşif") }
        static var subtitle: String {
            L("AI-curated soundtracks for your emotions", "Duygularına özel, yapay zekayla seçilmiş müzikler")
        }
        static var yourVibeBadge: String { L("YOUR VIBE", "SENİN MODUN") }
        static var question: String { L("How are you feeling?", "Bugün nasıl hissediyorsun?") }
        static var placeholder: String { L("Type your mood to discover...", "Ruh halini yaz, keşfe başla...") }

        enum Presets {
            static var midnightDrive: String { L("Midnight drive", "Gece sürüşü") }
            static var energeticFocused: String { L("Energetic & focused", "Enerjik ve odaklanmış") }
            static var mellowRainyDay: String { L("Mellow rainy day", "Huzurlu yağmurlu gün") }
            static var sundayChill: String { L("Sunday chill vibes", "Pazar sakinliği") }
            static var feelingSad: String { L("Feeling sad today", "Bugün biraz hüzünlü") }

            /// Presets shown on the Home (chat) and Discovery mood screens.
            static var all: [String] {
                [midnightDrive, energeticFocused, mellowRainyDay, sundayChill, feelingSad]
            }
            /// Short list shown inside the chat screen.
            static var chat: [String] {
                [midnightDrive, energeticFocused, mellowRainyDay]
            }
        }
    }

    // MARK: Chat
    enum Chat {
        static var title: String { L("Mood Chat", "Ruh Hali Sohbeti") }
        static var inputPlaceholder: String { L("Describe your vibe...", "Ruh halini veya istediğin ortamı anlat...") }
        static var initialGreeting: String {
            L("Hello! I'm your AI mood curator. Tell me how you're feeling, or describe a vibe you're looking for.",
              "Merhaba! Ben senin yapay zeka müzik küratörünüm. Bana şu an nasıl hissettiğini anlat veya aradığın ortamı tarif et.")
        }
        static var curatingStatus: String {
            L("Curating a temporary playlist for this vibe...", "Bu moda uygun özel bir çalma listesi hazırlanıyor...")
        }
        static var aiDisclaimer: String {
            L("The AI model used may make mistakes.", "Kullanılan yapay zeka modeli hata yapabilir.")
        }

        enum Errors {
            static var authRequired: String {
                L("Authentication required. Please make sure you're signed in and try again.",
                  "Oturum doğrulaması gerekiyor. Lütfen giriş yaptığınızdan emin olup tekrar deneyin.")
            }
            static var networkUnavailable: String {
                L("No internet connection. Please check your network and try again.",
                  "İnternet bağlantısı bulunamadı. Lütfen ağınızı kontrol edip tekrar deneyin.")
            }
            static var generic: String { L("Something went wrong. Please try again.", "Bir sorun oluştu. Lütfen tekrar deneyin.") }
            static var unprocessable: String {
                L("Sorry, I couldn't process that. Please try again.", "Üzgünüm, bunu işleyemedim. Lütfen tekrar deneyin.")
            }
        }
    }

    // MARK: Discovery
    enum Discovery {
        static var landingTitle: String { L("Discovery", "Keşfet") }
        static var readyHeadline: String { L("Ready for Your Vibe?", "Kendi Ritimine Hazır mısın?") }
        static var readySubtitle: String {
            L("Our AI has curated a unique deck of\nsongs just for you. Swipe through to\nfind your perfect match.",
              "Yapay zekamız sadece sana özel şarkılardan oluşan bir deste hazırladı. Favorini bulmak için kartları kaydır.")
        }
        static var startDiscovering: String { L("Start Discovering", "Keşfe Başla") }
        static var tagAlternativeRock: String { L("Alternative Rock", "Alternatif Rock") }
        static var tagMelancholic: String { L("Melancholic", "Melankolik") }

        enum EmptyState {
            static var title: String { L("All caught up!", "Hepsini gördün!") }
            static var message: String {
                L("You've swiped through all recommendations.\nTry a new mood!",
                  "Tüm şarkı önerilerini kaydırdın.\nYeni bir ruh hali denemeye ne dersin?")
            }
            static var button: String { L("New Mood", "Yeni Ruh Hali") }
        }

        enum ErrorState {
            static var title: String { L("Something went wrong", "Bir sorun oluştu") }
            static var retryButton: String { L("Try Again", "Tekrar Dene") }
        }
    }

    // MARK: Favorites
    enum Favorites {
        static var title: String { L("Favorites", "Favoriler") }
        static var searchPlaceholder: String { L("Search favorites...", "Favorilerde ara...") }
        static var loading: String { L("Loading favorites...", "Favoriler yükleniyor...") }
        static var emptyTitle: String { L("No favorites yet", "Henüz favori şarkın yok") }
        static var emptyMessage: String {
            L("Swipe right on songs you love\nto add them here",
              "Beğendiğin şarkıları buraya eklemek için\nkartları sağa kaydır")
        }
    }

    // MARK: Profile
    // MARK: Apple Music
    enum AppleMusic {
        static var openInAppleMusic: String { L("Open in Apple Music", "Apple Music'te Aç") }
        static var previewAttribution: String {
            L("30-second previews and metadata provided by Apple Music. Apple Music is a trademark of Apple Inc.",
              "30 saniyelik önizlemeler ve şarkı bilgileri Apple Music tarafından sağlanır. Apple Music, Apple Inc.'in ticari markasıdır.")
        }
    }

    enum Profile {
        static var defaultDisplayName: String { L("Your Profile", "Profilin") }
        static var favoritesSectionTitle: String { L("Your Favorites", "Favori Şarkıların") }
        static var noFavorites: String { L("No favorites yet", "Henüz favori şarkı yok") }
        static var likeSongsHint: String {
            L("Like songs in Discovery to see them here", "Keşfet ekranında beğendiğin şarkılar burada listelenir")
        }
        static var signOut: String { L("Sign Out", "Çıkış Yap") }
        static var cancel: String { L("Cancel", "Vazgeç") }
        static var signOutConfirmation: String {
            L("Are you sure you want to sign out?", "Çıkış yapmak istediğinden emin misin?")
        }
        static var deleteAccount: String { L("Delete Account", "Hesabı Sil") }
        static var deletingAccount: String { L("Deleting your account...", "Hesabın siliniyor...") }
        static var deletingAccountHint: String {
            L("Please don't close the app.", "Lütfen uygulamayı kapatma.")
        }
        static var deleteAccountPermanentTitle: String { L("Delete Account Permanently", "Hesabı Kalıcı Olarak Sil") }
        static var deleteAccountWarning: String {
            L("Verify your identity to permanently delete your account and all your data. This action cannot be undone.",
              "Hesabınızı ve tüm verilerinizi kalıcı olarak silmek için kimliğinizi doğrulayın. Bu işlem geri alınamaz.")
        }
        static var privacyPolicy: String { L("Privacy Policy", "Gizlilik Politikası") }
        static var termsOfUse: String { L("Terms of Use", "Kullanım Koşulları") }
        static var contactAndSupport: String { L("Contact & Support", "Destek ve İletişim") }
        static var kvkk: String { "KVKK" }
        static var language: String { L("Language", "Dil") }
    }

    // MARK: Auth
    enum Auth {
        enum Login {
            static var welcomeBack: String { L("Welcome Back", "Tekrar Hoş Geldin") }
            static var subtitle: String {
                L("Sign in to continue your music journey", "Müzik yolculuğuna devam etmek için giriş yap")
            }
            static var emailPlaceholder: String { L("Email Address", "E-posta Adresi") }
            static var passwordPlaceholder: String { L("Password", "Şifre") }
            static var signInButton: String { L("Sign In", "Giriş Yap") }
            static var orDivider: String { L("or", "veya") }
            static var noAccountPrompt: String { L("Don't have an account?", "Henüz hesabın yok mu?") }
            static var createAccountCta: String { L("Create Account", "Hesap Oluştur") }
            /// Markdown text; keep the `[...](...)` link parts intact.
            static func legalNotice(termsURL: String, privacyURL: String, kvkkURL: String? = nil) -> String {
                if let kvkkURL {
                    return L(
                        "By signing in you accept the [Terms of Use](\(termsURL)), [Privacy Policy](\(privacyURL)), and [KVKK](\(kvkkURL)).",
                        "Giriş yaparak [Kullanım Koşulları](\(termsURL)), [Gizlilik Politikası](\(privacyURL)) ve [KVKK](\(kvkkURL)) metnini kabul etmiş olursunuz."
                    )
                }
                return L(
                    "By signing in you accept the [Terms of Use](\(termsURL)) and the [Privacy Policy](\(privacyURL)).",
                    "Giriş yaparak [Kullanım Koşulları](\(termsURL)) ve [Gizlilik Politikası](\(privacyURL))'nı kabul etmiş olursunuz."
                )
            }
        }

        enum Validation {
            static var enterEmail: String { L("Please enter your email address.", "Lütfen e-posta adresinizi girin.") }
            static var invalidEmailFormat: String {
                L("Please enter a valid email address.", "Lütfen geçerli bir e-posta adresi girin.")
            }
            static var passwordTooShort: String {
                L("Password must be at least 6 characters.", "Şifre en az 6 karakter olmalıdır.")
            }
            static var passwordsDoNotMatch: String { L("Passwords do not match.", "Şifreler birbiriyle eşleşmiyor.") }
            static var invalidCredentials: String { L("Invalid email or password.", "Geçersiz e-posta veya şifre.") }
            static var accountAlreadyExists: String {
                L("An account already exists with this email.", "Bu e-posta adresiyle kayıtlı bir hesap zaten var.")
            }
            static var badlyFormattedEmail: String {
                L("The email address is badly formatted.", "E-posta adresi biçimi hatalı.")
            }
            static var incorrectPassword: String {
                L("Incorrect password. Please try again.", "Hatalı şifre. Lütfen tekrar deneyin.")
            }
            static var userNotFound: String {
                L("No account found with this email.", "Bu e-posta adresine ait bir hesap bulunamadı.")
            }
            static var networkError: String {
                L("Network error. Please check your connection.", "Ağ hatası. Lütfen internet bağlantınızı kontrol edin.")
            }
            static var appleSignInFailed: String {
                L("Failed to sign in with Apple.", "Apple ile giriş yapılırken bir hata oluştu.")
            }
            static func loginFailed(_ detail: String) -> String {
                L("Sign in failed: \(detail)", "Giriş başarısız: \(detail)")
            }
            static func appleVerificationFailed(_ detail: String) -> String {
                L("Apple verification failed: \(detail)", "Apple doğrulaması başarısız: \(detail)")
            }
            static func deleteAccountFailed(_ detail: String) -> String {
                L("Account deletion failed: \(detail)", "Hesap silme başarısız: \(detail)")
            }
        }
    }

    // MARK: Common
    enum Common {
        static var analyzingMood: String { L("Analyzing your mood", "Ruh halin analiz ediliyor") }
        static var findingTracks: String { L("Finding the perfect tracks...", "En uygun parçalar bulunuyor...") }
        static var showNowPlayingAccessibility: String { L("Show now playing", "Çalan parçayı göster") }
        static var closeAccessibility: String { L("Close", "Kapat") }
        static var error: String { L("Error", "Hata") }
        static var ok: String { L("OK", "Tamam") }
    }

    // MARK: Networking / global errors
    enum Errors {
        static var noInternet: String { L("No internet connection.", "İnternet bağlantısı bulunamadı.") }
        static var sessionExpired: String {
            L("Your session has expired, please sign in again.", "Oturum süreniz doldu, lütfen tekrar giriş yapın.")
        }
        static var tooManyRequestsGeneral: String {
            L("Too many requests. Please wait a moment and try again.",
              "Çok fazla istek yapıldı. Lütfen biraz bekleyip tekrar deneyin.")
        }
        static func tooManyRequestsCountdown(seconds: Int) -> String {
            L("Too many requests. Please try again in \(seconds) seconds.",
              "Çok fazla istek yapıldı. Lütfen \(seconds) saniye sonra tekrar deneyin.")
        }
        static var readyToRetry: String { L("You can try again now.", "Tekrar deneyebilirsiniz.") }
        static func serverError(code: Int) -> String {
            L("A server error occurred (Code: \(code)).", "Sunucu hatası oluştu (Kod: \(code)).")
        }
        static var decodingFailed: String {
            L("An error occurred while processing the data.", "Gelen veri işlenirken hata oluştu.")
        }
        static var unexpected: String { L("An unexpected error occurred.", "Beklenmeyen bir hata oluştu.") }
        static var firebaseAuthFailed: String {
            L("Authorization failed while sending the request to the Firebase provider.",
              "Firebase yetkilendirmesi başarısız oldu.")
        }
    }
}
