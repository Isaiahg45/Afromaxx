//
//  AfromaxxApp_AllInOne.swift
//  Afromaxx
//
//  Single-file build: entire app in one Swift file (iOS 17+).
//
//  SETUP — BEFORE RUNNING:
//  1. Paste your Supabase credentials into SupabaseConfig below
//  2. Deploy supabase/functions/generate-plan (it holds the OpenAI key; this app never does)
//  3. In Xcode, set a URL scheme "afromaxx" in Info.plist
//     (Target > Info > URL Types > add "afromaxx" as URL Scheme)
//

import SwiftUI
import Observation
import UIKit
import StoreKit
import Security

// MARK: - Supabase Config (paste your values)

enum SupabaseConfig {
    static let url: String = "https://bdenhjraaflcdphsezcb.supabase.co"
    static let anonKey: String = "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImJkZW5oanJhYWZsY2RwaHNlemNiIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NTcxMjY5ODAsImV4cCI6MjA3MjcwMjk4MH0.dO-pJpI9gnrHR80aXf-G10GC_5ZPrP9YGzzhPQ1cIUg"
}

// MARK: - Theme

enum AppTheme {
    static let background = Color(red: 13 / 255, green: 13 / 255, blue: 13 / 255)
    static let gold = Color(red: 201 / 255, green: 168 / 255, blue: 76 / 255)
    static let goldDark = Color(red: 120 / 255, green: 98 / 255, blue: 48 / 255)
    static let secondaryText = Color(white: 0.72)
    static let card = Color(white: 0.10)
    static let card2 = Color(white: 0.07)
    static let divider = Color(white: 0.18)
    static var goldGradient: LinearGradient {
        LinearGradient(colors: [gold, goldDark], startPoint: .top, endPoint: .bottom)
    }
}

struct GoldPrimaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 17, weight: .bold))
            .foregroundStyle(.black)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(AppTheme.goldGradient)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .opacity(configuration.isPressed ? 0.88 : 1.0)
            .scaleEffect(configuration.isPressed ? 0.99 : 1.0)
            .animation(.easeInOut(duration: 0.12), value: configuration.isPressed)
    }
}

// MARK: - App Flow

enum AppPhase: Hashable, Sendable {
    case splash, login, onboarding, planPaywall, planLoading, results, paywall, main, settings
}

enum OnboardingStep: Int, CaseIterable, Hashable, Sendable {
    case name = 1, dob, height, weight, ethnicity, inspiration, goal, anythingElse
    var stepIndex: Int { rawValue }
    var totalSteps: Int { Self.allCases.count }
    var next: OnboardingStep? { .init(rawValue: rawValue + 1) }
    var previous: OnboardingStep? { .init(rawValue: rawValue - 1) }
}

@Observable @MainActor
final class AppRouter {
    var phase: AppPhase = .splash
    var onboardingPath: [OnboardingStep] = []
    func goToOnboarding(resetPath: Bool = true) {
        if resetPath { onboardingPath = [] }
        withAnimation(.easeInOut(duration: 0.35)) { phase = .onboarding }
    }
    func goToSplash() { withAnimation(.easeInOut(duration: 0.35)) { phase = .splash } }
    func goToLogin() { withAnimation(.easeInOut(duration: 0.35)) { phase = .login } }
    func goToPlanPaywall() { withAnimation(.easeInOut(duration: 0.35)) { phase = .planPaywall } }
    func goToPlanLoading() { withAnimation(.easeInOut(duration: 0.35)) { phase = .planLoading } }
    func goToResults() { withAnimation(.easeInOut(duration: 0.35)) { phase = .results } }
    func goToPaywall() { withAnimation(.easeInOut(duration: 0.35)) { phase = .paywall } }
    func goToMain() { withAnimation(.easeInOut(duration: 0.35)) { phase = .main } }
    func goToSettings() { withAnimation(.easeInOut(duration: 0.35)) { phase = .settings } }
    func backOnboarding() { _ = onboardingPath.popLast() }
    func advanceOnboarding(from current: OnboardingStep) {
        guard let next = current.next else { return }
        onboardingPath.append(next)
    }
}

// MARK: - Models

@Observable @MainActor
final class OnboardingData {
    var dob: Date = Calendar.current.date(from: DateComponents(year: 2000, month: 1, day: 1)) ?? Date()
    enum HeightUnit: String, Codable, Hashable, Sendable, CaseIterable { case ftIn, cm }
    enum WeightUnit: String, Codable, Hashable, Sendable, CaseIterable { case lbs, kg }
    var heightUnit: HeightUnit = .ftIn
    var heightFeet: Int = 5
    var heightInches: Int = 8
    var heightCm: Int = 173
    var weightUnit: WeightUnit = .lbs
    var weightLbs: Int = 160
    var weightKg: Int = 73
    var name: String = ""
    var ethnicities: Set<String> = []   // multi-select
    var goals: Set<String> = []         // multi-select
    var inspiration: String = ""        // asset name of the chosen dream look, empty if skipped
    var anythingElse: String = ""       // freeform user input
    var ethnicityList: String { ethnicities.sorted().joined(separator: ", ") }
    var goalList: String { goals.sorted().joined(separator: ", ") }
    var firstName: String {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.split(separator: " ").first.map(String.init) ?? trimmed
    }
    var age: Int { Calendar.current.dateComponents([.year], from: dob, to: Date()).year ?? 0 }
    var heightDescription: String {
        switch heightUnit {
        case .ftIn: return "\(heightFeet) ft \(heightInches) in"
        case .cm: return "\(heightCm) cm"
        }
    }
    var weightDescription: String {
        switch weightUnit {
        case .lbs: return "\(weightLbs) lbs"
        case .kg: return "\(weightKg) kg"
        }
    }
    func reset() {
        dob = Calendar.current.date(from: DateComponents(year: 2000, month: 1, day: 1)) ?? Date()
        heightUnit = .ftIn; heightFeet = 5; heightInches = 8; heightCm = 173
        weightUnit = .lbs; weightLbs = 160; weightKg = 73
        name = ""; ethnicities = []; goals = []; inspiration = ""; anythingElse = ""
    }
}

struct WeeklyPlan: Codable, Hashable, Sendable, Identifiable {
    var id: Int { weekNumber }
    var weekNumber: Int
    var title: String
    var focus: String
    var actions: [String]
}

struct PlanResult: Codable, Hashable, Sendable {
    var overallScore: Double
    var skin: Double
    var hair: Double
    var grooming: Double
    var fitness: Double
    var style: Double
    var tier: String
    var overview: String
    var hairAdvice: String
    var skincareAdvice: String
    var recommendations: [String]
    var ninetyDayGoal: String?
    var weeklyPlan: [WeeklyPlan]?

    var tierEmoji: String {
        switch tier.lowercased() {
        case "strong": return "⭐"
        case "refining", "building": return "📈"
        default: return "🌱"
        }
    }
    var categories: [ScoreCategory] {
        [
            .init(name: "Skin", score: skin, emoji: "✨"),
            .init(name: "Hair", score: hair, emoji: "💈"),
            .init(name: "Grooming", score: grooming, emoji: "🪒"),
            .init(name: "Fitness", score: fitness, emoji: "💪"),
            .init(name: "Style", score: style, emoji: "👕")
        ]
    }
    var topImprovements: [Improvement] {
        Array(recommendations.prefix(3).enumerated()).map { idx, text in
            Improvement(rank: idx + 1, title: "Recommendation \(idx + 1)", description: text, impact: idx == 0 ? "High" : "Medium", timeframe: "2-8 weeks")
        }
    }
    var strengthHighlight: String {
        let best = categories.max(by: { $0.score < $1.score })?.name.lowercased() ?? "routine"
        return "Strongest area: your \(best). Build on it."
    }
}

struct ScoreCategory: Codable, Identifiable, Hashable, Sendable {
    var id: UUID = UUID()
    var name: String; var score: Double; var emoji: String
}
struct Improvement: Codable, Identifiable, Hashable, Sendable {
    var id: UUID = UUID()
    var rank: Int; var title: String; var description: String; var impact: String; var timeframe: String
}

// MARK: - Keychain Helper (tokens must never live in UserDefaults)

struct KeychainHelper {
    static func save(_ value: String, key: String) {
        let data = Data(value.utf8)
        let query: [CFString: Any] = [
            kSecClass: kSecClassGenericPassword,
            kSecAttrAccount: key,
            kSecValueData: data,
            kSecAttrAccessible: kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        ]
        SecItemDelete(query as CFDictionary)
        SecItemAdd(query as CFDictionary, nil)
    }
    static func read(key: String) -> String? {
        let query: [CFString: Any] = [
            kSecClass: kSecClassGenericPassword,
            kSecAttrAccount: key,
            kSecReturnData: true,
            kSecMatchLimit: kSecMatchLimitOne
        ]
        var result: AnyObject?
        guard SecItemCopyMatching(query as CFDictionary, &result) == errSecSuccess,
              let data = result as? Data else { return nil }
        return String(data: data, encoding: .utf8)
    }
    static func delete(key: String) {
        let query: [CFString: Any] = [kSecClass: kSecClassGenericPassword, kSecAttrAccount: key]
        SecItemDelete(query as CFDictionary)
    }
}

// MARK: - DataStore

@Observable @MainActor
final class DataStore {
    private let defaults = UserDefaults.standard
    private enum Keys {
        static let hasCompletedOnboarding = "hasCompletedOnboarding"
        static let lastAnalysisResult = "lastAnalysisResult"
        static let completedRoutineSteps = "completedRoutineSteps"
        static let isPro = "isPro"
        static let userEmail = "userEmail"
        static let accessToken = "supabaseAccessToken"
        static let refreshToken = "supabaseRefreshToken"
    }
    var hasCompletedOnboarding: Bool {
        get { defaults.bool(forKey: Keys.hasCompletedOnboarding) }
        set { defaults.set(newValue, forKey: Keys.hasCompletedOnboarding) }
    }
    var isPro: Bool {
        get {
            // Double-check: UserDefaults value must match Keychain-stored hash
            let udVal = defaults.bool(forKey: Keys.isPro)
            let kcHash = KeychainHelper.read(key: "afromaxx.ispro.verify")
            if udVal {
                // If UserDefaults says true but no Keychain confirmation exists, treat as false
                return kcHash == "verified"
            }
            return false
        }
        set {
            defaults.set(newValue, forKey: Keys.isPro)
            if newValue {
                KeychainHelper.save("verified", key: "afromaxx.ispro.verify")
            } else {
                KeychainHelper.delete(key: "afromaxx.ispro.verify")
            }
        }
    }
    var userEmail: String? {
        get { defaults.string(forKey: Keys.userEmail) }
        set { defaults.set(newValue, forKey: Keys.userEmail) }
    }
    var accessToken: String? {
        get { KeychainHelper.read(key: Keys.accessToken) }
        set {
            if let v = newValue { KeychainHelper.save(v, key: Keys.accessToken) }
            else { KeychainHelper.delete(key: Keys.accessToken) }
        }
    }
    var refreshToken: String? {
        get { KeychainHelper.read(key: Keys.refreshToken) }
        set {
            if let v = newValue { KeychainHelper.save(v, key: Keys.refreshToken) }
            else { KeychainHelper.delete(key: Keys.refreshToken) }
        }
    }
    var lastResult: PlanResult? = nil
    var completedRoutineSteps: Set<String> = []
    init() { load() }
    func load() {
        if let data = defaults.data(forKey: Keys.lastAnalysisResult) {
            lastResult = try? JSONDecoder().decode(PlanResult.self, from: data)
        }
        if let arr = defaults.array(forKey: Keys.completedRoutineSteps) as? [String] {
            completedRoutineSteps = Set(arr)
        }
    }
    func saveLastResult(_ result: PlanResult) {
        lastResult = result
        if let data = try? JSONEncoder().encode(result) { defaults.set(data, forKey: Keys.lastAnalysisResult) }
    }
    func clearLastResult() {
        lastResult = nil
        defaults.removeObject(forKey: Keys.lastAnalysisResult)
    }
    func toggleRoutineStep(_ key: String) {
        if completedRoutineSteps.contains(key) { completedRoutineSteps.remove(key) } else { completedRoutineSteps.insert(key) }
        defaults.set(Array(completedRoutineSteps), forKey: Keys.completedRoutineSteps)
    }
    func clearRoutineSteps() { completedRoutineSteps = []; defaults.removeObject(forKey: Keys.completedRoutineSteps) }

    // FULL WIPE — logout / reset everything
    func wipeAll() {
        defaults.removeObject(forKey: Keys.hasCompletedOnboarding)
        defaults.removeObject(forKey: Keys.lastAnalysisResult)
        defaults.removeObject(forKey: Keys.completedRoutineSteps)
        defaults.removeObject(forKey: Keys.isPro)
        KeychainHelper.delete(key: "afromaxx.ispro.verify")
        defaults.removeObject(forKey: Keys.userEmail)
        KeychainHelper.delete(key: Keys.accessToken)
        KeychainHelper.delete(key: Keys.refreshToken)
        lastResult = nil
        completedRoutineSteps = []
    }
}

// MARK: - Auth Service (Supabase email/password)

enum AuthError: Error, LocalizedError {
    case notConfigured, cancelled, invalidCallback, networkError(String)
    var errorDescription: String? {
        switch self {
        case .notConfigured: return "Supabase is not configured. Add your URL and anon key in SupabaseConfig."
        case .cancelled: return "Sign-in cancelled."
        case .invalidCallback: return "Invalid callback URL."
        case .networkError(let m): return m
        }
    }
}

