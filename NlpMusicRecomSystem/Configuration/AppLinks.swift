//
//  AppLinks.swift
//  NlpMusicRecomSystem
//
//  External links used by the app (legal pages hosted on public Notion pages).
//

import Foundation

enum AppLinks {

    // MARK: - Privacy Policy
    private static let privacyPolicyEN = URL(string: "https://southern-salt-540.notion.site/Reesona-Privacy-Policy-4146d95b9efa803f943fde78ec8d88f6?source=copy_link")!
    private static let privacyPolicyTR = URL(string: "https://southern-salt-540.notion.site/Reesona-Gizlilik-Politikas-4136d95b9efa80129715c4ddd6c314d5?source=copy_link")!

    // MARK: - Terms of Use
    private static let termsOfUseEN = URL(string: "https://southern-salt-540.notion.site/Reesona-Terms-of-Use-4146d95b9efa80a68854ce2a94bab8d3?source=copy_link")!
    private static let termsOfUseTR = URL(string: "https://southern-salt-540.notion.site/Reesona-Kullan-m-Ko-ullar-4146d95b9efa80cdb9dce2d3c8504d71?source=copy_link")!

    // MARK: - Contact & Support
    private static let contactSupportEN = URL(string: "https://southern-salt-540.notion.site/Reesona-Support-and-Contact-4146d95b9efa8004928ffc120649cd41?source=copy_link")!
    private static let contactSupportTR = URL(string: "https://southern-salt-540.notion.site/Reesona-Destek-ve-Iletisim-4146d95b9efa80cb98a0f919c774d2d2?source=copy_link")!

    // MARK: - KVKK (Single link for both languages)
    static let kvkk = URL(string: "https://southern-salt-540.notion.site/Reesona-KVKK-4146d95b9efa80888759d2d1fa070e3a?source=copy_link")!

    // MARK: - Third-party AI (Google Gemini)
    static let geminiTerms = URL(string: "https://ai.google.dev/gemini-api/terms")!

    // MARK: - Localized Dynamic URLs

    static var privacyPolicy: URL {
        LanguageManager.shared.language == .tr ? privacyPolicyTR : privacyPolicyEN
    }

    static var termsOfUse: URL {
        LanguageManager.shared.language == .tr ? termsOfUseTR : termsOfUseEN
    }

    static var contactAndSupport: URL {
        LanguageManager.shared.language == .tr ? contactSupportTR : contactSupportEN
    }
}