@MainActor
final class AuthService: NSObject {
    static let shared = AuthService()
    private func fetchUserEmail(accessToken: String) async throws -> String? {
        guard let url = URL(string: "\(SupabaseConfig.url)/auth/v1/user") else { return nil }
        var req = URLRequest(url: url)
        req.setValue("Bearer \(accessToken)", forHTTPHeaderField: "Authorization")
        req.setValue(SupabaseConfig.anonKey, forHTTPHeaderField: "apikey")
        let (data, _) = try await URLSession.shared.data(for: req)
        guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return nil }
        return json["email"] as? String
    }

    func signInWithEmail(email: String, password: String) async throws -> (accessToken: String, refreshToken: String, email: String?) {
        guard !SupabaseConfig.url.isEmpty, !SupabaseConfig.anonKey.isEmpty,
              !SupabaseConfig.url.contains("YOUR-PROJECT-REF"),
              !SupabaseConfig.anonKey.contains("YOUR-SUPABASE-ANON-KEY") else { throw AuthError.notConfigured }
        guard let url = URL(string: "\(SupabaseConfig.url)/auth/v1/token?grant_type=password") else { throw AuthError.invalidCallback }
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.setValue(SupabaseConfig.anonKey, forHTTPHeaderField: "apikey")
        let body: [String: Any] = ["email": email, "password": password]
        req.httpBody = try JSONSerialization.data(withJSONObject: body)
        let (data, response) = try await URLSession.shared.data(for: req)
        guard let http = response as? HTTPURLResponse else { throw AuthError.networkError("No response") }
        if !(200...299).contains(http.statusCode) {
            let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
            let msg = (json?["msg"] as? String) ?? (json?["error_description"] as? String) ?? "Sign-in failed (HTTP \(http.statusCode))"
            throw AuthError.networkError(msg)
        }
        guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let access = json["access_token"] as? String,
              let refresh = json["refresh_token"] as? String else { throw AuthError.networkError("Invalid response") }
        let userObj = json["user"] as? [String: Any]
        let userEmail = userObj?["email"] as? String ?? email
        return (access, refresh, userEmail)
    }

    func signUpWithEmail(email: String, password: String) async throws -> (accessToken: String, refreshToken: String, email: String?) {
        guard !SupabaseConfig.url.isEmpty, !SupabaseConfig.anonKey.isEmpty,
              !SupabaseConfig.url.contains("YOUR-PROJECT-REF"),
              !SupabaseConfig.anonKey.contains("YOUR-SUPABASE-ANON-KEY") else { throw AuthError.notConfigured }
        guard let url = URL(string: "\(SupabaseConfig.url)/auth/v1/signup") else { throw AuthError.invalidCallback }
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.setValue(SupabaseConfig.anonKey, forHTTPHeaderField: "apikey")
        let body: [String: Any] = ["email": email, "password": password]
        req.httpBody = try JSONSerialization.data(withJSONObject: body)
        let (data, response) = try await URLSession.shared.data(for: req)
        guard let http = response as? HTTPURLResponse else { throw AuthError.networkError("No response") }
        if !(200...299).contains(http.statusCode) {
            let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
            let msg = (json?["msg"] as? String) ?? (json?["error_description"] as? String) ?? "Sign-up failed (HTTP \(http.statusCode))"
            throw AuthError.networkError(msg)
        }
        let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
        if let access = json?["access_token"] as? String, let refresh = json?["refresh_token"] as? String {
            let userObj = json?["user"] as? [String: Any]
            let userEmail = userObj?["email"] as? String ?? email
            return (access, refresh, userEmail)
        } else {
            throw AuthError.networkError("Check your email to confirm your account, then sign in.")
        }
    }

    /// Swap the refresh token for a new access token (access tokens last an hour).
    func refreshSession(refreshToken: String) async throws -> (accessToken: String, refreshToken: String) {
        guard let url = URL(string: "\(SupabaseConfig.url)/auth/v1/token?grant_type=refresh_token") else { throw AuthError.invalidCallback }
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.setValue(SupabaseConfig.anonKey, forHTTPHeaderField: "apikey")
        req.httpBody = try JSONSerialization.data(withJSONObject: ["refresh_token": refreshToken])
        let (data, response) = try await URLSession.shared.data(for: req)
        guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let access = json["access_token"] as? String,
              let refresh = json["refresh_token"] as? String else {
            throw AuthError.networkError("Your session has expired. Please log in again.")
        }
        return (access, refresh)
    }

    private static func isURLSchemeRegistered(_ scheme: String) -> Bool {
        guard let urlTypes = Bundle.main.object(forInfoDictionaryKey: "CFBundleURLTypes") as? [[String: Any]] else { return false }
        for entry in urlTypes {
            guard let schemes = entry["CFBundleURLSchemes"] as? [String] else { continue }
            if schemes.contains(where: { $0.caseInsensitiveCompare(scheme) == .orderedSame }) { return true }
        }
        return false
    }

    func signOut(accessToken: String?) async {
        guard let token = accessToken,
              let url = URL(string: "\(SupabaseConfig.url)/auth/v1/logout") else { return }
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        req.setValue(SupabaseConfig.anonKey, forHTTPHeaderField: "apikey")
        _ = try? await URLSession.shared.data(for: req)
    }
}


// MARK: - In-App Purchase Service (StoreKit 2)
//
//  SETUP:
//  1. In App Store Connect → Your App → Subscriptions → create a Subscription Group
//  2. Add two products:
//       Product ID: com.afromaxx.app.weekly   → $3.99/week
//       Product ID: com.afromaxx.app.monthly  → $12.99/month
//  3. Replace the product ID strings below if you chose different IDs
//  4. In Xcode: Signing & Capabilities → + Capability → In-App Purchase
//  5. To test: use a Sandbox tester account (App Store Connect → Users & Access → Sandbox Testers)

@Observable @MainActor
final class IAPService {
    static let shared = IAPService()

    // ── Paste your actual App Store Connect product IDs here ──────────────
    static let weeklyID  = "com.afromaxx.app.weekly"
    static let monthlyID = "com.afromaxx.app.monthly"
    // ──────────────────────────────────────────────────────────────────────

    var products: [Product] = []
    var isLoading = false
    var errorMessage: String?
    nonisolated(unsafe) private var transactionListener: Task<Void, Error>?

    init() {
        transactionListener = listenForTransactions()
        Task { await loadProducts() }
    }
    deinit { transactionListener?.cancel() }

    func loadProducts() async {
        isLoading = true
        defer { isLoading = false }
        do {
            products = try await Product.products(for: [Self.weeklyID, Self.monthlyID])
            products.sort { $0.price < $1.price }
        } catch {
            errorMessage = "Could not load products: \(error.localizedDescription)"
        }
    }

    func purchase(_ product: Product) async throws -> Bool {
        let result = try await product.purchase()
        switch result {
        case .success(let verification):
            let transaction = try checkVerified(verification)
            await transaction.finish()
            return true
        case .userCancelled:
            return false
        case .pending:
            errorMessage = "Purchase is pending approval."
            return false
        @unknown default:
            return false
        }
    }

    func restorePurchases() async throws -> Bool {
        try await AppStore.sync()
        for await result in Transaction.currentEntitlements {
            if let tx = try? checkVerified(result), tx.productType == .autoRenewable {
                await tx.finish()
                return true
            }
        }
        return false
    }

    func checkEntitlement() async -> Bool {
        for await result in Transaction.currentEntitlements {
            if let tx = try? checkVerified(result),
               tx.productType == .autoRenewable,
               [Self.weeklyID, Self.monthlyID].contains(tx.productID) {
                return true
            }
        }
        return false
    }

    private func checkVerified<T>(_ result: VerificationResult<T>) throws -> T {
        switch result {
        case .unverified(_, let error): throw error
        case .verified(let value): return value
        }
    }

    private func listenForTransactions() -> Task<Void, Error> {
        Task.detached {
            for await result in Transaction.updates {
                if case .verified(let tx) = result { await tx.finish() }
            }
        }
    }

    var weeklyProduct: Product? { products.first { $0.id == Self.weeklyID } }
    var monthlyProduct: Product? { products.first { $0.id == Self.monthlyID } }
    func displayPrice(for id: String) -> String {
        products.first(where: { $0.id == id })?.displayPrice ?? (id == Self.weeklyID ? "$3.99" : "$12.99")
    }
}

// MARK: - Input Validation & Client-Side Rate Limiting

enum ValidationError: Error, LocalizedError {
    case tooLong(field: String, max: Int)
    case tooShort(field: String, min: Int)
    case invalidEmail
    case invalidCharacters(field: String)
    case rateLimited(retryAfter: TimeInterval)
    var errorDescription: String? {
        switch self {
        case .tooLong(let f, let m): return "\(f) must be \(m) characters or fewer."
        case .tooShort(let f, let m): return "\(f) must be at least \(m) characters."
        case .invalidEmail: return "Please enter a valid email address."
        case .invalidCharacters(let f): return "\(f) contains invalid characters."
        case .rateLimited(let t): return "Too many attempts. Please wait \(Int(t)) seconds."
        }
    }
}

struct InputValidator {
    // Limits
    static let maxNameLength       = 50
    static let maxEmailLength      = 254   // RFC 5321
    static let maxPasswordLength   = 128
    static let maxFreeTextLength   = 500   // "anything else" field
    static let minPasswordLength   = 8

    static func name(_ value: String) throws -> String {
        let v = value.trimmingCharacters(in: .whitespacesAndNewlines)
        if v.count < 1 { throw ValidationError.tooShort(field: "Name", min: 1) }
        if v.count > maxNameLength { throw ValidationError.tooLong(field: "Name", max: maxNameLength) }
        // Allow letters, spaces, hyphens, apostrophes only
        let allowed = CharacterSet.letters.union(.init(charactersIn: " '-"))
        guard v.unicodeScalars.allSatisfy({ allowed.contains($0) }) else {
            throw ValidationError.invalidCharacters(field: "Name")
        }
        return v
    }

    static func email(_ value: String) throws -> String {
        let v = value.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if v.count > maxEmailLength { throw ValidationError.tooLong(field: "Email", max: maxEmailLength) }
        // Basic RFC-compliant pattern
        let pattern = #"^[a-zA-Z0-9._%+\-]+@[a-zA-Z0-9.\-]+\.[a-zA-Z]{2,}$"#
        guard v.range(of: pattern, options: .regularExpression) != nil else {
            throw ValidationError.invalidEmail
        }
        return v
    }

    static func password(_ value: String) throws -> String {
        if value.count < minPasswordLength { throw ValidationError.tooShort(field: "Password", min: minPasswordLength) }
        if value.count > maxPasswordLength { throw ValidationError.tooLong(field: "Password", max: maxPasswordLength) }
        return value
    }

    static func freeText(_ value: String, field: String = "Note") throws -> String {
        let v = value.trimmingCharacters(in: .whitespacesAndNewlines)
        if v.count > maxFreeTextLength { throw ValidationError.tooLong(field: field, max: maxFreeTextLength) }
        // Strip control characters
        return v.unicodeScalars
            .filter { !($0.value < 32 && $0.value != 10 && $0.value != 13) }
            .reduce("") { $0 + String($1) }
    }
}

// Client-side rate limiter — prevents hammering auth endpoints
actor ClientRateLimiter {
    static let auth = ClientRateLimiter(maxAttempts: 5, windowSeconds: 60)
    static let plan = ClientRateLimiter(maxAttempts: 3, windowSeconds: 300)

    private let maxAttempts: Int
    private let windowSeconds: TimeInterval
    private var attempts: [Date] = []

    init(maxAttempts: Int, windowSeconds: TimeInterval) {
        self.maxAttempts = maxAttempts
        self.windowSeconds = windowSeconds
    }

    func attempt() throws {
        let now = Date()
        attempts = attempts.filter { now.timeIntervalSince($0) < windowSeconds }
        if attempts.count >= maxAttempts {
            let oldest = attempts.first!
            let retryAfter = windowSeconds - now.timeIntervalSince(oldest)
            throw ValidationError.rateLimited(retryAfter: max(1, retryAfter))
        }
        attempts.append(now)
    }

    func reset() { attempts = [] }
}

// MARK: - Plan Service

enum PlanServiceError: Error, LocalizedError {
    case notSignedIn, badResponse, server(String)
    var errorDescription: String? {
        switch self {
        case .notSignedIn: return "Please log in to build your plan."
        case .badResponse: return "Unexpected server response. Please try again."
        case .server(let message): return message
        }
    }
}

/// Asks our Supabase function for a plan. The prompt and the OpenAI key live there.
@MainActor
final class PlanService {
    static let shared = PlanService()

    private struct PlanRequest: Encodable {
        let firstName: String
        let age: Int
        let height: String
        let weight: String
        let ethnicities: [String]
        let goals: [String]
        let inspiration: String
        let notes: String
    }

    func generatePlan(for user: OnboardingData, store: DataStore) async throws -> PlanResult {
        guard let accessToken = store.accessToken else { throw PlanServiceError.notSignedIn }
        let body = try JSONEncoder().encode(PlanRequest(
            firstName: user.firstName,
            age: user.age,
            height: user.heightDescription,
            weight: user.weightDescription,
            ethnicities: user.ethnicities.sorted(),
            goals: user.goals.sorted(),
            inspiration: DreamLook.named(user.inspiration)?.name ?? "",
            notes: user.anythingElse
        ))

        var (data, status) = try await send(body, accessToken: accessToken)
        if status == 401, let refreshToken = store.refreshToken {
            let session = try await AuthService.shared.refreshSession(refreshToken: refreshToken)
            store.accessToken = session.accessToken
            store.refreshToken = session.refreshToken
            (data, status) = try await send(body, accessToken: session.accessToken)
        }

        guard (200...299).contains(status) else {
            let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
            throw PlanServiceError.server(json?["error"] as? String ?? "Could not build your plan. Please try again.")
        }
        do { return try JSONDecoder().decode(PlanResult.self, from: data) }
        catch { throw PlanServiceError.badResponse }
    }

    private func send(_ body: Data, accessToken: String) async throws -> (Data, Int) {
        guard let url = URL(string: "\(SupabaseConfig.url)/functions/v1/generate-plan") else { throw PlanServiceError.badResponse }
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.timeoutInterval = 120
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.setValue(SupabaseConfig.anonKey, forHTTPHeaderField: "apikey")
        req.setValue("Bearer \(accessToken)", forHTTPHeaderField: "Authorization")
        req.httpBody = body
        let (data, response) = try await URLSession.shared.data(for: req)
        guard let http = response as? HTTPURLResponse else { throw PlanServiceError.badResponse }
        return (data, http.statusCode)
    }
}

// MARK: - App Entry

@main
struct AfromaxxApp_AllInOne: App {
    var body: some Scene {
        WindowGroup { RootView() }
    }
}

struct RootView: View {
    @State private var router = AppRouter()
    @State private var dataStore = DataStore()
    @State private var onboardingData = OnboardingData()

    var body: some View {
        Group {
            switch router.phase {
            case .splash: SplashView()
            case .login: LoginView()
            case .onboarding: OnboardingContainerView()
            case .planPaywall: PlanPaywallView()
            case .planLoading: PlanLoadingView()
            case .results:
                if let result = dataStore.lastResult { ResultsView(result: result) }
                else { ResultsEmptyFallbackView() }
            case .paywall: PaywallView()
            case .main: MainTabView()
            case .settings: SettingsView()
            }
        }
        .environment(router)
        .environment(dataStore)
        .environment(onboardingData)
        .preferredColorScheme(.dark)
        // StoreKit handles payments natively — no deep link needed
        // Entitlement check on launch
        .task {
            let active = await IAPService.shared.checkEntitlement()
            #if DEBUG
            if active { dataStore.isPro = true } // keeps "Skip payment" working while testing
            #else
            dataStore.isPro = active // also turns Pro off when a subscription ends
            #endif
        }
    }
}

// MARK: - Splash

struct SplashView: View {
    @Environment(AppRouter.self) private var router
    @Environment(DataStore.self) private var store
    @State private var fadeIn = false
    @State private var pulse = false

    var body: some View {
        ZStack {
            AppTheme.background.ignoresSafeArea()
            VStack(spacing: 0) {
                Spacer(minLength: 32)
                Image("AfromaxxLogo")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 120, height: 120)
                    .shadow(color: .black.opacity(0.55), radius: 20, x: 0, y: 12)
                    .scaleEffect(pulse ? 1.02 : 0.98)
                    .opacity(fadeIn ? 1 : 0)
                Text("Afromaxx")
                    .font(.system(size: 38, weight: .bold, design: .rounded))
                    .foregroundStyle(AppTheme.gold)
                    .padding(.top, 22)
                    .opacity(fadeIn ? 1 : 0)
                Group {
                    Text("The ")
                        .foregroundStyle(.white)
                    + Text("#1 grooming and fitness app")
                        .foregroundStyle(AppTheme.gold)
                        .fontWeight(.semibold)
                    + Text(" for Black and ethnic people.")
                        .foregroundStyle(.white)
                }
                .font(.system(size: 16))
                .multilineTextAlignment(.center)
                .padding(.horizontal, 28)
                .padding(.top, 8)
                .opacity(fadeIn ? 1 : 0)
                Spacer(minLength: 24)
                VStack(spacing: 12) {
                    Button {
                        if store.accessToken != nil && store.hasCompletedOnboarding {
                            router.goToMain()
                        } else if store.accessToken != nil {
                            router.goToOnboarding(resetPath: true)
                        } else {
                            router.goToLogin()
                        }
                    } label: { Text("Get Started") }
                    .buttonStyle(GoldPrimaryButtonStyle())
                    Button {
                        router.goToLogin()
                    } label: {
                        Text("Login")
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundStyle(AppTheme.gold)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 16)
                            .background(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(AppTheme.gold.opacity(0.75), lineWidth: 1.2))
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 50)
            }
        }
        .task {
            withAnimation(.easeOut(duration: 0.6)) { fadeIn = true }
            withAnimation(.easeInOut(duration: 1.2).repeatForever(autoreverses: true)) { pulse = true }
        }
    }
}

// MARK: - Login (Email/Password)

struct LoginView: View {
    @Environment(AppRouter.self) private var router
    @Environment(DataStore.self) private var store
    @State private var mode: LoginMode = .signIn
    @State private var email: String = ""
    @State private var password: String = ""
    @State private var isLoading = false
    @State private var showError = false
    @State private var errorText = ""
    @State private var showSuccess = false
    @State private var successText = ""

    enum LoginMode { case signIn, signUp }

    var body: some View {
        ZStack(alignment: .topLeading) {
            AppTheme.background.ignoresSafeArea()
            ScrollView {
                VStack(spacing: 18) {
                    Spacer(minLength: 50)
                    Image("AfromaxxLogo")
                        .resizable().scaledToFit().frame(width: 80, height: 80)
                    Text(mode == .signIn ? "Welcome back" : "Create your account")
                        .font(.system(size: 28, weight: .heavy, design: .rounded))
                        .foregroundStyle(.white)
                    Text("Log in to build your personalized 12-week plan.")
                        .font(.system(size: 14))
                        .foregroundStyle(AppTheme.secondaryText)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 28)
                    HStack(spacing: 0) {
                        modeTab("Sign In", isSelected: mode == .signIn) { mode = .signIn }
                        modeTab("Sign Up", isSelected: mode == .signUp) { mode = .signUp }
                    }
                    .background(Color.white.opacity(0.06))
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .padding(.horizontal, 24)
                    .padding(.top, 8)
                    VStack(spacing: 12) {
                        TextField("Email", text: $email)
                            .textContentType(.emailAddress)
                            .keyboardType(.emailAddress)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                            .submitLabel(.next)
                            .foregroundStyle(.white)
                            .padding(14)
                            .background(AppTheme.card)
                            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                        SecureField("Password", text: $password)
                            .textContentType(.password)
                            .submitLabel(.go)
                            .foregroundStyle(.white)
                            .padding(14)
                            .background(AppTheme.card)
                            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                        Button {
                            Task { await emailAuth() }
                        } label: {
                            HStack(spacing: 10) {
                                if isLoading { ProgressView().tint(.black) }
                                Text(isLoading ? "Please wait..." : (mode == .signIn ? "Sign In" : "Create Account"))
                            }
                        }
                        .buttonStyle(GoldPrimaryButtonStyle())
                        .disabled(isLoading || email.isEmpty || password.isEmpty)
                        .opacity((isLoading || email.isEmpty || password.isEmpty) ? 0.5 : 1)
                    }
                    .padding(.horizontal, 24)
                    .padding(.top, 4)
                    Text("By continuing you agree to our Terms and Privacy Policy.")
                        .font(.caption)
                        .foregroundStyle(AppTheme.secondaryText)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 32)
                        .padding(.top, 8)
                        .padding(.bottom, 30)
                }
            }
            Button {
                router.goToSplash()
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: 36, height: 36)
                    .background(Color.white.opacity(0.08))
                    .clipShape(Circle())
            }
            .padding(.top, 14).padding(.leading, 14)
        }
        .alert("Error", isPresented: $showError) { Button("OK", role: .cancel) { } } message: { Text(errorText) }
        .alert("Check your email", isPresented: $showSuccess) { Button("OK", role: .cancel) { mode = .signIn } } message: { Text(successText) }
    }

    private func modeTab(_ title: String, isSelected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(isSelected ? .black : .white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
                .background(isSelected ? AppTheme.gold : Color.clear)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    private func emailAuth() async {
        isLoading = true
        defer { isLoading = false }
        do {
            // Rate limiting
            try await ClientRateLimiter.auth.attempt()
            // Validate inputs
            let cleanEmail = try InputValidator.email(email)
            let cleanPassword = try InputValidator.password(password)
            let result: (accessToken: String, refreshToken: String, email: String?)
            if mode == .signIn {
                result = try await AuthService.shared.signInWithEmail(email: cleanEmail, password: cleanPassword)
            } else {
                result = try await AuthService.shared.signUpWithEmail(email: cleanEmail, password: cleanPassword)
            }
            await ClientRateLimiter.auth.reset()
            store.accessToken = result.accessToken
            store.refreshToken = result.refreshToken
            store.userEmail = result.email
            if store.hasCompletedOnboarding { router.goToMain() } else { router.goToOnboarding(resetPath: true) }
        } catch AuthError.networkError(let msg) where msg.contains("Check your email") {
            successText = msg; showSuccess = true
        } catch {
            errorText = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription; showError = true
        }
    }

}

// MARK: - Onboarding Container

struct OnboardingContainerView: View {
    @Environment(AppRouter.self) private var router
    var body: some View {
        @Bindable var router = router
        NavigationStack(path: $router.onboardingPath) {
            Step1_NameView()
                .navigationBarBackButtonHidden(true)
                .navigationDestination(for: OnboardingStep.self) { step in
                    switch step {
                    case .name: Step1_NameView()
                    case .dob: Step2_DOBView()
                    case .height: Step3_HeightView()
                    case .weight: Step4_WeightView()
                    case .ethnicity: Step5_EthnicityView()
                    case .inspiration: Step6_DreamLookView()
                    case .goal: Step7_GoalView()
                    case .anythingElse: Step8_AnythingElseView()
                    }
                }
        }
    }
}

struct OnboardingScaffold<Content: View>: View {
    let step: OnboardingStep
    let title: String
    let subtitle: String?
    let content: Content
    let continueTitle: String
    let continueEnabled: Bool
    let onContinue: () -> Void
    let showBack: Bool
    let onBack: () -> Void

    init(step: OnboardingStep, title: String, subtitle: String? = nil, continueTitle: String = "Continue →", continueEnabled: Bool = true, showBack: Bool = true, onBack: @escaping () -> Void, onContinue: @escaping () -> Void, @ViewBuilder content: () -> Content) {
        self.step = step; self.title = title; self.subtitle = subtitle
        self.continueTitle = continueTitle; self.continueEnabled = continueEnabled
        self.onContinue = onContinue; self.showBack = showBack; self.onBack = onBack
        self.content = content()
    }

    var body: some View {
        ZStack(alignment: .bottom) {
            AppTheme.background.ignoresSafeArea()
            VStack(spacing: 0) {
                topBar.padding(.horizontal, 16).padding(.top, 12)
                header.padding(.horizontal, 20).padding(.top, 18)
                content.padding(.horizontal, 20).padding(.top, 22)
                Spacer(minLength: 18)
                Button(action: onContinue) { Text(continueTitle) }
                    .buttonStyle(GoldPrimaryButtonStyle())
                    .disabled(!continueEnabled)
                    .opacity(continueEnabled ? 1 : 0.45)
                    .padding(.horizontal, 20)
                    .padding(.bottom, 18)
            }
        }
        .toolbar(.hidden, for: .navigationBar)
    }

    private var topBar: some View {
        VStack(spacing: 10) {
            HStack {
                if showBack {
                    Button(action: onBack) {
                        Image(systemName: "arrow.left")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(.white)
                            .frame(width: 34, height: 34)
                            .background(Color.white.opacity(0.08))
                            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                    }
                } else { Color.clear.frame(width: 34, height: 34) }
                Spacer()
            }
            progressBar
        }
    }

    private var progressBar: some View {
        GeometryReader { geo in
            let pct = max(0, min(1, CGFloat(step.stepIndex) / CGFloat(step.totalSteps)))
            ZStack(alignment: .leading) {
                Capsule().fill(AppTheme.divider.opacity(0.6))
                Capsule().fill(AppTheme.gold).frame(width: geo.size.width * pct)
            }
        }
        .frame(height: 4)
    }

    private var header: some View {
        VStack(spacing: 10) {
            Text("STEP \(step.stepIndex) OF \(step.totalSteps)")
                .font(.caption.weight(.semibold)).foregroundStyle(AppTheme.gold)
            Text(title)
                .font(.system(size: 40, weight: .heavy, design: .rounded))
                .foregroundStyle(.white).multilineTextAlignment(.center).lineLimit(3)
            if let subtitle {
                Text(subtitle).font(.system(size: 15)).foregroundStyle(AppTheme.secondaryText).multilineTextAlignment(.center)
            }
        }
    }
}

struct Step1_NameView: View {
    @Environment(AppRouter.self) private var router
    @Environment(OnboardingData.self) private var data
    @FocusState private var focused: Bool

    var body: some View {
        @Bindable var data = data
        OnboardingScaffold(
            step: .name,
            title: "What's your name?",
            subtitle: "We'll personalize your plan with your name throughout.",
            continueEnabled: !data.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
            showBack: true,
            onBack: { router.goToSplash() },
            onContinue: {
                if let clean = try? InputValidator.name(data.name) {
                    data.name = clean
                }
                router.advanceOnboarding(from: .name)
            }
        ) {
            VStack(spacing: 16) {
                TextField("First name", text: $data.name)
                    .textContentType(.givenName)
                    .autocorrectionDisabled()
                    .submitLabel(.done)
                    .focused($focused)
                    .font(.system(size: 22, weight: .semibold))
                    .foregroundStyle(.white)
                    .padding(18)
                    .background(AppTheme.card)
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .stroke(focused ? AppTheme.gold : Color.clear, lineWidth: 1.5)
                    )
                Text("Just your first name is fine.")
                    .font(.caption)
                    .foregroundStyle(AppTheme.secondaryText)
            }
            .onAppear { DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) { focused = true } }
        }
    }
}

struct Step2_DOBView: View {
    @Environment(AppRouter.self) private var router
    @Environment(OnboardingData.self) private var data
    private let years = Array(1930...2012)
    private let months = Calendar.current.monthSymbols
    private let days = Array(1...31)
    @State private var monthIndex = 0
    @State private var day = 1
    @State private var year = 2000
    var body: some View {
        OnboardingScaffold(step: .dob, title: "When were you born?", subtitle: "So your plan fits your age.", continueEnabled: true, onBack: { router.backOnboarding() }, onContinue: {
            let comps = DateComponents(year: year, month: monthIndex + 1, day: day)
            data.dob = Calendar.current.date(from: comps) ?? data.dob
            router.advanceOnboarding(from: .dob)
        }) {
            HStack(spacing: 18) {
                wheelPicker(title: "MONTH", selection: $monthIndex, values: Array(0..<months.count)) { Text(months[$0]) }
                wheelPicker(title: "DAY", selection: $day, values: days) { Text("\($0)") }
                wheelPicker(title: "YEAR", selection: $year, values: years) { Text(String(format: "%d", $0)) }
            }
            .onAppear {
                let comps = Calendar.current.dateComponents([.year, .month, .day], from: data.dob)
                year = comps.year ?? 2000
                monthIndex = max(0, (comps.month ?? 1) - 1)
                day = comps.day ?? 1
            }
        }
    }
    private func wheelPicker<T: Hashable, Row: View>(title: String, selection: Binding<T>, values: [T], @ViewBuilder row: @escaping (T) -> Row) -> some View {
        VStack(spacing: 10) {
            Text(title).font(.caption.weight(.semibold)).foregroundStyle(AppTheme.secondaryText)
            Picker("", selection: selection) { ForEach(values, id: \.self) { v in row(v).tag(v) } }
                .pickerStyle(.wheel).frame(maxWidth: .infinity).clipped().tint(AppTheme.gold)
                .background(AppTheme.card2).clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(AppTheme.gold.opacity(0.35), lineWidth: 1))
        }
    }
}

struct Step3_HeightView: View {
    @Environment(AppRouter.self) private var router
    @Environment(OnboardingData.self) private var data
    private let feet = Array(4...7)
    private let inches = Array(0...11)
    private let cms = Array(140...220)
    var body: some View {
        @Bindable var data = data
        OnboardingScaffold(step: .height, title: "How tall are you?", subtitle: "Used to set your fitness targets.", onBack: { router.backOnboarding() }, onContinue: { router.advanceOnboarding(from: .height) }) {
            unitToggle(selected: data.heightUnit == .ftIn ? 0 : 1, left: "ft/in", right: "cm") { data.heightUnit = ($0 == 0) ? .ftIn : .cm }
            if data.heightUnit == .ftIn {
                HStack(spacing: 18) {
                    VStack(spacing: 10) {
                        Text("FEET").font(.caption.weight(.semibold)).foregroundStyle(AppTheme.secondaryText)
                        Picker("", selection: $data.heightFeet) { ForEach(feet, id: \.self) { Text("\($0) ft").tag($0) } }
                            .pickerStyle(.wheel).tint(AppTheme.gold).background(AppTheme.card2).clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    }
                    VStack(spacing: 10) {
                        Text("INCHES").font(.caption.weight(.semibold)).foregroundStyle(AppTheme.secondaryText)
                        Picker("", selection: $data.heightInches) { ForEach(inches, id: \.self) { Text("\($0) in").tag($0) } }
                            .pickerStyle(.wheel).tint(AppTheme.gold).background(AppTheme.card2).clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    }
                }
            } else {
                VStack(spacing: 10) {
                    Text("CENTIMETERS").font(.caption.weight(.semibold)).foregroundStyle(AppTheme.secondaryText)
                    Picker("", selection: $data.heightCm) { ForEach(cms, id: \.self) { Text("\($0) cm").tag($0) } }
                        .pickerStyle(.wheel).tint(AppTheme.gold).background(AppTheme.card2).clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                }
            }
        }
    }
}

struct Step4_WeightView: View {
    @Environment(AppRouter.self) private var router
    @Environment(OnboardingData.self) private var data
    private let lbs = Array(90...800)
    private let kgs = Array(40...360)
    var body: some View {
        @Bindable var data = data
        OnboardingScaffold(step: .weight, title: "What's your weight?", subtitle: "Used to build your custom plan.", onBack: { router.backOnboarding() }, onContinue: { router.advanceOnboarding(from: .weight) }) {
            unitToggle(selected: data.weightUnit == .lbs ? 0 : 1, left: "lbs", right: "kg") { data.weightUnit = ($0 == 0) ? .lbs : .kg }
            if data.weightUnit == .lbs {
                Picker("", selection: $data.weightLbs) { ForEach(lbs, id: \.self) { Text("\($0) lb").tag($0) } }
                    .pickerStyle(.wheel).tint(AppTheme.gold).background(AppTheme.card2).clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            } else {
                Picker("", selection: $data.weightKg) { ForEach(kgs, id: \.self) { Text("\($0) kg").tag($0) } }
                    .pickerStyle(.wheel).tint(AppTheme.gold).background(AppTheme.card2).clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            }
        }
    }
}

struct Step5_EthnicityView: View {
    @Environment(AppRouter.self) private var router
    @Environment(OnboardingData.self) private var data
    private struct EthOption: Hashable { let title: String; let detail: String; let symbol: String; let color: Color }
    private let options: [EthOption] = [
        .init(title: "African American / US Black",         detail: "West African heritage, born in the US",  symbol: "person.fill",              color: .blue),
        .init(title: "Caribbean (Jamaican, Haitian, etc.)", detail: "Afro-Caribbean heritage",                symbol: "sun.max.fill",             color: .orange),
        .init(title: "West African (Nigerian, Ghanaian…)",  detail: "Direct continental African heritage",    symbol: "globe.africa.europe.fill",  color: .green),
        .init(title: "East African (Ethiopian, Somali…)",   detail: "Horn of Africa heritage",                symbol: "globe.africa.europe.fill",  color: .teal),
        .init(title: "Afro-Latino / Hispanic",              detail: "Black Latino heritage",                  symbol: "globe.americas.fill",       color: .purple),
        .init(title: "Mixed / Biracial",                    detail: "Black + another heritage",               symbol: "sparkles",                  color: .yellow),
        .init(title: "European / Caucasian",                detail: "White / European heritage",              symbol: "globe.europe.africa.fill",  color: .cyan),
        .init(title: "Asian (East / Southeast Asian)",      detail: "Chinese, Korean, Japanese, Filipino…",  symbol: "globe.asia.australia.fill", color: .mint),
        .init(title: "South Asian (Indian, Pakistani…)",   detail: "Indian subcontinent heritage",           symbol: "globe.asia.australia.fill", color: .indigo),
        .init(title: "Other",                               detail: "Tell us in profile settings later",      symbol: "ellipsis.circle.fill",      color: .gray)
    ]
    var body: some View {
        OnboardingScaffold(step: .ethnicity, title: "Your ethnicity?", subtitle: "Select ALL that apply — multi-select for mixed heritage", continueEnabled: !data.ethnicities.isEmpty, onBack: { router.backOnboarding() }, onContinue: { router.advanceOnboarding(from: .ethnicity) }) {
            ScrollView {
                VStack(spacing: 12) {
                    ForEach(options, id: \.title) { opt in ethnicityRow(opt) }
                }.padding(.bottom, 8)
            }.scrollIndicators(.hidden)
        }
    }
    private func ethnicityRow(_ opt: EthOption) -> some View {
        let selected = data.ethnicities.contains(opt.title)
        return Button {
            if selected { data.ethnicities.remove(opt.title) } else { data.ethnicities.insert(opt.title) }
        } label: {
            HStack(spacing: 14) {
                ZStack {
                    RoundedRectangle(cornerRadius: 12, style: .continuous).fill(opt.color.opacity(0.18)).frame(width: 48, height: 48)
                    Image(systemName: opt.symbol).font(.system(size: 22, weight: .semibold)).foregroundStyle(opt.color)
                }
                VStack(alignment: .leading, spacing: 3) {
                    Text(opt.title).font(.system(size: 15, weight: .semibold)).foregroundStyle(.white).fixedSize(horizontal: false, vertical: true)
                    if !opt.detail.isEmpty { Text(opt.detail).font(.caption).foregroundStyle(AppTheme.secondaryText) }
                }
                Spacer()
                if selected {
                    Image(systemName: "checkmark.circle.fill").font(.system(size: 22, weight: .bold)).foregroundStyle(AppTheme.gold)
                } else {
                    Image(systemName: "circle").font(.system(size: 20)).foregroundStyle(AppTheme.secondaryText.opacity(0.5))
                }
            }
            .padding(14).background(AppTheme.card)
            .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(selected ? AppTheme.gold : Color.clear, lineWidth: 1.2))
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        }.buttonStyle(.plain)
    }
}

/// The dream looks people can pick from. `asset` is the name in Assets.xcassets.
struct DreamLook: Identifiable, Hashable {
    let asset: String
    let name: String
    var id: String { asset }

    static let all: [DreamLook] = [
        .init(asset: "Michael_B_Jordan", name: "Michael B. Jordan"),
        .init(asset: "Damson_Idris", name: "Damson Idris"),
        .init(asset: "Alton_Mason", name: "Alton Mason"),
        .init(asset: "Boderick_Hunter", name: "Broderick Hunter"),
        .init(asset: "Keith_Powers", name: "Keith Powers"),
        .init(asset: "Tyson_Beckford", name: "Tyson Beckford"),
        .init(asset: "Kelly_Oubre_Jr", name: "Kelly Oubre Jr."),
        .init(asset: "Duke_Dennis", name: "Duke Dennis"),
        .init(asset: "Louis_Allen_III", name: "Louis Allen III"),
        .init(asset: "Marlon", name: "Marlon"),
        .init(asset: "jeremy_meeks", name: "Jeremy Meeks"),
        .init(asset: "king68thegreat", name: "king68thegreat"),
        .init(asset: "michael_jackson", name: "Michael Jackson")
    ]
    static func named(_ asset: String) -> DreamLook? { all.first { $0.asset == asset } }
}

struct Step6_DreamLookView: View {
    @Environment(AppRouter.self) private var router
    @Environment(OnboardingData.self) private var data

    var body: some View {
        OnboardingScaffold(step: .inspiration, title: "Pick your dream look", subtitle: "Your plan takes cues from their hair, style, and physique. You can skip this.", continueTitle: data.inspiration.isEmpty ? "Skip →" : "Continue →", onBack: { router.backOnboarding() }, onContinue: { router.advanceOnboarding(from: .inspiration) }) {
            ScrollView {
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                    ForEach(DreamLook.all) { look in card(look) }
                }.padding(.bottom, 8)
            }.scrollIndicators(.hidden)
        }
    }

    private func card(_ look: DreamLook) -> some View {
        let selected = data.inspiration == look.asset
        return Button { data.inspiration = selected ? "" : look.asset } label: {
            VStack(spacing: 8) {
                Color.clear
                    .frame(height: 170)
                    .overlay { Image(look.asset).resizable().scaledToFill() }
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                Text(look.name).font(.system(size: 14, weight: .semibold)).foregroundStyle(.white).lineLimit(1)
            }
            .padding(8).background(AppTheme.card)
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(selected ? AppTheme.gold : Color.clear, lineWidth: 2))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

struct Step7_GoalView: View {
    @Environment(AppRouter.self) private var router
    @Environment(OnboardingData.self) private var data
    private struct Goal: Hashable { let symbol: String; let color: Color; let title: String }
    private let goals: [Goal] = [
        .init(symbol: "dumbbell.fill", color: .orange, title: "Build my physique"),
        .init(symbol: "scissors", color: .yellow, title: "Improve my hair"),
        .init(symbol: "drop.fill", color: .blue, title: "Fix my skin"),
        .init(symbol: "mustache.fill", color: .brown, title: "Grow or shape my beard"),
        .init(symbol: "calendar", color: .green, title: "Build my routine"),
        .init(symbol: "tshirt.fill", color: .purple, title: "Upgrade my style")
    ]
    var body: some View {
        OnboardingScaffold(step: .goal, title: "Your goals?", subtitle: "Select all that apply — your plan will target every one.", continueEnabled: !data.goals.isEmpty, onBack: { router.backOnboarding() }, onContinue: { router.advanceOnboarding(from: .goal) }) {
            VStack(spacing: 12) { ForEach(goals, id: \.self) { g in goalRow(g) } }
        }
    }
    private func goalRow(_ g: Goal) -> some View {
        let selected = data.goals.contains(g.title)
        return Button {
            if selected { data.goals.remove(g.title) } else { data.goals.insert(g.title) }
        } label: {
            HStack(spacing: 14) {
                ZStack {
                    RoundedRectangle(cornerRadius: 10, style: .continuous).fill(g.color.opacity(0.18)).frame(width: 40, height: 40)
                    Image(systemName: g.symbol).font(.system(size: 18, weight: .semibold)).foregroundStyle(g.color)
                }
                Text(g.title).font(.system(size: 16, weight: .semibold)).foregroundStyle(.white)
                Spacer()
                if selected { Image(systemName: "checkmark.circle.fill").font(.system(size: 20)).foregroundStyle(AppTheme.gold) }
            }
            .padding(14).background(AppTheme.card)
            .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(selected ? AppTheme.gold : Color.clear, lineWidth: 1.2))
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        }.buttonStyle(.plain)
    }
}

struct Step8_AnythingElseView: View {
    @Environment(AppRouter.self) private var router
    @Environment(OnboardingData.self) private var data
    @Environment(DataStore.self) private var store

    var body: some View {
        @Bindable var data = data
        OnboardingScaffold(
            step: .anythingElse,
            title: "Anything else?",
            subtitle: "Tell us anything specific — want waves, dreads, a beard, to fix your skin? The more detail, the better your plan.",
            continueTitle: "Build My Plan",
            continueEnabled: true,
            showBack: true,
            onBack: { router.backOnboarding() },
            onContinue: {
                if let clean = try? InputValidator.freeText(data.anythingElse, field: "Note") {
                    data.anythingElse = clean
                }
                store.hasCompletedOnboarding = true
                router.goToPlanPaywall()
            }
        ) {
            VStack(alignment: .leading, spacing: 12) {
                ZStack(alignment: .topLeading) {
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(AppTheme.card)
                        .frame(minHeight: 160)
                    if data.anythingElse.isEmpty {
                        Text("e.g. I want waves, I want to grow dreads, I have bad razor bumps, I want a beard, I want to get in shape for summer...")
                            .font(.system(size: 15))
                            .foregroundStyle(AppTheme.secondaryText)
                            .padding(16)
                            .allowsHitTesting(false)
                    }
                    TextEditor(text: $data.anythingElse)
                        .font(.system(size: 15))
                        .foregroundStyle(.white)
                        .scrollContentBackground(.hidden)
                        .background(Color.clear)
                        .padding(12)
                        .frame(minHeight: 160)
                }
                .overlay(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .stroke(data.anythingElse.isEmpty ? Color.clear : AppTheme.gold.opacity(0.6), lineWidth: 1.5)
                )
                Text("This is optional but will make your plan significantly more personalized.")
                    .font(.caption)
                    .foregroundStyle(AppTheme.secondaryText)
            }
        }
    }
}

@ViewBuilder
private func unitToggle(selected: Int, left: String, right: String, onChange: @escaping (Int) -> Void) -> some View {
    HStack(spacing: 0) {
        togglePill(text: left, isSelected: selected == 0) { onChange(0) }
        togglePill(text: right, isSelected: selected == 1) { onChange(1) }
    }
    .background(Color.white.opacity(0.06))
    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(AppTheme.gold.opacity(0.25), lineWidth: 1))
}
private func togglePill(text: String, isSelected: Bool, onTap: @escaping () -> Void) -> some View {
    Button(action: onTap) {
        Text(text).font(.system(size: 14, weight: .semibold)).foregroundStyle(isSelected ? .black : .white)
            .frame(maxWidth: .infinity).padding(.vertical, 10)
            .background(isSelected ? AppTheme.gold : Color.clear)
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
    }.buttonStyle(.plain)
}

// MARK: - Plan Paywall (Apple IAP)

struct PlanPaywallView: View {
    @Environment(AppRouter.self) private var router
    @Environment(DataStore.self) private var store
    @Environment(OnboardingData.self) private var user
    @State private var selectedPlan: Plan = .monthly
    @State private var isLoading = false
    @State private var errorMessage: String?
    enum Plan { case weekly, monthly }

    var body: some View {
        ZStack(alignment: .topLeading) {
            AppTheme.background.ignoresSafeArea()
            ScrollView {
                VStack(spacing: 20) {
                    VStack(spacing: 14) {
                        Text("👑").font(.system(size: 54))
                        Text("Your plan is ready to build")
                            .font(.system(size: 28, weight: .heavy, design: .rounded))
                            .foregroundStyle(.white).multilineTextAlignment(.center)
                        Text("Upgrade to Pro for your full 12-week plan covering skin, hair, grooming, fitness, and style.")
                            .font(.system(size: 15)).foregroundStyle(AppTheme.secondaryText)
                            .multilineTextAlignment(.center).padding(.horizontal, 4)
                    }
                    .padding(.top, 30)

                    lockedPreview.padding(.horizontal, 4)

                    VStack(spacing: 10) {
                        featureRow("💎", "Your starting point in 5 areas")
                        featureRow("📊", "Progress level (Foundation → Strong)")
                        featureRow("📅", "12-week plan, week by week")
                        featureRow("💈", "Hair & skincare advice tailored to you")
                        featureRow("🎯", "A clear 90-day goal")
                        featureRow("💪", "Workouts matched to your body and goals")
                        featureRow("📈", "Track progress as you improve over time")
                    }

                    HStack(spacing: 12) {
                        planCard(.weekly, title: "Weekly", price: "$3.99/wk", badge: nil)
                        planCard(.monthly, title: "Monthly", price: "$12.99/mo", badge: "BEST VALUE")
                    }

                    if let error = errorMessage {
                        Text(error).font(.caption).foregroundStyle(.red).multilineTextAlignment(.center)
                    }

                    Button { Task { await purchase() } } label: { Text("Unlock — \(selectedPlan == .monthly ? "$12.99/mo" : "$3.99/wk")") }
                        .buttonStyle(GoldPrimaryButtonStyle())
                        .disabled(isLoading)

                    #if DEBUG
                    // Lets you test the app before the App Store products exist. Not in release builds.
                    Button("Skip payment (debug build only)") { store.isPro = true; router.goToPlanLoading() }
                        .font(.caption).foregroundStyle(AppTheme.secondaryText)
                    #endif

                    Button("Restore Purchases") { Task { await restore() } }
                    .font(.system(size: 14, weight: .semibold)).foregroundStyle(AppTheme.secondaryText).padding(.top, 4)

                    Spacer(minLength: 20)
                }
                .padding(.horizontal, 18).padding(.bottom, 30)
            }
            Button {
                router.goToMain()
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 14, weight: .bold)).foregroundStyle(.white)
                    .frame(width: 36, height: 36).background(Color.white.opacity(0.08)).clipShape(Circle())
            }.padding(.top, 14).padding(.leading, 14)
        }

    }

    private func purchase() async {
        isLoading = true; errorMessage = nil
        defer { isLoading = false }
        let iap = IAPService.shared
        if iap.products.isEmpty { await iap.loadProducts() }
        let productID = selectedPlan == .monthly ? IAPService.monthlyID : IAPService.weeklyID
        guard let product = iap.products.first(where: { $0.id == productID }) else {
            errorMessage = "Product not available. Check your internet connection."; return
        }
        do {
            let purchased = try await iap.purchase(product)
            if purchased { store.isPro = true; router.goToPlanLoading() }
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func restore() async {
        isLoading = true; errorMessage = nil
        defer { isLoading = false }
        do {
            let restored = try await IAPService.shared.restorePurchases()
            if restored { store.isPro = true; router.goToPlanLoading() }
            else { errorMessage = "No active subscription found." }
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private var lockedPreview: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 22, style: .continuous).fill(AppTheme.card)

            if let look = DreamLook.named(user.inspiration) {
                Image(look.asset)
                    .resizable()
                    .scaledToFill()
                    .frame(maxWidth: .infinity)
                    .frame(height: 300)
                    .blur(radius: 18)
                    .opacity(0.55)
                    .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 22, style: .continuous)
                            .fill(Color.black.opacity(0.45))
                    )
            }

            VStack(spacing: 14) {
                ZStack {
                    Circle()
                        .fill(Color.black.opacity(0.5))
                        .frame(width: 120, height: 120)
                    Circle()
                        .stroke(AppTheme.gold.opacity(0.6), lineWidth: 3)
                        .frame(width: 120, height: 120)
                    VStack(spacing: 2) {
                        Text("?")
                            .font(.system(size: 54, weight: .heavy, design: .rounded))
                            .foregroundStyle(AppTheme.gold)
                        Text("STARTING POINT")
                            .font(.system(size: 8, weight: .heavy))
                            .tracking(1.2)
                            .foregroundStyle(AppTheme.secondaryText)
                    }
                }
                Text("Locked").font(.system(size: 13, weight: .bold)).foregroundStyle(.black)
                    .padding(.horizontal, 12).padding(.vertical, 6)
                    .background(AppTheme.gold).clipShape(Capsule())
                VStack(spacing: 6) {
                    ForEach(["Skin", "Hair", "Fitness", "Style"], id: \.self) { name in
                        HStack {
                            Text(name).font(.system(size: 13, weight: .semibold)).foregroundStyle(.white.opacity(0.8))
                            Spacer()
                            Capsule().fill(AppTheme.gold.opacity(0.4)).frame(width: 120, height: 5)
                        }
                    }
                }
                .blur(radius: 4).padding(.horizontal, 16)
            }
            .padding(.vertical, 22)
            VStack {
                Spacer()
                HStack(spacing: 6) {
                    Image(systemName: "lock.fill").font(.system(size: 12, weight: .bold))
                    Text("Unlock your full plan").font(.system(size: 13, weight: .semibold))
                }
                .foregroundStyle(.white).padding(.horizontal, 14).padding(.vertical, 8)
                .background(Color.black.opacity(0.6)).clipShape(Capsule()).padding(.bottom, 14)
            }
        }.frame(height: 300)
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    private func featureRow(_ emoji: String, _ text: String) -> some View {
        HStack(spacing: 12) {
            Text(emoji).font(.system(size: 20))
            Text(text).font(.system(size: 15, weight: .semibold)).foregroundStyle(.white)
            Spacer()
        }
        .padding(.horizontal, 14).padding(.vertical, 12).background(AppTheme.card).clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private func planCard(_ plan: Plan, title: String, price: String, badge: String?) -> some View {
        let selected = selectedPlan == plan
        return Button { selectedPlan = plan } label: {
            VStack(spacing: 8) {
                if let badge {
                    Text(badge).font(.caption2.weight(.bold)).foregroundStyle(.black)
                        .padding(.horizontal, 10).padding(.vertical, 6).background(AppTheme.gold).clipShape(Capsule())
                } else { Color.clear.frame(height: 24) }
                Text(title).font(.system(size: 14, weight: .semibold)).foregroundStyle(.white)
                Text(price).font(.system(size: 20, weight: .heavy)).foregroundStyle(AppTheme.gold)
            }
            .frame(maxWidth: .infinity).padding(.vertical, 16).background(AppTheme.card)
            .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(selected ? AppTheme.gold : Color.clear, lineWidth: 1.4))
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        }.buttonStyle(.plain)
    }
}

// MARK: - Plan Loading (the plan request happens only here, after payment)

struct PlanLoadingView: View {
    @Environment(AppRouter.self) private var router
    @Environment(DataStore.self) private var store
    @Environment(OnboardingData.self) private var user
    @State private var messageIndex = 0
    @State private var showError = false
    @State private var errorText = "Something went wrong."
    @State private var isRunning = false

    private let messages = [
        "Reading your answers...",
        "Choosing products for your skin...",
        "Matching a routine to your hair type...",
        "Planning your workouts...",
        "Adding style ideas...",
        "Building your 12-week plan...",
        "Finishing up..."
    ]

    var body: some View {
        ZStack {
            AppTheme.background.ignoresSafeArea()
            VStack(spacing: 22) {
                Spacer()
                ProgressView().controlSize(.large).tint(AppTheme.gold)
                Text(messages[messageIndex]).font(.system(size: 16, weight: .semibold)).foregroundStyle(AppTheme.secondaryText)
                Spacer()
            }
        }
        .alert("Couldn't Build Your Plan", isPresented: $showError) {
            Button("Try Again") { start() }
            Button("Cancel", role: .cancel) { router.goToMain() }
        } message: { Text(errorText) }
        .task { start() }
    }

    private func start() {
        guard !isRunning else { return }
        isRunning = true; showError = false
        Task { @MainActor in
            while isRunning {
                try? await Task.sleep(nanoseconds: 2_000_000_000)
                messageIndex = (messageIndex + 1) % messages.count
            }
        }
        Task {
            do {
                try await ClientRateLimiter.plan.attempt() // max 3 per 5 minutes
                let result = try await PlanService.shared.generatePlan(for: user, store: store)
                await MainActor.run {
                    store.saveLastResult(result)
                    store.clearRoutineSteps()
                    isRunning = false
                    router.goToResults()
                }
            } catch {
                await MainActor.run {
                    isRunning = false
                    errorText = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
                    showError = true
                }
            }
        }
    }
}

// MARK: - Results

struct ResultsEmptyFallbackView: View {
    @Environment(AppRouter.self) private var router
    var body: some View {
        ZStack {
            AppTheme.background.ignoresSafeArea()
            VStack(spacing: 12) {
                Text("No results yet").font(.title2.weight(.bold)).foregroundStyle(.white)
                Button("Go to Main") { router.goToMain() }.foregroundStyle(AppTheme.gold)
            }
        }
    }
}

struct ResultsView: View {
    @Environment(AppRouter.self) private var router
    @Environment(OnboardingData.self) private var user
    let result: PlanResult

    var body: some View {
        ZStack(alignment: .topTrailing) {
            ScrollView {
                VStack(spacing: 18) {
                    scoreHeader
                    breakdown
                    strength
                    ninetyDayGoalCard
                    improvements
                    cultural
                    weeklyPlanCard
                    Button {
                        router.goToMain()
                    } label: { Text("Go to Dashboard") }
                        .buttonStyle(GoldPrimaryButtonStyle()).padding(.top, 4)
                }
                .padding(.horizontal, 18).padding(.top, 58).padding(.bottom, 24)
            }.background(AppTheme.background.ignoresSafeArea())
            Button { router.goToMain() } label: {
                Image(systemName: "xmark").font(.system(size: 14, weight: .bold)).foregroundStyle(.white)
                    .frame(width: 36, height: 36).background(Color.white.opacity(0.08)).clipShape(Circle())
            }.padding(.top, 14).padding(.trailing, 14)
        }.toolbar(.hidden, for: .navigationBar)
    }

    private var scoreHeader: some View {
        VStack(spacing: 12) {
            ZStack {
                Circle().stroke(AppTheme.gold.opacity(0.35), lineWidth: 10).frame(width: 150, height: 150)
                VStack(spacing: 2) {
                    Text(String(format: "%.1f", result.overallScore)).font(.system(size: 44, weight: .heavy, design: .rounded)).foregroundStyle(AppTheme.gold)
                    Text("OUT OF 10").font(.system(size: 8, weight: .heavy)).tracking(1.2).foregroundStyle(AppTheme.secondaryText)
                    Text("STARTING POINT").font(.system(size: 7, weight: .heavy)).tracking(1.0).foregroundStyle(AppTheme.secondaryText.opacity(0.6))
                }
            }
            HStack(spacing: 6) {
                Text(result.tierEmoji).font(.system(size: 14))
                Text(result.tier).font(.system(size: 14, weight: .bold)).foregroundStyle(.black)
            }
            .padding(.horizontal, 14).padding(.vertical, 8).background(AppTheme.gold).clipShape(Capsule())
            Text(result.overview).font(.system(size: 15)).foregroundStyle(AppTheme.secondaryText).multilineTextAlignment(.center)
        }.padding(.top, 6)
    }

    private var breakdown: some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Where You're Starting").font(.system(size: 18, weight: .bold)).foregroundStyle(.white)
                Text("Based on what you told us. Your plan focuses on the lower areas first.")
                    .font(.system(size: 12)).foregroundStyle(AppTheme.secondaryText)
            }
            ForEach(result.categories) { cat in
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Text(cat.emoji).font(.system(size: 18))
                        Text(cat.name).font(.system(size: 16, weight: .semibold)).foregroundStyle(.white)
                        Spacer()
                        Text(String(format: "%.1f", cat.score)).font(.system(size: 16, weight: .bold)).foregroundStyle(scoreColor(cat.score))
                    }
                    ZStack(alignment: .leading) {
                        Capsule().fill(Color.white.opacity(0.10))
                        Capsule().fill(AppTheme.gold).frame(width: max(0, min(1, cat.score / 10)) * 260)
                    }.frame(height: 6)
                }
                .padding(14).frame(maxWidth: .infinity).background(AppTheme.card).clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            }
        }
    }

    private func scoreColor(_ score: Double) -> Color {
        if score >= 7 { return .green }
        if score >= 4 { return AppTheme.gold }
        return AppTheme.secondaryText
    }

    private var strength: some View {
        HStack(alignment: .top, spacing: 10) {
            Text("💪").font(.system(size: 18))
            Text(result.strengthHighlight).font(.system(size: 15, weight: .semibold)).foregroundStyle(.black)
            Spacer(minLength: 0)
        }
        .padding(14).background(AppTheme.gold).clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    @ViewBuilder private var ninetyDayGoalCard: some View {
        if let goal = result.ninetyDayGoal, !goal.isEmpty {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 8) {
                    Text("🎯").font(.system(size: 18))
                    Text(user.firstName.isEmpty ? "Your 90-Day Goal" : "\(user.firstName)'s 90-Day Goal").font(.system(size: 17, weight: .bold)).foregroundStyle(AppTheme.gold)
                }
                Text(goal).font(.system(size: 15)).foregroundStyle(.white).fixedSize(horizontal: false, vertical: true)
            }
            .padding(16).frame(maxWidth: .infinity, alignment: .leading).background(AppTheme.card2)
            .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(AppTheme.gold.opacity(0.5), lineWidth: 1.2))
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        }
    }

    private var improvements: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Top Action Items").font(.system(size: 18, weight: .bold)).foregroundStyle(.white)
            ForEach(result.topImprovements.sorted(by: { $0.rank < $1.rank })) { imp in
                VStack(alignment: .leading, spacing: 10) {
                    HStack(alignment: .firstTextBaseline) {
                        Text("#\(imp.rank)").font(.system(size: 14, weight: .bold)).foregroundStyle(AppTheme.gold)
                        Text(imp.title).font(.system(size: 16, weight: .bold)).foregroundStyle(.white)
                        Spacer()
                    }
                    Text(imp.description).font(.system(size: 14)).foregroundStyle(AppTheme.secondaryText)
                    HStack(spacing: 10) {
                        impactBadge(imp.impact)
                        Spacer()
                        Text(imp.timeframe).font(.caption.weight(.semibold)).foregroundStyle(AppTheme.secondaryText)
                    }
                }
                .padding(14).background(AppTheme.card).clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            }
        }
    }

    private func impactBadge(_ impact: String) -> some View {
        let color: Color = switch impact.lowercased() { case "high": .green; case "medium": AppTheme.gold; default: .red }
        return Text(impact.capitalized).font(.caption.weight(.bold)).foregroundStyle(.black)
            .padding(.horizontal, 10).padding(.vertical, 6).background(color).clipShape(Capsule())
    }

    private var cultural: some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 8) {
                    Text("💈").font(.system(size: 16))
                    Text("Hair & Skincare").font(.system(size: 16, weight: .bold)).foregroundStyle(AppTheme.gold)
                }
                Text("Hair: \(result.hairAdvice)").font(.system(size: 14)).foregroundStyle(AppTheme.secondaryText).fixedSize(horizontal: false, vertical: true)
                Divider().background(AppTheme.divider)
                Text("Skincare: \(result.skincareAdvice)").font(.system(size: 14)).foregroundStyle(AppTheme.secondaryText).fixedSize(horizontal: false, vertical: true)
            }
            .padding(14).background(AppTheme.card2).clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(AppTheme.gold.opacity(0.25), lineWidth: 1))
        }
    }

    @ViewBuilder private var weeklyPlanCard: some View {
        if let plan = result.weeklyPlan, !plan.isEmpty {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 8) {
                    Text("📅").font(.system(size: 18))
                    Text(user.firstName.isEmpty ? "12-Week Plan" : "\(user.firstName)'s 12-Week Plan").font(.system(size: 18, weight: .bold)).foregroundStyle(.white)
                }
                Text("Your week-by-week roadmap. Tap the Plan tab to check off actions.")
                    .font(.system(size: 13)).foregroundStyle(AppTheme.secondaryText).padding(.bottom, 4)
                ForEach(plan.sorted(by: { $0.weekNumber < $1.weekNumber }).prefix(4)) { week in weekRow(week) }
                if plan.count > 4 {
                    Text("+ \(plan.count - 4) more weeks in the Plan tab")
                        .font(.caption.weight(.semibold)).foregroundStyle(AppTheme.gold).padding(.top, 4)
                }
            }
        }
    }

    private func weekRow(_ week: WeeklyPlan) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("WEEK \(week.weekNumber)").font(.caption.weight(.bold)).foregroundStyle(.black)
                    .padding(.horizontal, 8).padding(.vertical, 4).background(AppTheme.gold).clipShape(Capsule())
                Text(week.title).font(.system(size: 15, weight: .bold)).foregroundStyle(.white)
                Spacer()
            }
            Text(week.focus).font(.system(size: 13)).foregroundStyle(AppTheme.secondaryText)
        }
        .padding(14).frame(maxWidth: .infinity, alignment: .leading).background(AppTheme.card).clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}

// MARK: - Paywall (Apple IAP)

struct PaywallView: View {
    @Environment(AppRouter.self) private var router
    @Environment(DataStore.self) private var store
    @State private var selectedPlan: Plan = .monthly
    @State private var isLoading = false
    @State private var errorMessage: String?
    enum Plan { case weekly, monthly }
    var body: some View {
        ZStack(alignment: .topTrailing) {
            AppTheme.background.ignoresSafeArea()
            ScrollView {
                VStack(spacing: 18) {
                    VStack(spacing: 10) {
                        Text("👑").font(.system(size: 54))
                        Text("Afromaxx Pro").font(.system(size: 30, weight: .heavy, design: .rounded)).foregroundStyle(.white)
                        Text("Your complete grooming and fitness plan").font(.system(size: 15)).foregroundStyle(AppTheme.secondaryText)
                    }.padding(.top, 26)
                    featureRow("Your starting point in 5 areas")
                    featureRow("Personalized daily routine")
                    featureRow("12-week improvement plan")
                    featureRow("Cultural hair & skin advice")
                    featureRow("Progress tracking week by week")
                    HStack(spacing: 12) {
                        planCard(.weekly, title: "Weekly", price: "$3.99/wk", badge: nil)
                        planCard(.monthly, title: "Monthly", price: "$12.99/mo", badge: "BEST VALUE")
                    }.padding(.top, 8)
                    if let error = errorMessage {
                        Text(error).font(.caption).foregroundStyle(.red).multilineTextAlignment(.center).padding(.horizontal, 8)
                    }
                    Button { Task { await purchase() } } label: { Text("Subscribe — \(selectedPlan == .monthly ? "$12.99/mo" : "$3.99/wk")") }
                        .buttonStyle(GoldPrimaryButtonStyle()).padding(.top, 6)
                        .disabled(isLoading)

                    #if DEBUG
                    // Lets you test the app before the App Store products exist. Not in release builds.
                    Button("Skip payment (debug build only)") { store.isPro = true; router.goToMain() }
                        .font(.caption).foregroundStyle(AppTheme.secondaryText)
                    #endif

                    Button("Restore Purchases") { Task { await restore() } }.font(.system(size: 14, weight: .semibold)).foregroundStyle(AppTheme.secondaryText).padding(.top, 6)
                    Spacer(minLength: 20)
                }.padding(.horizontal, 18).padding(.bottom, 30)
            }
            Button { router.goToMain() } label: {
                Image(systemName: "xmark").font(.system(size: 14, weight: .bold)).foregroundStyle(.white)
                    .frame(width: 36, height: 36).background(Color.white.opacity(0.08)).clipShape(Circle())
            }.padding(.top, 14).padding(.trailing, 14)
        }

    }

    private func purchase() async {
        isLoading = true; errorMessage = nil
        defer { isLoading = false }
        let iap = IAPService.shared
        if iap.products.isEmpty { await iap.loadProducts() }
        let productID = selectedPlan == .monthly ? IAPService.monthlyID : IAPService.weeklyID
        guard let product = iap.products.first(where: { $0.id == productID }) else {
            errorMessage = "Product not available. Check your internet connection."; return
        }
        do {
            let purchased = try await iap.purchase(product)
            if purchased { store.isPro = true; router.goToMain() }
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func restore() async {
        isLoading = true; errorMessage = nil
        defer { isLoading = false }
        do {
            let restored = try await IAPService.shared.restorePurchases()
            if restored { store.isPro = true; router.goToMain() }
            else { errorMessage = "No active subscription found." }
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func featureRow(_ text: String) -> some View {
        HStack(spacing: 10) {
            Text("✅").font(.system(size: 16))
            Text(text).font(.system(size: 15, weight: .semibold)).foregroundStyle(.white)
            Spacer()
        }
        .padding(.horizontal, 14).padding(.vertical, 12).background(AppTheme.card).clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
    private func planCard(_ plan: Plan, title: String, price: String, badge: String?) -> some View {
        let selected = selectedPlan == plan
        return Button { selectedPlan = plan } label: {
            VStack(spacing: 8) {
                if let badge {
                    Text(badge).font(.caption2.weight(.bold)).foregroundStyle(.black)
                        .padding(.horizontal, 10).padding(.vertical, 6).background(AppTheme.gold).clipShape(Capsule())
                } else { Color.clear.frame(height: 24) }
                Text(title).font(.system(size: 14, weight: .semibold)).foregroundStyle(.white)
                Text(price).font(.system(size: 20, weight: .heavy)).foregroundStyle(AppTheme.gold)
            }
            .frame(maxWidth: .infinity).padding(.vertical, 16).background(AppTheme.card)
            .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(selected ? AppTheme.gold : Color.clear, lineWidth: 1.4))
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        }.buttonStyle(.plain)
    }
}

// MARK: - Main Tabs

struct MainTabView: View {
    @Environment(AppRouter.self) private var router
    var body: some View {
        TabView {
            HomeResultsTab().tabItem { Label("Results", systemImage: "chart.bar.fill") }
            RoutineTab().tabItem { Label("Plan", systemImage: "calendar") }
            ProTab().tabItem { Label("Pro", systemImage: "star.fill") }
        }.tint(AppTheme.gold)
    }
}

struct HomeResultsTab: View {
    @Environment(AppRouter.self) private var router
    @Environment(DataStore.self) private var store
    var body: some View {
        NavigationStack {
            ZStack {
                AppTheme.background.ignoresSafeArea()
                if let result = store.lastResult {
                    ScrollView {
                        VStack(spacing: 16) {
                            condensedScore(result)
                            ForEach(result.categories) { cat in condensedBar(cat) }
                            if let goal = result.ninetyDayGoal, !goal.isEmpty {
                                VStack(alignment: .leading, spacing: 8) {
                                    HStack(spacing: 6) {
                                        Text("🎯").font(.system(size: 16))
                                        Text("90-Day Goal").font(.system(size: 15, weight: .bold)).foregroundStyle(AppTheme.gold)
                                    }
                                    Text(goal).font(.system(size: 14)).foregroundStyle(.white).fixedSize(horizontal: false, vertical: true)
                                }
                                .padding(14).frame(maxWidth: .infinity, alignment: .leading)
                                .background(AppTheme.card2).clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                                .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(AppTheme.gold.opacity(0.4), lineWidth: 1))
                            }
                            VStack(alignment: .leading, spacing: 12) {
                                Text("Top 3 Improvements").font(.system(size: 18, weight: .bold)).foregroundStyle(.white)
                                ForEach(result.topImprovements.sorted(by: { $0.rank < $1.rank }).prefix(3)) { imp in
                                    VStack(alignment: .leading, spacing: 6) {
                                        Text("#\(imp.rank) \(imp.title)").font(.system(size: 15, weight: .bold)).foregroundStyle(.white)
                                        Text(imp.description).font(.system(size: 13)).foregroundStyle(AppTheme.secondaryText).lineLimit(3)
                                    }
                                    .padding(12).frame(maxWidth: .infinity, alignment: .leading)
                                    .background(AppTheme.card).clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                                }
                            }.frame(maxWidth: .infinity, alignment: .leading)
                        }.padding(18)
                    }
                } else {
                    VStack(spacing: 14) {
                        Text("No plan yet").font(.title2.weight(.bold)).foregroundStyle(.white)
                        Text("Answer a few questions to get your 12-week plan.").font(.system(size: 14)).foregroundStyle(AppTheme.secondaryText).multilineTextAlignment(.center)
                        Button { router.goToOnboarding() } label: { Text("Build My Plan") }.buttonStyle(GoldPrimaryButtonStyle()).padding(.horizontal, 18)
                    }
                    .padding(20).background(AppTheme.card).clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous)).padding(.horizontal, 18)
                }
            }
            .navigationTitle("Afromaxx")
            .toolbarBackground(AppTheme.background, for: .navigationBar)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button { router.goToSettings() } label: {
                        Image(systemName: "gearshape.fill").foregroundStyle(AppTheme.gold)
                    }
                }
            }
        }
    }
    private func condensedScore(_ result: PlanResult) -> some View {
        VStack(spacing: 10) {
            ZStack {
                Circle().stroke(AppTheme.gold.opacity(0.35), lineWidth: 8).frame(width: 120, height: 120)
                Text(String(format: "%.1f", result.overallScore)).font(.system(size: 40, weight: .heavy, design: .rounded)).foregroundStyle(AppTheme.gold)
            }
            HStack(spacing: 5) {
                Text(result.tierEmoji).font(.system(size: 13))
                Text(result.tier).font(.system(size: 13, weight: .bold)).foregroundStyle(.black)
            }
            .padding(.horizontal, 12).padding(.vertical, 7).background(AppTheme.gold).clipShape(Capsule())
        }.frame(maxWidth: .infinity).padding(.vertical, 6)
    }
    private func condensedBar(_ cat: ScoreCategory) -> some View {
        VStack(spacing: 8) {
            HStack {
                Text(cat.emoji).font(.system(size: 16))
                Text(cat.name).font(.system(size: 14, weight: .semibold)).foregroundStyle(.white)
                Spacer()
                Text(String(format: "%.1f", cat.score)).font(.system(size: 14, weight: .bold)).foregroundStyle(AppTheme.gold)
            }
            ZStack(alignment: .leading) {
                Capsule().fill(Color.white.opacity(0.10))
                Capsule().fill(AppTheme.gold).frame(width: max(0, min(1, cat.score / 10)) * 260)
            }.frame(height: 6)
        }
        .padding(12).background(AppTheme.card).clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}

struct RoutineTab: View {
    @Environment(AppRouter.self) private var router
    @Environment(DataStore.self) private var store
    @Environment(OnboardingData.self) private var user
    @State private var expandedWeeks: Set<Int> = [1]
    var body: some View {
        NavigationStack {
            ZStack {
                AppTheme.background.ignoresSafeArea()
                if let result = store.lastResult, let plan = result.weeklyPlan, !plan.isEmpty {
                    ScrollView {
                        VStack(spacing: 16) {
                            progressHeader(plan: plan)
                            ForEach(plan.sorted(by: { $0.weekNumber < $1.weekNumber })) { week in weekSection(week) }
                        }.padding(18)
                    }
                } else {
                    VStack(spacing: 14) {
                        Text("Answer a few questions to unlock your 12-week plan").font(.system(size: 15, weight: .semibold)).foregroundStyle(.white).multilineTextAlignment(.center)
                        Button { router.goToOnboarding() } label: { Text("Build My Plan") }.buttonStyle(GoldPrimaryButtonStyle())
                    }
                    .padding(20).background(AppTheme.card).clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous)).padding(.horizontal, 18)
                }
            }
            .navigationTitle(user.firstName.isEmpty ? "Your 12-Week Plan" : "\(user.firstName)'s 12-Week Plan")
            .toolbarBackground(AppTheme.background, for: .navigationBar)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button { router.goToSettings() } label: {
                        Image(systemName: "gearshape.fill").foregroundStyle(AppTheme.gold)
                    }
                }
            }
        }
    }
    private func allActions(_ plan: [WeeklyPlan]) -> [String] {
        plan.flatMap { w in w.actions.map { actionKey(week: w.weekNumber, action: $0) } }
    }
    private func actionKey(week: Int, action: String) -> String { "w\(week)::\(action)" }
    private func completedCount(_ plan: [WeeklyPlan]) -> Int {
        allActions(plan).filter { store.completedRoutineSteps.contains($0) }.count
    }
    private func progressHeader(plan: [WeeklyPlan]) -> some View {
        let total = max(1, allActions(plan).count)
        let done = completedCount(plan)
        let pct = CGFloat(done) / CGFloat(total)
        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Overall Progress").font(.system(size: 15, weight: .bold)).foregroundStyle(.white)
                Spacer()
                Text("\(done)/\(total)").font(.system(size: 14, weight: .semibold)).foregroundStyle(AppTheme.gold)
            }
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.white.opacity(0.10))
                    Capsule().fill(AppTheme.gold).frame(width: geo.size.width * pct)
                }
            }.frame(height: 8)
            Text("Stay consistent. Every checkmark counts.").font(.caption).foregroundStyle(AppTheme.secondaryText)
        }
        .padding(16).background(AppTheme.card).clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }
    private func weekSection(_ week: WeeklyPlan) -> some View {
        let isExpanded = expandedWeeks.contains(week.weekNumber)
        let doneInWeek = week.actions.filter { store.completedRoutineSteps.contains(actionKey(week: week.weekNumber, action: $0)) }.count
        return VStack(spacing: 0) {
            Button {
                withAnimation(.easeInOut(duration: 0.2)) {
                    if isExpanded { expandedWeeks.remove(week.weekNumber) } else { expandedWeeks.insert(week.weekNumber) }
                }
            } label: {
                HStack(spacing: 12) {
                    Text("W\(week.weekNumber)").font(.system(size: 14, weight: .bold)).foregroundStyle(.black)
                        .frame(width: 44, height: 44).background(AppTheme.gold).clipShape(Circle())
                    VStack(alignment: .leading, spacing: 3) {
                        Text(week.title).font(.system(size: 15, weight: .bold)).foregroundStyle(.white).lineLimit(1)
                        Text(week.focus).font(.system(size: 13)).foregroundStyle(AppTheme.secondaryText).lineLimit(1)
                    }
                    Spacer()
                    Text("\(doneInWeek)/\(week.actions.count)").font(.caption.weight(.semibold)).foregroundStyle(AppTheme.gold)
                    Image(systemName: isExpanded ? "chevron.up" : "chevron.down").foregroundStyle(AppTheme.secondaryText)
                }.padding(14)
            }.buttonStyle(.plain)
            if isExpanded {
                VStack(spacing: 8) {
                    ForEach(week.actions, id: \.self) { action in actionRow(week: week.weekNumber, action: action) }
                }.padding(.horizontal, 14).padding(.bottom, 14)
            }
        }.background(AppTheme.card).clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }
    private func actionRow(week: Int, action: String) -> some View {
        let key = actionKey(week: week, action: action)
        let done = store.completedRoutineSteps.contains(key)
        return Button { store.toggleRoutineStep(key) } label: {
            HStack(alignment: .top, spacing: 12) {
                Circle().strokeBorder(done ? AppTheme.gold : AppTheme.secondaryText.opacity(0.5), lineWidth: 2)
                    .background(Circle().fill(done ? AppTheme.gold.opacity(0.25) : Color.clear))
                    .frame(width: 22, height: 22)
                    .overlay(Image(systemName: done ? "checkmark" : "").font(.system(size: 10, weight: .bold)).foregroundStyle(AppTheme.gold))
                    .padding(.top, 2)
                Text(action).font(.system(size: 14, weight: .semibold)).foregroundStyle(done ? AppTheme.secondaryText : .white)
                    .strikethrough(done, color: AppTheme.secondaryText)
                    .fixedSize(horizontal: false, vertical: true).frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(12).background(AppTheme.card2).clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        }.buttonStyle(.plain)
    }
}

struct ProTab: View {
    @Environment(AppRouter.self) private var router
    @Environment(DataStore.self) private var store
    var body: some View {
        NavigationStack {
            ZStack {
                AppTheme.background.ignoresSafeArea()
                ScrollView {
                    VStack(spacing: 16) {
                        if let result = store.lastResult { scoreSnapshot(result) }
                        featureLockRow("Starting Point", isPro: store.isPro)
                        featureLockRow("Top Improvements", isPro: store.isPro)
                        featureLockRow("12-Week Plan", isPro: store.isPro)
                        featureLockRow("Full Breakdown", isPro: store.isPro)
                        featureLockRow("Cultural Insights", isPro: store.isPro)
                        featureLockRow("Progress Tracking", isPro: store.isPro)
                        if !store.isPro {
                            Button { router.goToPaywall() } label: { Text("Upgrade to Pro") }.buttonStyle(GoldPrimaryButtonStyle()).padding(.top, 8)
                        } else {
                            Text("You're Pro 👑").font(.system(size: 15, weight: .bold)).foregroundStyle(AppTheme.gold).padding(.top, 8)
                        }
                        Button("Already Pro? Restore Purchases") { router.goToPaywall() }
                            .font(.system(size: 14, weight: .semibold)).foregroundStyle(AppTheme.secondaryText)
                    }.padding(18)
                }
            }
            .navigationTitle("Pro")
            .toolbarBackground(AppTheme.background, for: .navigationBar)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button { router.goToSettings() } label: {
                        Image(systemName: "gearshape.fill").foregroundStyle(AppTheme.gold)
                    }
                }
            }
        }
    }
    private func scoreSnapshot(_ result: PlanResult) -> some View {
        VStack(spacing: 10) {
            ZStack {
                Circle().stroke(AppTheme.gold.opacity(0.35), lineWidth: 8).frame(width: 120, height: 120)
                Text(String(format: "%.1f", result.overallScore)).font(.system(size: 40, weight: .heavy, design: .rounded)).foregroundStyle(AppTheme.gold)
            }
            HStack(spacing: 5) {
                Text(result.tierEmoji).font(.system(size: 13))
                Text(result.tier).font(.system(size: 13, weight: .bold)).foregroundStyle(.black)
            }
            .padding(.horizontal, 12).padding(.vertical, 7).background(AppTheme.gold).clipShape(Capsule())
        }.frame(maxWidth: .infinity).padding(14).background(AppTheme.card).clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }
    private func featureLockRow(_ text: String, isPro: Bool) -> some View {
        HStack {
            Image(systemName: isPro ? "lock.open.fill" : "lock.fill").foregroundStyle(isPro ? AppTheme.gold : AppTheme.secondaryText)
            Text(text).font(.system(size: 15, weight: .semibold)).foregroundStyle(.white)
            Spacer()
            Text(isPro ? "Unlocked" : "Pro").font(.caption.weight(.bold)).foregroundStyle(isPro ? .black : .white)
                .padding(.horizontal, 10).padding(.vertical, 5)
                .background(isPro ? AppTheme.gold : Color.white.opacity(0.12)).clipShape(Capsule())
        }
        .padding(14).background(AppTheme.card).clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}

// MARK: - Settings (logout + reset)

struct SettingsView: View {
    @Environment(AppRouter.self) private var router
    @Environment(DataStore.self) private var store
    @Environment(OnboardingData.self) private var onboardingData
    @State private var showLogoutConfirm = false
    @State private var showResetConfirm = false
    @State private var showLegal = false

    var body: some View {
        ZStack(alignment: .topLeading) {
            AppTheme.background.ignoresSafeArea()
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text("Settings")
                        .font(.system(size: 32, weight: .heavy, design: .rounded))
                        .foregroundStyle(.white)
                        .padding(.top, 60)

                    VStack(alignment: .leading, spacing: 12) {
                        sectionLabel("ACCOUNT")
                        if let email = store.userEmail {
                            HStack {
                                Image(systemName: "person.circle.fill").font(.system(size: 22)).foregroundStyle(AppTheme.gold)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("Signed in as").font(.caption).foregroundStyle(AppTheme.secondaryText)
                                    Text(email).font(.system(size: 14, weight: .semibold)).foregroundStyle(.white).lineLimit(1)
                                }
                                Spacer()
                            }
                            .padding(14).background(AppTheme.card).clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                        }
                        Button { showLogoutConfirm = true } label: {
                            settingsRow(icon: "rectangle.portrait.and.arrow.right", title: "Log Out", danger: false)
                        }.buttonStyle(.plain)
                    }

                    VStack(alignment: .leading, spacing: 12) {
                        sectionLabel("SUBSCRIPTION")
                        HStack {
                            Image(systemName: store.isPro ? "star.fill" : "star")
                                .foregroundStyle(AppTheme.gold)
                            Text(store.isPro ? "Afromaxx Pro (active)" : "Free Plan")
                                .font(.system(size: 15, weight: .semibold)).foregroundStyle(.white)
                            Spacer()
                            if !store.isPro {
                                Button("Upgrade") { router.goToPaywall() }
                                    .font(.caption.weight(.bold)).foregroundStyle(.black)
                                    .padding(.horizontal, 12).padding(.vertical, 6)
                                    .background(AppTheme.gold).clipShape(Capsule())
                            }
                        }
                        .padding(14).background(AppTheme.card).clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    }

                    VStack(alignment: .leading, spacing: 12) {
                        sectionLabel("DATA")
                        Button { showResetConfirm = true } label: {
                            settingsRow(icon: "arrow.counterclockwise", title: "Reset Everything & Start Over", danger: true)
                        }.buttonStyle(.plain)
                        Text("This wipes your onboarding answers, plan, routine progress, and Pro state. You'll be signed out.")
                            .font(.caption).foregroundStyle(AppTheme.secondaryText).padding(.horizontal, 4)
                    }

                    VStack(alignment: .leading, spacing: 12) {
                        sectionLabel("LEGAL")
                        Button { showLegal = true } label: {
                            settingsRow(icon: "doc.text.fill", title: "Terms of Service", danger: false)
                        }.buttonStyle(.plain)
                        Button { showLegal = true } label: {
                            settingsRow(icon: "hand.raised.fill", title: "Privacy Policy", danger: false)
                        }.buttonStyle(.plain)
                        Text("Version 1.0.0 · © 2025 Afromaxx")
                            .font(.caption).foregroundStyle(AppTheme.secondaryText).padding(.horizontal, 4)
                    }

                    Spacer(minLength: 40)
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 30)
            }
            Button { router.goToMain() } label: {
                Image(systemName: "xmark").font(.system(size: 14, weight: .bold)).foregroundStyle(.white)
                    .frame(width: 36, height: 36).background(Color.white.opacity(0.08)).clipShape(Circle())
            }.padding(.top, 14).padding(.leading, 14)
        }
        .alert("Log out?", isPresented: $showLogoutConfirm) {
            Button("Cancel", role: .cancel) { }
            Button("Log Out", role: .destructive) { logout() }
        } message: {
            Text("You'll need to sign in again to access your plan.")
        }
        .alert("Reset everything?", isPresented: $showResetConfirm) {
            Button("Cancel", role: .cancel) { }
            Button("Reset", role: .destructive) { resetAll() }
        } message: {
            Text("This wipes all your data. This cannot be undone.")
        }
        .sheet(isPresented: $showLegal) { LegalView() }
    }

    private func sectionLabel(_ text: String) -> some View {
        Text(text).font(.caption.weight(.bold)).foregroundStyle(AppTheme.gold).padding(.top, 8)
    }

    private func settingsRow(icon: String, title: String, danger: Bool) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon).font(.system(size: 16)).foregroundStyle(danger ? .red : AppTheme.gold).frame(width: 22)
            Text(title).font(.system(size: 15, weight: .semibold)).foregroundStyle(danger ? .red : .white)
            Spacer()
            Image(systemName: "chevron.right").font(.system(size: 12)).foregroundStyle(AppTheme.secondaryText)
        }
        .padding(14).background(AppTheme.card).clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    private func logout() {
        let token = store.accessToken
        store.wipeAll()
        onboardingData.reset()
        Task { await AuthService.shared.signOut(accessToken: token) }
        router.goToSplash()
    }

    private func resetAll() {
        let token = store.accessToken
        store.wipeAll()
        onboardingData.reset()
        Task { await AuthService.shared.signOut(accessToken: token) }
        router.goToSplash()
    }
}

// MARK: - Legal View (Terms of Service + Privacy Policy)

struct LegalView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var selectedTab: LegalTab = .terms

    enum LegalTab: String, CaseIterable {
        case terms = "Terms of Service"
        case privacy = "Privacy Policy"
    }

    var body: some View {
        ZStack(alignment: .topLeading) {
            AppTheme.background.ignoresSafeArea()
            VStack(spacing: 0) {
                // Header
                VStack(spacing: 12) {
                    HStack {
                        Spacer()
                        Button { dismiss() } label: {
                            Image(systemName: "xmark")
                                .font(.system(size: 14, weight: .bold))
                                .foregroundStyle(.white)
                                .frame(width: 36, height: 36)
                                .background(Color.white.opacity(0.08))
                                .clipShape(Circle())
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 16)

                    Text("Legal")
                        .font(.system(size: 28, weight: .heavy, design: .rounded))
                        .foregroundStyle(.white)

                    // Tab toggle
                    HStack(spacing: 0) {
                        ForEach(LegalTab.allCases, id: \.self) { tab in
                            Button { selectedTab = tab } label: {
                                Text(tab.rawValue)
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundStyle(selectedTab == tab ? .black : .white)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 10)
                                    .background(selectedTab == tab ? AppTheme.gold : Color.clear)
                                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                            }.buttonStyle(.plain)
                        }
                    }
                    .background(Color.white.opacity(0.06))
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .padding(.horizontal, 20)
                    .padding(.bottom, 8)
                }
                .background(AppTheme.background)

                // Content
                ScrollView {
                    if selectedTab == .terms {
                        LegalTextView(content: termsOfService)
                    } else {
                        LegalTextView(content: privacyPolicy)
                    }
                }
            }
        }
    }
}

private struct LegalTextView: View {
    let content: [(heading: String?, body: String)]
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            ForEach(Array(content.enumerated()), id: \.offset) { _, section in
                VStack(alignment: .leading, spacing: 6) {
                    if let heading = section.heading {
                        Text(heading)
                            .font(.system(size: 15, weight: .bold))
                            .foregroundStyle(AppTheme.gold)
                    }
                    Text(section.body)
                        .font(.system(size: 14))
                        .foregroundStyle(AppTheme.secondaryText)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(14)
                .background(AppTheme.card)
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 16)
    }
}

// MARK: - Legal Content

private let termsOfService: [(heading: String?, body: String)] = [
    (nil, "Effective Date: May 4, 2025\n\nThese Terms of Service govern your access to and use of the Afromaxx mobile application. By downloading, installing, or using the App, you agree to be bound by these Terms."),
    ("1. Eligibility", "You must be at least 13 years old to use Afromaxx. If you are between 13 and 18, your parent or legal guardian must agree to these Terms on your behalf. By creating an account, you confirm all information you provide is accurate and complete."),
    ("2. Description of Service", "Afromaxx is a personal grooming, appearance, fitness, hair, and skincare coaching application. The App uses the information you enter to generate personalized plans.\n\nThe App does NOT provide medical, dermatological, or clinical advice, diagnose any condition, or replace consultation with a licensed healthcare provider. All content is for informational and motivational purposes only."),
    ("3. Accounts", "You are responsible for maintaining the confidentiality of your account credentials and all activity under your account. Notify us immediately at support@afromaxx.com if you suspect unauthorized access."),
    ("4. Subscriptions and Billing", "Afromaxx offers auto-renewing subscriptions purchased through Apple In-App Purchase:\n• Weekly Plan: $3.99/week\n• Monthly Plan: $12.99/month\n\nBilling is processed by Apple. Cancel anytime via iOS Settings → Apple ID → Subscriptions. Cancellation takes effect at the end of the current billing period. Refunds must be requested through Apple at reportaproblem.apple.com."),
    ("5. Acceptable Use", "You agree not to: use the App for any unlawful purpose; reverse engineer or decompile the App; use bots or scrapers; bypass security features; upload illegal or harmful content; impersonate others; or attempt unauthorized access to our systems."),
    ("6. Intellectual Property", "All content, features, code, graphics, logos, and trademarks in the App are owned by or licensed to Afromaxx. You are granted a limited, non-exclusive, non-transferable license to use the App for personal, non-commercial use only."),
    ("7. Photos and Biometric Data", "The App does not take, collect, or analyze photos of you, and does not collect biometric data."),
    ("8. Disclaimers", "THE APP IS PROVIDED \"AS IS\" WITHOUT WARRANTIES OF ANY KIND. WE DO NOT WARRANT THAT THE APP WILL BE UNINTERRUPTED OR ERROR-FREE, OR THAT ANY RESULTS WILL ACHIEVE A PARTICULAR OUTCOME. RESULTS VARY BY INDIVIDUAL."),
    ("9. Limitation of Liability", "TO THE MAXIMUM EXTENT PERMITTED BY LAW, AFROMAXX SHALL NOT BE LIABLE FOR ANY INDIRECT, INCIDENTAL, SPECIAL, OR CONSEQUENTIAL DAMAGES. OUR TOTAL LIABILITY SHALL NOT EXCEED THE AMOUNT YOU PAID US IN THE 12 MONTHS PRECEDING THE CLAIM, OR $50, WHICHEVER IS GREATER."),
    ("10. Governing Law", "These Terms are governed by the laws of the State of New Jersey, United States. Disputes shall be resolved by binding individual arbitration under AAA Consumer Arbitration Rules. You waive any right to class action participation."),
    ("11. Changes", "We may update these Terms at any time. We will notify you of material changes via in-app notice. Continued use constitutes acceptance."),
    ("12. Contact", "Questions? Email us at support@afromaxx.com\n\n© 2025 Afromaxx · All rights reserved.")
]

private let privacyPolicy: [(heading: String?, body: String)] = [
    (nil, "Effective Date: May 4, 2025\n\nThis Privacy Policy explains how Afromaxx collects, uses, stores, and shares your information. We are committed to protecting your privacy and being fully transparent."),
    ("Information We Collect", "• Email address — account creation and authentication\n• Password — hashed; never stored in plaintext\n• First name — personalization\n• Date of birth — age-appropriate advice\n• Height and weight — BMI calculation\n• Ethnicity (self-selected) — hair and skincare personalization\n• Goals — coaching focus areas\n• Free-text notes — additional context"),
    ("Photos and Biometric Data", "We do not take, collect, or analyze photos of you, and we do not collect biometric data."),
    ("How We Store Your Data", "Authentication tokens are stored in your device's Keychain — Apple's hardware-backed encrypted storage. They are never written to unencrypted storage or iCloud.\n\nWe do not use advertising SDKs, analytics trackers, or any third-party tracking libraries. We do not collect your IP address at the application level."),
    ("Third-Party Services", "• Supabase — account authentication and database\n• OpenAI — generating plans from your first name, age, height, weight, ethnicity, goals, dream look, and notes\n• Apple StoreKit — In-App Purchase processing\n• Resend — transactional email delivery\n\nAll providers are prohibited from using your data for their own purposes beyond providing services to us."),
    ("We Never Sell Your Data", "We do not sell, rent, or trade your personal information to any third party. Ever. We do not use your data for targeted advertising."),
    ("Children's Privacy", "Afromaxx is not directed to children under 13. We do not knowingly collect data from children under 13. If you believe we have such data, contact support@afromaxx.com and we will delete it promptly."),
    ("Your Rights", "You may request a copy of your data, correct inaccuracies, or delete your account at any time via Settings → Reset Everything, or by emailing support@afromaxx.com. We process deletion requests within 30 days.\n\nCalifornia residents have additional rights under CCPA. EU/UK residents have rights under GDPR. Contact us to exercise any of these rights."),
    ("Security", "We implement: Keychain storage for auth tokens, HTTPS/TLS for all network traffic, input validation and sanitization, client-side rate limiting, and anti-tamper protection for subscription status. No method is 100% secure — protect your credentials."),
    ("Changes to This Policy", "We may update this Policy at any time. Material changes will be communicated via in-app notice. Continued use constitutes acceptance."),
    ("Contact", "Questions about your privacy?\n\nAfromaxx\nEmail: support@afromaxx.com\n\nWe aim to respond within 5 business days.\n\n© 2025 Afromaxx · All rights reserved.")
]
