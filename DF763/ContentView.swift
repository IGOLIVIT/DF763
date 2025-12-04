import SwiftUI
import Combine

// MARK: - App Theme Colors
struct AppTheme {
    static let duskBlue = Color("DuskBlue")
    static let amberGlow = Color("AmberGlow")
    static let metallicGray = Color("MetallicGray")
    
    static let duskBlueLight = Color("DuskBlue").opacity(0.7)
    static let amberGlowSoft = Color("AmberGlow").opacity(0.6)
}

// MARK: - Game Data Manager
class GameDataManager: ObservableObject {
    static let shared = GameDataManager()
    
    @Published var totalShards: Int {
        didSet { UserDefaults.standard.set(totalShards, forKey: "totalShards") }
    }
    
    @Published var hasCompletedOnboarding: Bool {
        didSet { UserDefaults.standard.set(hasCompletedOnboarding, forKey: "hasCompletedOnboarding") }
    }
    
    @Published var gameProgress: [String: GameProgress] {
        didSet { saveGameProgress() }
    }
    
    @Published var bestScores: [String: Int] {
        didSet { saveBestScores() }
    }
    
    @Published var currentStreak: Int {
        didSet { UserDefaults.standard.set(currentStreak, forKey: "currentStreak") }
    }
    
    @Published var lastPlayDate: Date? {
        didSet {
            if let date = lastPlayDate {
                UserDefaults.standard.set(date, forKey: "lastPlayDate")
            }
        }
    }
    
    init() {
        self.totalShards = UserDefaults.standard.integer(forKey: "totalShards")
        self.hasCompletedOnboarding = UserDefaults.standard.bool(forKey: "hasCompletedOnboarding")
        self.currentStreak = UserDefaults.standard.integer(forKey: "currentStreak")
        self.lastPlayDate = UserDefaults.standard.object(forKey: "lastPlayDate") as? Date
        self.gameProgress = [:]
        self.bestScores = [:]
        loadGameProgress()
        loadBestScores()
    }
    
    func addShards(_ amount: Int) {
        totalShards += amount
        updateStreak()
    }
    
    func updateStreak() {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        
        if let lastDate = lastPlayDate {
            let lastDay = calendar.startOfDay(for: lastDate)
            let daysDiff = calendar.dateComponents([.day], from: lastDay, to: today).day ?? 0
            
            if daysDiff == 1 {
                currentStreak += 1
            } else if daysDiff > 1 {
                currentStreak = 1
            }
        } else {
            currentStreak = 1
        }
        lastPlayDate = Date()
    }
    
    func completeLevel(game: String, difficulty: Difficulty, level: Int, score: Int) {
        let key = "\(game)_\(difficulty.rawValue)"
        var progress = gameProgress[key] ?? GameProgress(completedLevels: [], highScores: [:])
        
        if !progress.completedLevels.contains(level) {
            progress.completedLevels.append(level)
        }
        
        if let currentHigh = progress.highScores[level] {
            if score > currentHigh {
                progress.highScores[level] = score
            }
        } else {
            progress.highScores[level] = score
        }
        
        gameProgress[key] = progress
        
        let scoreKey = "\(game)_\(difficulty.rawValue)_\(level)"
        if let currentBest = bestScores[scoreKey] {
            if score > currentBest {
                bestScores[scoreKey] = score
            }
        } else {
            bestScores[scoreKey] = score
        }
    }
    
    func isLevelCompleted(game: String, difficulty: Difficulty, level: Int) -> Bool {
        let key = "\(game)_\(difficulty.rawValue)"
        return gameProgress[key]?.completedLevels.contains(level) ?? false
    }
    
    func getCompletedLevelsCount() -> Int {
        var count = 0
        for progress in gameProgress.values {
            count += progress.completedLevels.count
        }
        return count
    }
    
    func resetProgress() {
        totalShards = 0
        gameProgress = [:]
        bestScores = [:]
        currentStreak = 0
        lastPlayDate = nil
        UserDefaults.standard.removeObject(forKey: "totalShards")
        UserDefaults.standard.removeObject(forKey: "gameProgress")
        UserDefaults.standard.removeObject(forKey: "bestScores")
        UserDefaults.standard.removeObject(forKey: "currentStreak")
        UserDefaults.standard.removeObject(forKey: "lastPlayDate")
    }
    
    private func saveGameProgress() {
        if let encoded = try? JSONEncoder().encode(gameProgress) {
            UserDefaults.standard.set(encoded, forKey: "gameProgress")
        }
    }
    
    private func loadGameProgress() {
        if let data = UserDefaults.standard.data(forKey: "gameProgress"),
           let decoded = try? JSONDecoder().decode([String: GameProgress].self, from: data) {
            gameProgress = decoded
        }
    }
    
    private func saveBestScores() {
        if let encoded = try? JSONEncoder().encode(bestScores) {
            UserDefaults.standard.set(encoded, forKey: "bestScores")
        }
    }
    
    private func loadBestScores() {
        if let data = UserDefaults.standard.data(forKey: "bestScores"),
           let decoded = try? JSONDecoder().decode([String: Int].self, from: data) {
            bestScores = decoded
        }
    }
}

struct GameProgress: Codable {
    var completedLevels: [Int]
    var highScores: [Int: Int]
}

enum Difficulty: String, CaseIterable, Codable {
    case easy = "Easy"
    case medium = "Medium"
    case hard = "Hard"
    
    var levelCount: Int {
        switch self {
        case .easy: return 3
        case .medium: return 4
        case .hard: return 5
        }
    }
    
    var shardReward: Int {
        switch self {
        case .easy: return 5
        case .medium: return 10
        case .hard: return 20
        }
    }
}

// MARK: - Main Content View
struct ContentView: View {
    @StateObject private var gameData = GameDataManager.shared
    
    var body: some View {
        Group {
            if gameData.hasCompletedOnboarding {
                MainTabView()
            } else {
                OnboardingView()
            }
        }
        .environmentObject(gameData)
    }
}

// MARK: - Onboarding View
struct OnboardingView: View {
    @EnvironmentObject var gameData: GameDataManager
    @State private var currentPage = 0
    @State private var parallaxOffset: CGFloat = 0
    
    let pages = [
        OnboardingPage(
            title: "Explore Shifting Horizons",
            description: "Journey through mystical landscapes where each horizon reveals new challenges and adventures.",
            iconName: "mountain.2.fill"
        ),
        OnboardingPage(
            title: "Master Three Realms",
            description: "Solve puzzles, navigate labyrinths, and test your reflexes across unique interactive experiences.",
            iconName: "sparkles"
        ),
        OnboardingPage(
            title: "Collect Light Shards",
            description: "Earn crystalline shards as you progress. Each victory brings you closer to illuminating the path ahead.",
            iconName: "diamond.fill"
        ),
        OnboardingPage(
            title: "Begin Your Journey",
            description: "Choose your difficulty, unlock new levels, and discover what lies beyond the shifting horizons.",
            iconName: "arrow.right.circle.fill"
        )
    ]
    
    var body: some View {
        GeometryReader { geometry in
            ZStack {
                // Animated gradient background
                OnboardingBackground(parallaxOffset: parallaxOffset)
                
                VStack(spacing: 0) {
                    TabView(selection: $currentPage) {
                        ForEach(0..<pages.count, id: \.self) { index in
                            OnboardingPageView(page: pages[index], isLastPage: index == pages.count - 1) {
                                withAnimation(.easeInOut(duration: 0.5)) {
                                    gameData.hasCompletedOnboarding = true
                                }
                            }
                            .tag(index)
                        }
                    }
                    .tabViewStyle(.page(indexDisplayMode: .never))
                    .onChange(of: currentPage) { newValue in
                        withAnimation(.easeInOut(duration: 0.8)) {
                            parallaxOffset = CGFloat(newValue) * 30
                        }
                    }
                    
                    // Page indicators
                    HStack(spacing: 12) {
                        ForEach(0..<pages.count, id: \.self) { index in
                            Circle()
                                .fill(currentPage == index ? AppTheme.amberGlow : AppTheme.metallicGray.opacity(0.5))
                                .frame(width: currentPage == index ? 12 : 8, height: currentPage == index ? 12 : 8)
                                .animation(.spring(response: 0.3), value: currentPage)
                        }
                    }
                    .padding(.bottom, 40)
                }
            }
        }
        .ignoresSafeArea()
    }
}

struct OnboardingPage {
    let title: String
    let description: String
    let iconName: String
}

struct OnboardingBackground: View {
    let parallaxOffset: CGFloat
    @State private var animateGradient = false
    
    var body: some View {
        ZStack {
            // Base gradient
            LinearGradient(
                colors: [
                    AppTheme.duskBlue,
                    AppTheme.duskBlue.opacity(0.8),
                    Color(red: 0.1, green: 0.15, blue: 0.25)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            
            // Animated orbs
            Circle()
                .fill(AppTheme.amberGlow.opacity(0.15))
                .frame(width: 300, height: 300)
                .blur(radius: 60)
                .offset(x: -100 + parallaxOffset, y: -200 + (animateGradient ? 20 : -20))
            
            Circle()
                .fill(AppTheme.amberGlow.opacity(0.1))
                .frame(width: 200, height: 200)
                .blur(radius: 40)
                .offset(x: 120 - parallaxOffset * 0.5, y: 300 + (animateGradient ? -15 : 15))
            
            Circle()
                .fill(AppTheme.metallicGray.opacity(0.1))
                .frame(width: 250, height: 250)
                .blur(radius: 50)
                .offset(x: 80 + parallaxOffset * 0.3, y: -100 + (animateGradient ? 10 : -10))
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 4).repeatForever(autoreverses: true)) {
                animateGradient = true
            }
        }
    }
}

struct OnboardingPageView: View {
    let page: OnboardingPage
    let isLastPage: Bool
    let onComplete: () -> Void
    
    @State private var appeared = false
    
    var body: some View {
        VStack(spacing: 40) {
            Spacer()
            
            // Icon with glow
            ZStack {
                Circle()
                    .fill(AppTheme.amberGlow.opacity(0.2))
                    .frame(width: 140, height: 140)
                    .blur(radius: 20)
                
                Circle()
                    .fill(AppTheme.duskBlue)
                    .frame(width: 120, height: 120)
                    .overlay(
                        Circle()
                            .stroke(AppTheme.amberGlow.opacity(0.5), lineWidth: 2)
                    )
                
                Image(systemName: page.iconName)
                    .font(.system(size: 50))
                    .foregroundColor(AppTheme.amberGlow)
            }
            .scaleEffect(appeared ? 1 : 0.5)
            .opacity(appeared ? 1 : 0)
            
            VStack(spacing: 20) {
                Text(page.title)
                    .font(.system(size: 28, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                    .multilineTextAlignment(.center)
                
                Text(page.description)
                    .font(.system(size: 17, weight: .regular, design: .rounded))
                    .foregroundColor(AppTheme.metallicGray)
                    .multilineTextAlignment(.center)
                    .lineSpacing(4)
                    .padding(.horizontal, 32)
            }
            .offset(y: appeared ? 0 : 30)
            .opacity(appeared ? 1 : 0)
            
            Spacer()
            
            if isLastPage {
                Button(action: onComplete) {
                    Text("Start Journey")
                        .font(.system(size: 18, weight: .semibold, design: .rounded))
                        .foregroundColor(AppTheme.duskBlue)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 18)
                        .background(AppTheme.amberGlow)
                        .cornerRadius(16)
                        .shadow(color: AppTheme.amberGlow.opacity(0.4), radius: 12, y: 4)
                }
                .padding(.horizontal, 40)
                .padding(.bottom, 60)
                .scaleEffect(appeared ? 1 : 0.9)
                .opacity(appeared ? 1 : 0)
            } else {
                Spacer()
                    .frame(height: 80)
            }
        }
        .onAppear {
            withAnimation(.easeOut(duration: 0.6).delay(0.1)) {
                appeared = true
            }
        }
        .onDisappear {
            appeared = false
        }
    }
}

// MARK: - Main Tab View
struct MainTabView: View {
    @State private var selectedTab = 0
    
    var body: some View {
        TabView(selection: $selectedTab) {
            HomeView()
                .tabItem {
                    Image(systemName: "house.fill")
                    Text("Home")
                }
                .tag(0)
            
            GamesListView()
                .tabItem {
                    Image(systemName: "gamecontroller.fill")
                    Text("Games")
                }
                .tag(1)
            
            SettingsView()
                .tabItem {
                    Image(systemName: "gearshape.fill")
                    Text("Settings")
                }
                .tag(2)
        }
        .tint(AppTheme.amberGlow)
    }
}

// MARK: - Home View
struct HomeView: View {
    @EnvironmentObject var gameData: GameDataManager
    @State private var appeared = false
    @State private var animateBackground = false
    
    var body: some View {
        NavigationStack {
            ZStack {
                // Background
                HomeBackground(animate: animateBackground)
                
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 24) {
                        // Shards display
                        ShardsDisplayCard(shards: gameData.totalShards)
                            .padding(.top, 20)
                            .opacity(appeared ? 1 : 0)
                            .offset(y: appeared ? 0 : -20)
                        
                        // Quick stats
                        HStack(spacing: 16) {
                            StatCard(title: "Levels", value: "\(gameData.getCompletedLevelsCount())", icon: "flag.fill")
                            StatCard(title: "Streak", value: "\(gameData.currentStreak)", icon: "flame.fill")
                        }
                        .padding(.horizontal, 20)
                        .opacity(appeared ? 1 : 0)
                        .offset(y: appeared ? 0 : 20)
                        
                        // Game cards
                        VStack(spacing: 16) {
                            Text("Choose Your Path")
                                .font(.system(size: 22, weight: .bold, design: .rounded))
                                .foregroundColor(.white)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(.horizontal, 20)
                            
                            NavigationLink(destination: ShiftingTilesGameView()) {
                                GameCard(
                                    title: "Shifting Tiles Quest",
                                    description: "Connect energy paths through glowing tiles",
                                    icon: "square.grid.3x3.fill",
                                    gradient: [AppTheme.amberGlow, AppTheme.amberGlow.opacity(0.7)]
                                )
                            }
                            
                            NavigationLink(destination: LabyrinthGameView()) {
                                GameCard(
                                    title: "Pulse of the Labyrinth",
                                    description: "Guide light through winding mazes",
                                    icon: "circle.hexagongrid.fill",
                                    gradient: [AppTheme.metallicGray, AppTheme.metallicGray.opacity(0.7)]
                                )
                            }
                            
                            NavigationLink(destination: RhythmGameView()) {
                                GameCard(
                                    title: "Rhythm Sparks Trial",
                                    description: "Test your timing with dancing sparks",
                                    icon: "waveform.path.ecg",
                                    gradient: [Color(red: 0.6, green: 0.5, blue: 0.8), Color(red: 0.4, green: 0.3, blue: 0.6)]
                                )
                            }
                        }
                        .padding(.horizontal, 20)
                        .opacity(appeared ? 1 : 0)
                        .offset(y: appeared ? 0 : 30)
                        
                        Spacer(minLength: 100)
                    }
                }
            }
            .navigationBarHidden(true)
        }
        .onAppear {
            withAnimation(.easeOut(duration: 0.6)) {
                appeared = true
            }
            withAnimation(.easeInOut(duration: 5).repeatForever(autoreverses: true)) {
                animateBackground = true
            }
        }
    }
}

struct HomeBackground: View {
    let animate: Bool
    
    var body: some View {
        ZStack {
            AppTheme.duskBlue
            
            // Gradient overlay
            LinearGradient(
                colors: [
                    AppTheme.duskBlue,
                    Color(red: 0.08, green: 0.12, blue: 0.22)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            
            // Ambient orbs
            Circle()
                .fill(AppTheme.amberGlow.opacity(0.08))
                .frame(width: 400, height: 400)
                .blur(radius: 80)
                .offset(x: animate ? -50 : -80, y: -300)
            
            Circle()
                .fill(AppTheme.metallicGray.opacity(0.06))
                .frame(width: 300, height: 300)
                .blur(radius: 60)
                .offset(x: animate ? 100 : 130, y: 400)
        }
        .ignoresSafeArea()
    }
}

struct ShardsDisplayCard: View {
    let shards: Int
    @State private var glowAnimation = false
    
    var body: some View {
        HStack(spacing: 16) {
            ZStack {
                Circle()
                    .fill(AppTheme.amberGlow.opacity(0.2))
                    .frame(width: 60, height: 60)
                    .blur(radius: glowAnimation ? 12 : 8)
                
                Image(systemName: "diamond.fill")
                    .font(.system(size: 28))
                    .foregroundColor(AppTheme.amberGlow)
            }
            
            VStack(alignment: .leading, spacing: 4) {
                Text("Light Shards")
                    .font(.system(size: 14, weight: .medium, design: .rounded))
                    .foregroundColor(AppTheme.metallicGray)
                
                Text("\(shards)")
                    .font(.system(size: 32, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
            }
            
            Spacer()
        }
        .padding(20)
        .background(
            RoundedRectangle(cornerRadius: 20)
                .fill(AppTheme.duskBlue.opacity(0.8))
                .overlay(
                    RoundedRectangle(cornerRadius: 20)
                        .stroke(AppTheme.amberGlow.opacity(0.3), lineWidth: 1)
                )
        )
        .padding(.horizontal, 20)
        .onAppear {
            withAnimation(.easeInOut(duration: 2).repeatForever(autoreverses: true)) {
                glowAnimation = true
            }
        }
    }
}

struct StatCard: View {
    let title: String
    let value: String
    let icon: String
    
    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: icon)
                .font(.system(size: 24))
                .foregroundColor(AppTheme.amberGlow)
            
            Text(value)
                .font(.system(size: 24, weight: .bold, design: .rounded))
                .foregroundColor(.white)
            
            Text(title)
                .font(.system(size: 12, weight: .medium, design: .rounded))
                .foregroundColor(AppTheme.metallicGray)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 20)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color.white.opacity(0.05))
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .stroke(AppTheme.metallicGray.opacity(0.2), lineWidth: 1)
                )
        )
    }
}

struct GameCard: View {
    let title: String
    let description: String
    let icon: String
    let gradient: [Color]
    
    @State private var isPressed = false
    
    var body: some View {
        HStack(spacing: 16) {
            ZStack {
                Circle()
                    .fill(
                        LinearGradient(colors: gradient, startPoint: .topLeading, endPoint: .bottomTrailing)
                    )
                    .frame(width: 56, height: 56)
                
                Image(systemName: icon)
                    .font(.system(size: 24))
                    .foregroundColor(.white)
            }
            
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.system(size: 18, weight: .semibold, design: .rounded))
                    .foregroundColor(.white)
                
                Text(description)
                    .font(.system(size: 13, weight: .regular, design: .rounded))
                    .foregroundColor(AppTheme.metallicGray)
                    .lineLimit(2)
            }
            
            Spacer()
            
            Image(systemName: "chevron.right")
                .font(.system(size: 16, weight: .semibold))
                .foregroundColor(AppTheme.metallicGray.opacity(0.6))
        }
        .padding(20)
        .background(
            RoundedRectangle(cornerRadius: 20)
                .fill(Color.white.opacity(0.05))
                .overlay(
                    RoundedRectangle(cornerRadius: 20)
                        .stroke(gradient[0].opacity(0.3), lineWidth: 1)
                )
        )
        .scaleEffect(isPressed ? 0.98 : 1)
        .animation(.spring(response: 0.3), value: isPressed)
    }
}

// MARK: - Games List View
struct GamesListView: View {
    @State private var appeared = false
    
    var body: some View {
        NavigationStack {
            ZStack {
                AppTheme.duskBlue.ignoresSafeArea()
                
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 24) {
                        Text("Game Realms")
                            .font(.system(size: 32, weight: .bold, design: .rounded))
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.horizontal, 20)
                            .padding(.top, 20)
                        
                        VStack(spacing: 20) {
                            NavigationLink(destination: ShiftingTilesGameView()) {
                                LargeGameCard(
                                    title: "Shifting Tiles Quest",
                                    description: "Rearrange glowing tiles to connect energy paths. Each puzzle brings new challenges.",
                                    icon: "square.grid.3x3.fill",
                                    accentColor: AppTheme.amberGlow
                                )
                            }
                            .opacity(appeared ? 1 : 0)
                            .offset(y: appeared ? 0 : 30)
                            
                            NavigationLink(destination: LabyrinthGameView()) {
                                LargeGameCard(
                                    title: "Pulse of the Labyrinth",
                                    description: "Navigate through mystical mazes. Guide the light orb to safety.",
                                    icon: "circle.hexagongrid.fill",
                                    accentColor: AppTheme.metallicGray
                                )
                            }
                            .opacity(appeared ? 1 : 0)
                            .offset(y: appeared ? 0 : 40)
                            
                            NavigationLink(destination: RhythmGameView()) {
                                LargeGameCard(
                                    title: "Rhythm Sparks Trial",
                                    description: "Tap sparks with perfect timing. Test your reflexes and rhythm.",
                                    icon: "waveform.path.ecg",
                                    accentColor: Color(red: 0.6, green: 0.5, blue: 0.8)
                                )
                            }
                            .opacity(appeared ? 1 : 0)
                            .offset(y: appeared ? 0 : 50)
                        }
                        .padding(.horizontal, 20)
                        
                        Spacer(minLength: 100)
                    }
                }
            }
            .navigationBarHidden(true)
        }
        .onAppear {
            withAnimation(.easeOut(duration: 0.5)) {
                appeared = true
            }
        }
    }
}

struct LargeGameCard: View {
    let title: String
    let description: String
    let icon: String
    let accentColor: Color
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                ZStack {
                    Circle()
                        .fill(accentColor.opacity(0.2))
                        .frame(width: 70, height: 70)
                    
                    Image(systemName: icon)
                        .font(.system(size: 32))
                        .foregroundColor(accentColor)
                }
                
                Spacer()
                
                Image(systemName: "arrow.right.circle.fill")
                    .font(.system(size: 32))
                    .foregroundColor(accentColor.opacity(0.6))
            }
            
            VStack(alignment: .leading, spacing: 8) {
                Text(title)
                    .font(.system(size: 22, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                
                Text(description)
                    .font(.system(size: 15, weight: .regular, design: .rounded))
                    .foregroundColor(AppTheme.metallicGray)
                    .lineSpacing(4)
            }
        }
        .padding(24)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 24)
                .fill(
                    LinearGradient(
                        colors: [Color.white.opacity(0.08), Color.white.opacity(0.03)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 24)
                        .stroke(accentColor.opacity(0.3), lineWidth: 1)
                )
        )
    }
}

// MARK: - Settings View
struct SettingsView: View {
    @EnvironmentObject var gameData: GameDataManager
    @State private var showResetAlert = false
    @State private var appeared = false
    
    var body: some View {
        NavigationStack {
            ZStack {
                AppTheme.duskBlue.ignoresSafeArea()
                
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 24) {
                        Text("Progress & Stats")
                            .font(.system(size: 32, weight: .bold, design: .rounded))
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.horizontal, 20)
                            .padding(.top, 20)
                        
                        // Stats section
                        VStack(spacing: 16) {
                            StatsRow(label: "Total Light Shards", value: "\(gameData.totalShards)", icon: "diamond.fill")
                            StatsRow(label: "Levels Completed", value: "\(gameData.getCompletedLevelsCount())", icon: "flag.fill")
                            StatsRow(label: "Current Streak", value: "\(gameData.currentStreak) days", icon: "flame.fill")
                        }
                        .padding(20)
                        .background(
                            RoundedRectangle(cornerRadius: 20)
                                .fill(Color.white.opacity(0.05))
                        )
                        .padding(.horizontal, 20)
                        .opacity(appeared ? 1 : 0)
                        .offset(y: appeared ? 0 : 20)
                        
                        // Game progress
                        VStack(alignment: .leading, spacing: 16) {
                            Text("Game Progress")
                                .font(.system(size: 18, weight: .semibold, design: .rounded))
                                .foregroundColor(.white)
                            
                            GameProgressRow(gameName: "Shifting Tiles", gameKey: "tiles", gameData: gameData)
                            GameProgressRow(gameName: "Labyrinth", gameKey: "labyrinth", gameData: gameData)
                            GameProgressRow(gameName: "Rhythm Sparks", gameKey: "rhythm", gameData: gameData)
                        }
                        .padding(20)
                        .background(
                            RoundedRectangle(cornerRadius: 20)
                                .fill(Color.white.opacity(0.05))
                        )
                        .padding(.horizontal, 20)
                        .opacity(appeared ? 1 : 0)
                        .offset(y: appeared ? 0 : 30)
                        
                        // Reset button
                        Button(action: { showResetAlert = true }) {
                            HStack {
                                Image(systemName: "arrow.counterclockwise")
                                Text("Reset All Progress")
                            }
                            .font(.system(size: 16, weight: .semibold, design: .rounded))
                            .foregroundColor(.red.opacity(0.8))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 16)
                            .background(
                                RoundedRectangle(cornerRadius: 14)
                                    .fill(Color.red.opacity(0.1))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 14)
                                            .stroke(Color.red.opacity(0.3), lineWidth: 1)
                                    )
                            )
                        }
                        .padding(.horizontal, 20)
                        .padding(.top, 20)
                        .opacity(appeared ? 1 : 0)
                        
                        Spacer(minLength: 100)
                    }
                }
            }
            .navigationBarHidden(true)
            .alert("Reset Progress", isPresented: $showResetAlert) {
                Button("Cancel", role: .cancel) { }
                Button("Reset", role: .destructive) {
                    gameData.resetProgress()
                }
            } message: {
                Text("This will delete all your progress, shards, and scores. This action cannot be undone.")
            }
        }
        .onAppear {
            withAnimation(.easeOut(duration: 0.5)) {
                appeared = true
            }
        }
    }
}

struct StatsRow: View {
    let label: String
    let value: String
    let icon: String
    
    var body: some View {
        HStack {
            Image(systemName: icon)
                .font(.system(size: 20))
                .foregroundColor(AppTheme.amberGlow)
                .frame(width: 32)
            
            Text(label)
                .font(.system(size: 16, weight: .medium, design: .rounded))
                .foregroundColor(AppTheme.metallicGray)
            
            Spacer()
            
            Text(value)
                .font(.system(size: 18, weight: .bold, design: .rounded))
                .foregroundColor(.white)
        }
        .padding(.vertical, 8)
    }
}

struct GameProgressRow: View {
    let gameName: String
    let gameKey: String
    let gameData: GameDataManager
    
    var completedCount: Int {
        var count = 0
        for difficulty in Difficulty.allCases {
            let key = "\(gameKey)_\(difficulty.rawValue)"
            count += gameData.gameProgress[key]?.completedLevels.count ?? 0
        }
        return count
    }
    
    var totalLevels: Int {
        Difficulty.allCases.reduce(0) { $0 + $1.levelCount }
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(gameName)
                    .font(.system(size: 15, weight: .medium, design: .rounded))
                    .foregroundColor(.white)
                
                Spacer()
                
                Text("\(completedCount)/\(totalLevels)")
                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                    .foregroundColor(AppTheme.amberGlow)
            }
            
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 4)
                        .fill(AppTheme.metallicGray.opacity(0.2))
                    
                    RoundedRectangle(cornerRadius: 4)
                        .fill(AppTheme.amberGlow)
                        .frame(width: geo.size.width * CGFloat(completedCount) / CGFloat(totalLevels))
                }
            }
            .frame(height: 8)
        }
        .padding(.vertical, 4)
    }
}

// MARK: - Game Base Components
struct GameBackground: View {
    let accentColor: Color
    @State private var animate = false
    
    var body: some View {
        ZStack {
            AppTheme.duskBlue
            
            Circle()
                .fill(accentColor.opacity(0.1))
                .frame(width: 300, height: 300)
                .blur(radius: 60)
                .offset(x: animate ? -30 : -60, y: -200)
            
            Circle()
                .fill(accentColor.opacity(0.05))
                .frame(width: 200, height: 200)
                .blur(radius: 40)
                .offset(x: animate ? 80 : 100, y: 300)
        }
        .ignoresSafeArea()
        .onAppear {
            withAnimation(.easeInOut(duration: 4).repeatForever(autoreverses: true)) {
                animate = true
            }
        }
    }
}

struct DifficultySelector: View {
    @Binding var selectedDifficulty: Difficulty
    
    var body: some View {
        HStack(spacing: 12) {
            ForEach(Difficulty.allCases, id: \.self) { difficulty in
                Button(action: { selectedDifficulty = difficulty }) {
                    Text(difficulty.rawValue)
                        .font(.system(size: 14, weight: .semibold, design: .rounded))
                        .foregroundColor(selectedDifficulty == difficulty ? AppTheme.duskBlue : AppTheme.metallicGray)
                        .padding(.horizontal, 20)
                        .padding(.vertical, 10)
                        .background(
                            RoundedRectangle(cornerRadius: 12)
                                .fill(selectedDifficulty == difficulty ? AppTheme.amberGlow : Color.white.opacity(0.1))
                        )
                }
            }
        }
    }
}

struct LevelSelector: View {
    let difficulty: Difficulty
    let gameKey: String
    @Binding var selectedLevel: Int
    @EnvironmentObject var gameData: GameDataManager
    
    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 12) {
                ForEach(1...difficulty.levelCount, id: \.self) { level in
                    let isCompleted = gameData.isLevelCompleted(game: gameKey, difficulty: difficulty, level: level)
                    
                    Button(action: { selectedLevel = level }) {
                        VStack(spacing: 4) {
                            ZStack {
                                Circle()
                                    .fill(selectedLevel == level ? AppTheme.amberGlow : (isCompleted ? AppTheme.amberGlow.opacity(0.3) : Color.white.opacity(0.1)))
                                    .frame(width: 50, height: 50)
                                
                                if isCompleted {
                                    Image(systemName: "checkmark")
                                        .font(.system(size: 18, weight: .bold))
                                        .foregroundColor(selectedLevel == level ? AppTheme.duskBlue : AppTheme.amberGlow)
                                } else {
                                    Text("\(level)")
                                        .font(.system(size: 18, weight: .bold, design: .rounded))
                                        .foregroundColor(selectedLevel == level ? AppTheme.duskBlue : .white)
                                }
                            }
                            
                            Text("Level \(level)")
                                .font(.system(size: 11, weight: .medium, design: .rounded))
                                .foregroundColor(AppTheme.metallicGray)
                        }
                    }
                }
            }
            .padding(.horizontal, 20)
        }
    }
}

struct GameResultView: View {
    let score: Int
    let maxScore: Int
    let shardsEarned: Int
    let onContinue: () -> Void
    let onReplay: () -> Void
    
    @State private var appeared = false
    
    var body: some View {
        VStack(spacing: 32) {
            Spacer()
            
            // Result icon
            ZStack {
                Circle()
                    .fill(AppTheme.amberGlow.opacity(0.2))
                    .frame(width: 140, height: 140)
                    .blur(radius: 20)
                
                Circle()
                    .fill(AppTheme.duskBlue)
                    .frame(width: 120, height: 120)
                    .overlay(
                        Circle()
                            .stroke(AppTheme.amberGlow, lineWidth: 3)
                    )
                
                Image(systemName: score >= maxScore / 2 ? "star.fill" : "star.leadinghalf.filled")
                    .font(.system(size: 50))
                    .foregroundColor(AppTheme.amberGlow)
            }
            .scaleEffect(appeared ? 1 : 0.5)
            .opacity(appeared ? 1 : 0)
            
            VStack(spacing: 16) {
                Text(score >= maxScore ? "Perfect!" : (score >= maxScore / 2 ? "Well Done!" : "Keep Trying!"))
                    .font(.system(size: 32, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                
                Text("Score: \(score)/\(maxScore)")
                    .font(.system(size: 20, weight: .medium, design: .rounded))
                    .foregroundColor(AppTheme.metallicGray)
                
                if shardsEarned > 0 {
                    HStack(spacing: 8) {
                        Image(systemName: "diamond.fill")
                            .foregroundColor(AppTheme.amberGlow)
                        Text("+\(shardsEarned) Shards")
                            .font(.system(size: 18, weight: .semibold, design: .rounded))
                            .foregroundColor(AppTheme.amberGlow)
                    }
                    .padding(.top, 8)
                }
            }
            .offset(y: appeared ? 0 : 30)
            .opacity(appeared ? 1 : 0)
            
            Spacer()
            
            VStack(spacing: 12) {
                Button(action: onContinue) {
                    Text("Continue")
                        .font(.system(size: 18, weight: .semibold, design: .rounded))
                        .foregroundColor(AppTheme.duskBlue)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 18)
                        .background(AppTheme.amberGlow)
                        .cornerRadius(16)
                }
                
                Button(action: onReplay) {
                    Text("Play Again")
                        .font(.system(size: 18, weight: .semibold, design: .rounded))
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 18)
                        .background(Color.white.opacity(0.1))
                        .cornerRadius(16)
                        .overlay(
                            RoundedRectangle(cornerRadius: 16)
                                .stroke(AppTheme.metallicGray.opacity(0.3), lineWidth: 1)
                        )
                }
            }
            .padding(.horizontal, 40)
            .padding(.bottom, 40)
            .opacity(appeared ? 1 : 0)
        }
        .onAppear {
            withAnimation(.easeOut(duration: 0.6)) {
                appeared = true
            }
        }
    }
}

// MARK: - Game 1: Shifting Tiles Quest
struct ShiftingTilesGameView: View {
    @Environment(\.dismiss) var dismiss
    @EnvironmentObject var gameData: GameDataManager
    
    @State private var selectedDifficulty: Difficulty = .easy
    @State private var selectedLevel: Int = 1
    @State private var isPlaying = false
    @State private var showResult = false
    @State private var lastScore = 0
    @State private var shardsEarned = 0
    
    var body: some View {
        ZStack {
            GameBackground(accentColor: AppTheme.amberGlow)
            
            if showResult {
                GameResultView(
                    score: lastScore,
                    maxScore: getMaxScore(),
                    shardsEarned: shardsEarned,
                    onContinue: {
                        showResult = false
                        isPlaying = false
                    },
                    onReplay: {
                        showResult = false
                        isPlaying = true
                    }
                )
            } else if isPlaying {
                ShiftingTilesPlayView(
                    difficulty: selectedDifficulty,
                    level: selectedLevel,
                    onComplete: { score in
                        lastScore = score
                        let maxScore = getMaxScore()
                        if score >= maxScore / 2 {
                            shardsEarned = selectedDifficulty.shardReward
                            gameData.addShards(shardsEarned)
                            gameData.completeLevel(game: "tiles", difficulty: selectedDifficulty, level: selectedLevel, score: score)
                        } else {
                            shardsEarned = 0
                        }
                        showResult = true
                    },
                    onBack: {
                        isPlaying = false
                    }
                )
            } else {
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 24) {
                        // Header
                        HStack {
                            Button(action: { dismiss() }) {
                                Image(systemName: "chevron.left")
                                    .font(.system(size: 20, weight: .semibold))
                                    .foregroundColor(.white)
                                    .frame(width: 44, height: 44)
                                    .background(Color.white.opacity(0.1))
                                    .cornerRadius(12)
                            }
                            
                            Spacer()
                            
                            Text("Shifting Tiles Quest")
                                .font(.system(size: 20, weight: .bold, design: .rounded))
                                .foregroundColor(.white)
                            
                            Spacer()
                            
                            Color.clear.frame(width: 44, height: 44)
                        }
                        .padding(.horizontal, 20)
                        .padding(.top, 20)
                        
                        // Instructions
                        VStack(alignment: .leading, spacing: 12) {
                            Text("How to Play")
                                .font(.system(size: 18, weight: .semibold, design: .rounded))
                                .foregroundColor(.white)
                            
                            Text("Tap tiles to rotate them and connect all energy paths. Create a complete circuit from start to finish. Fewer moves = higher score!")
                                .font(.system(size: 15, weight: .regular, design: .rounded))
                                .foregroundColor(AppTheme.metallicGray)
                                .lineSpacing(4)
                        }
                        .padding(20)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(
                            RoundedRectangle(cornerRadius: 16)
                                .fill(Color.white.opacity(0.05))
                        )
                        .padding(.horizontal, 20)
                        
                        // Difficulty
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Select Difficulty")
                                .font(.system(size: 16, weight: .semibold, design: .rounded))
                                .foregroundColor(.white)
                                .padding(.horizontal, 20)
                            
                            DifficultySelector(selectedDifficulty: $selectedDifficulty)
                                .padding(.horizontal, 20)
                        }
                        
                        // Levels
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Select Level")
                                .font(.system(size: 16, weight: .semibold, design: .rounded))
                                .foregroundColor(.white)
                                .padding(.horizontal, 20)
                            
                            LevelSelector(difficulty: selectedDifficulty, gameKey: "tiles", selectedLevel: $selectedLevel)
                        }
                        
                        // Play button
                        Button(action: { isPlaying = true }) {
                            Text("Start Puzzle")
                                .font(.system(size: 18, weight: .semibold, design: .rounded))
                                .foregroundColor(AppTheme.duskBlue)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 18)
                                .background(AppTheme.amberGlow)
                                .cornerRadius(16)
                                .shadow(color: AppTheme.amberGlow.opacity(0.4), radius: 12, y: 4)
                        }
                        .padding(.horizontal, 20)
                        .padding(.top, 20)
                        
                        Spacer(minLength: 100)
                    }
                }
            }
        }
        .navigationBarHidden(true)
        .onChange(of: selectedDifficulty) { _ in
            selectedLevel = 1
        }
    }
    
    func getMaxScore() -> Int {
        let gridSize = getGridSize()
        return gridSize * gridSize * 10
    }
    
    func getGridSize() -> Int {
        switch selectedDifficulty {
        case .easy: return 3 + selectedLevel - 1
        case .medium: return 4 + selectedLevel - 1
        case .hard: return 5 + selectedLevel - 1
        }
    }
}

struct ShiftingTilesPlayView: View {
    let difficulty: Difficulty
    let level: Int
    let onComplete: (Int) -> Void
    let onBack: () -> Void
    
    @State private var tiles: [[Int]] = [] // 0=empty, 1-15=number
    @State private var emptyPos: (Int, Int) = (0, 0)
    @State private var moves = 0
    @State private var isComplete = false
    @State private var animatingTile: (Int, Int)? = nil
    
    var gridSize: Int {
        switch difficulty {
        case .easy: return 3
        case .medium: return 4
        case .hard: return 4 + min(level - 1, 1) // 4 or 5
        }
    }
    
    var body: some View {
        VStack(spacing: 20) {
            // Header
            HStack {
                Button(action: onBack) {
                    Image(systemName: "xmark")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundColor(.white)
                        .frame(width: 40, height: 40)
                        .background(Color.white.opacity(0.1))
                        .cornerRadius(10)
                }
                
                Spacer()
                
                VStack(spacing: 2) {
                    Text("Moves")
                        .font(.system(size: 12, weight: .medium, design: .rounded))
                        .foregroundColor(AppTheme.metallicGray)
                    Text("\(moves)")
                        .font(.system(size: 24, weight: .bold, design: .rounded))
                        .foregroundColor(.white)
                }
                
                Spacer()
                
                Color.clear.frame(width: 40, height: 40)
            }
            .padding(.horizontal, 20)
            .padding(.top, 20)
            
            // Instructions
            Text("Tap a tile next to the empty space to slide it")
                .font(.system(size: 14, weight: .medium, design: .rounded))
                .foregroundColor(AppTheme.metallicGray)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 20)
            
            Spacer()
            
            // Grid
            GeometryReader { geo in
                let availableWidth = geo.size.width - 40
                let tileSize = min(availableWidth / CGFloat(gridSize), 90)
                
                VStack(spacing: 4) {
                    ForEach(0..<gridSize, id: \.self) { row in
                        HStack(spacing: 4) {
                            ForEach(0..<gridSize, id: \.self) { col in
                                if row < tiles.count && col < tiles[row].count {
                                    SlideTileView(
                                        number: tiles[row][col],
                                        size: tileSize,
                                        isAnimating: animatingTile?.0 == row && animatingTile?.1 == col
                                    )
                                    .onTapGesture {
                                        slideTile(row: row, col: col)
                                    }
                                }
                            }
                        }
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .padding(.horizontal, 20)
            
            Spacer()
            
            // Complete button
            if isComplete {
                Button(action: {
                    let maxScore = gridSize * gridSize * 10
                    let score = max(10, maxScore - moves)
                    onComplete(score)
                }) {
                    Text("Complete!")
                        .font(.system(size: 18, weight: .semibold, design: .rounded))
                        .foregroundColor(AppTheme.duskBlue)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 18)
                        .background(AppTheme.amberGlow)
                        .cornerRadius(16)
                }
                .padding(.horizontal, 20)
                .transition(.scale.combined(with: .opacity))
            }
            
            Spacer(minLength: 40)
        }
        .onAppear {
            generatePuzzle()
        }
    }
    
    func generatePuzzle() {
        // Create solved state: 1,2,3...n, 0 (empty)
        var numbers: [Int] = []
        for i in 1..<(gridSize * gridSize) {
            numbers.append(i)
        }
        numbers.append(0) // Empty space
        
        // Create 2D grid
        tiles = []
        for row in 0..<gridSize {
            var tileRow: [Int] = []
            for col in 0..<gridSize {
                tileRow.append(numbers[row * gridSize + col])
            }
            tiles.append(tileRow)
        }
        emptyPos = (gridSize - 1, gridSize - 1)
        
        // Shuffle by making valid moves (ensures solvability)
        let shuffleMoves = 20 + level * 10 + (difficulty == .hard ? 30 : (difficulty == .medium ? 15 : 0))
        for _ in 0..<shuffleMoves {
            let neighbors = getValidNeighbors()
            if let randomNeighbor = neighbors.randomElement() {
                swapWithEmpty(row: randomNeighbor.0, col: randomNeighbor.1, animate: false)
            }
        }
        moves = 0
        checkCompletion()
    }
    
    func getValidNeighbors() -> [(Int, Int)] {
        var neighbors: [(Int, Int)] = []
        let directions = [(-1, 0), (1, 0), (0, -1), (0, 1)]
        for (dr, dc) in directions {
            let newRow = emptyPos.0 + dr
            let newCol = emptyPos.1 + dc
            if newRow >= 0 && newRow < gridSize && newCol >= 0 && newCol < gridSize {
                neighbors.append((newRow, newCol))
            }
        }
        return neighbors
    }
    
    func slideTile(row: Int, col: Int) {
        guard !isComplete else { return }
        
        // Check if tile is adjacent to empty space
        let isAdjacent = (abs(row - emptyPos.0) == 1 && col == emptyPos.1) ||
                         (abs(col - emptyPos.1) == 1 && row == emptyPos.0)
        
        if isAdjacent {
            swapWithEmpty(row: row, col: col, animate: true)
            moves += 1
            checkCompletion()
        }
    }
    
    func swapWithEmpty(row: Int, col: Int, animate: Bool) {
        if animate {
            animatingTile = (row, col)
        }
        
        withAnimation(animate ? .spring(response: 0.2, dampingFraction: 0.8) : nil) {
            tiles[emptyPos.0][emptyPos.1] = tiles[row][col]
            tiles[row][col] = 0
            emptyPos = (row, col)
        }
        
        if animate {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
                animatingTile = nil
            }
        }
    }
    
    func checkCompletion() {
        var expected = 1
        for row in 0..<gridSize {
            for col in 0..<gridSize {
                if row == gridSize - 1 && col == gridSize - 1 {
                    if tiles[row][col] != 0 {
                        isComplete = false
                        return
                    }
                } else {
                    if tiles[row][col] != expected {
                        isComplete = false
                        return
                    }
                    expected += 1
                }
            }
        }
        withAnimation(.easeInOut(duration: 0.3)) {
            isComplete = true
        }
    }
}

struct SlideTileView: View {
    let number: Int
    let size: CGFloat
    let isAnimating: Bool
    
    var body: some View {
        ZStack {
            if number == 0 {
                RoundedRectangle(cornerRadius: 8)
                    .fill(Color.white.opacity(0.05))
                    .frame(width: size, height: size)
            } else {
                RoundedRectangle(cornerRadius: 8)
                    .fill(
                        LinearGradient(
                            colors: [AppTheme.amberGlow.opacity(0.8), AppTheme.amberGlow.opacity(0.5)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 8)
                            .stroke(AppTheme.amberGlow, lineWidth: 2)
                    )
                    .shadow(color: AppTheme.amberGlow.opacity(0.3), radius: 4)
                    .frame(width: size, height: size)
                
                Text("\(number)")
                    .font(.system(size: size * 0.4, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
            }
        }
        .scaleEffect(isAnimating ? 1.05 : 1)
    }
}


// MARK: - Game 2: Pulse of the Labyrinth
struct LabyrinthGameView: View {
    @Environment(\.dismiss) var dismiss
    @EnvironmentObject var gameData: GameDataManager
    
    @State private var selectedDifficulty: Difficulty = .easy
    @State private var selectedLevel: Int = 1
    @State private var isPlaying = false
    @State private var showResult = false
    @State private var lastScore = 0
    @State private var shardsEarned = 0
    
    var body: some View {
        ZStack {
            GameBackground(accentColor: AppTheme.metallicGray)
            
            if showResult {
                GameResultView(
                    score: lastScore,
                    maxScore: 100,
                    shardsEarned: shardsEarned,
                    onContinue: {
                        showResult = false
                        isPlaying = false
                    },
                    onReplay: {
                        showResult = false
                        isPlaying = true
                    }
                )
            } else if isPlaying {
                LabyrinthPlayView(
                    difficulty: selectedDifficulty,
                    level: selectedLevel,
                    onComplete: { score in
                        lastScore = score
                        if score >= 50 {
                            shardsEarned = selectedDifficulty.shardReward
                            gameData.addShards(shardsEarned)
                            gameData.completeLevel(game: "labyrinth", difficulty: selectedDifficulty, level: selectedLevel, score: score)
                        } else {
                            shardsEarned = 0
                        }
                        showResult = true
                    },
                    onBack: {
                        isPlaying = false
                    }
                )
            } else {
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 24) {
                        // Header
                        HStack {
                            Button(action: { dismiss() }) {
                                Image(systemName: "chevron.left")
                                    .font(.system(size: 20, weight: .semibold))
                                    .foregroundColor(.white)
                                    .frame(width: 44, height: 44)
                                    .background(Color.white.opacity(0.1))
                                    .cornerRadius(12)
                            }
                            
                            Spacer()
                            
                            Text("Pulse of the Labyrinth")
                                .font(.system(size: 20, weight: .bold, design: .rounded))
                                .foregroundColor(.white)
                            
                            Spacer()
                            
                            Color.clear.frame(width: 44, height: 44)
                        }
                        .padding(.horizontal, 20)
                        .padding(.top, 20)
                        
                        // Instructions
                        VStack(alignment: .leading, spacing: 12) {
                            Text("How to Play")
                                .font(.system(size: 18, weight: .semibold, design: .rounded))
                                .foregroundColor(.white)
                            
                            Text("Swipe to guide the light orb through the maze. Reach the exit before time runs out. Avoid walls and find the shortest path!")
                                .font(.system(size: 15, weight: .regular, design: .rounded))
                                .foregroundColor(AppTheme.metallicGray)
                                .lineSpacing(4)
                        }
                        .padding(20)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(
                            RoundedRectangle(cornerRadius: 16)
                                .fill(Color.white.opacity(0.05))
                        )
                        .padding(.horizontal, 20)
                        
                        // Difficulty
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Select Difficulty")
                                .font(.system(size: 16, weight: .semibold, design: .rounded))
                                .foregroundColor(.white)
                                .padding(.horizontal, 20)
                            
                            DifficultySelector(selectedDifficulty: $selectedDifficulty)
                                .padding(.horizontal, 20)
                        }
                        
                        // Levels
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Select Level")
                                .font(.system(size: 16, weight: .semibold, design: .rounded))
                                .foregroundColor(.white)
                                .padding(.horizontal, 20)
                            
                            LevelSelector(difficulty: selectedDifficulty, gameKey: "labyrinth", selectedLevel: $selectedLevel)
                        }
                        
                        // Play button
                        Button(action: { isPlaying = true }) {
                            Text("Enter Labyrinth")
                                .font(.system(size: 18, weight: .semibold, design: .rounded))
                                .foregroundColor(AppTheme.duskBlue)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 18)
                                .background(AppTheme.amberGlow)
                                .cornerRadius(16)
                                .shadow(color: AppTheme.amberGlow.opacity(0.4), radius: 12, y: 4)
                        }
                        .padding(.horizontal, 20)
                        .padding(.top, 20)
                        
                        Spacer(minLength: 100)
                    }
                }
            }
        }
        .navigationBarHidden(true)
        .onChange(of: selectedDifficulty) { _ in
            selectedLevel = 1
        }
    }
}

struct LabyrinthPlayView: View {
    let difficulty: Difficulty
    let level: Int
    let onComplete: (Int) -> Void
    let onBack: () -> Void
    
    @State private var maze: [[Bool]] = []
    @State private var playerPos: (Int, Int) = (1, 1)
    @State private var exitPos: (Int, Int) = (1, 1)
    @State private var trail: [(Int, Int)] = []
    @State private var timeRemaining: Int = 60
    @State private var timer: Timer?
    @State private var hasWon = false
    @State private var moveCount = 0
    
    var mazeSize: Int {
        switch difficulty {
        case .easy: return 7 + level * 2
        case .medium: return 9 + level * 2
        case .hard: return 11 + level * 2
        }
    }
    
    var body: some View {
        VStack(spacing: 12) {
            // Header
            HStack {
                Button(action: {
                    timer?.invalidate()
                    onBack()
                }) {
                    Image(systemName: "xmark")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundColor(.white)
                        .frame(width: 40, height: 40)
                        .background(Color.white.opacity(0.1))
                        .cornerRadius(10)
                }
                
                Spacer()
                
                VStack(spacing: 2) {
                    Text("Time")
                        .font(.system(size: 12, weight: .medium, design: .rounded))
                        .foregroundColor(AppTheme.metallicGray)
                    Text("\(timeRemaining)s")
                        .font(.system(size: 24, weight: .bold, design: .rounded))
                        .foregroundColor(timeRemaining <= 10 ? .red : .white)
                }
                
                Spacer()
                
                VStack(spacing: 2) {
                    Text("Moves")
                        .font(.system(size: 12, weight: .medium, design: .rounded))
                        .foregroundColor(AppTheme.metallicGray)
                    Text("\(moveCount)")
                        .font(.system(size: 24, weight: .bold, design: .rounded))
                        .foregroundColor(.white)
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 20)
            
            // Maze
            GeometryReader { geo in
                let availableSize = min(geo.size.width - 40, geo.size.height - 20)
                let cellSize = availableSize / CGFloat(mazeSize)
                
                ZStack {
                    // Maze grid
                    VStack(spacing: 0) {
                        ForEach(0..<mazeSize, id: \.self) { row in
                            HStack(spacing: 0) {
                                ForEach(0..<mazeSize, id: \.self) { col in
                                    if row < maze.count && col < maze[row].count {
                                        Rectangle()
                                            .fill(maze[row][col] ? Color(red: 0.15, green: 0.2, blue: 0.35) : AppTheme.metallicGray.opacity(0.4))
                                            .frame(width: cellSize, height: cellSize)
                                            .overlay(
                                                Rectangle()
                                                    .stroke(Color.black.opacity(0.2), lineWidth: 0.5)
                                            )
                                    }
                                }
                            }
                        }
                    }
                    
                    // Trail
                    ForEach(trail.indices, id: \.self) { index in
                        let pos = trail[index]
                        Circle()
                            .fill(AppTheme.amberGlow.opacity(0.4))
                            .frame(width: cellSize * 0.3, height: cellSize * 0.3)
                            .position(
                                x: CGFloat(pos.1) * cellSize + cellSize / 2,
                                y: CGFloat(pos.0) * cellSize + cellSize / 2
                            )
                    }
                    
                    // Exit marker
                    ZStack {
                        Circle()
                            .fill(Color.green.opacity(0.4))
                            .frame(width: cellSize * 0.9, height: cellSize * 0.9)
                        
                        Image(systemName: "star.fill")
                            .font(.system(size: cellSize * 0.5))
                            .foregroundColor(.green)
                    }
                    .position(
                        x: CGFloat(exitPos.1) * cellSize + cellSize / 2,
                        y: CGFloat(exitPos.0) * cellSize + cellSize / 2
                    )
                    
                    // Player orb
                    ZStack {
                        Circle()
                            .fill(AppTheme.amberGlow.opacity(0.4))
                            .frame(width: cellSize * 1.0, height: cellSize * 1.0)
                            .blur(radius: 6)
                        
                        Circle()
                            .fill(AppTheme.amberGlow)
                            .frame(width: cellSize * 0.6, height: cellSize * 0.6)
                            .shadow(color: AppTheme.amberGlow, radius: 4)
                    }
                    .position(
                        x: CGFloat(playerPos.1) * cellSize + cellSize / 2,
                        y: CGFloat(playerPos.0) * cellSize + cellSize / 2
                    )
                }
                .frame(width: CGFloat(mazeSize) * cellSize, height: CGFloat(mazeSize) * cellSize)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .gesture(
                DragGesture(minimumDistance: 15)
                    .onEnded { value in
                        let horizontal = abs(value.translation.width) > abs(value.translation.height)
                        if horizontal {
                            if value.translation.width > 0 {
                                movePlayer(dx: 0, dy: 1) // right
                            } else {
                                movePlayer(dx: 0, dy: -1) // left
                            }
                        } else {
                            if value.translation.height > 0 {
                                movePlayer(dx: 1, dy: 0) // down
                            } else {
                                movePlayer(dx: -1, dy: 0) // up
                            }
                        }
                    }
            )
            
            // Direction buttons for easier control
            VStack(spacing: 8) {
                Button(action: { movePlayer(dx: -1, dy: 0) }) {
                    Image(systemName: "chevron.up")
                        .font(.system(size: 24, weight: .bold))
                        .foregroundColor(.white)
                        .frame(width: 60, height: 44)
                        .background(AppTheme.amberGlow.opacity(0.3))
                        .cornerRadius(10)
                }
                
                HStack(spacing: 60) {
                    Button(action: { movePlayer(dx: 0, dy: -1) }) {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 24, weight: .bold))
                            .foregroundColor(.white)
                            .frame(width: 60, height: 44)
                            .background(AppTheme.amberGlow.opacity(0.3))
                            .cornerRadius(10)
                    }
                    
                    Button(action: { movePlayer(dx: 0, dy: 1) }) {
                        Image(systemName: "chevron.right")
                            .font(.system(size: 24, weight: .bold))
                            .foregroundColor(.white)
                            .frame(width: 60, height: 44)
                            .background(AppTheme.amberGlow.opacity(0.3))
                            .cornerRadius(10)
                    }
                }
                
                Button(action: { movePlayer(dx: 1, dy: 0) }) {
                    Image(systemName: "chevron.down")
                        .font(.system(size: 24, weight: .bold))
                        .foregroundColor(.white)
                        .frame(width: 60, height: 44)
                        .background(AppTheme.amberGlow.opacity(0.3))
                        .cornerRadius(10)
                }
            }
            .padding(.bottom, 20)
        }
        .onAppear {
            generateMaze()
            startTimer()
        }
        .onDisappear {
            timer?.invalidate()
        }
    }
    
    func generateMaze() {
        // Ensure odd size for proper maze generation
        let size = mazeSize % 2 == 0 ? mazeSize + 1 : mazeSize
        
        // Initialize all as walls
        maze = Array(repeating: Array(repeating: false, count: size), count: size)
        
        // Use iterative DFS to avoid stack overflow
        var stack: [(Int, Int)] = []
        let startRow = 1
        let startCol = 1
        
        maze[startRow][startCol] = true
        stack.append((startRow, startCol))
        
        while !stack.isEmpty {
            let (row, col) = stack.last!
            
            // Get unvisited neighbors (2 cells away)
            var neighbors: [(Int, Int, Int, Int)] = [] // (newRow, newCol, wallRow, wallCol)
            let directions = [(0, 2), (2, 0), (0, -2), (-2, 0)]
            
            for (dr, dc) in directions {
                let newRow = row + dr
                let newCol = col + dc
                
                if newRow > 0 && newRow < size - 1 &&
                   newCol > 0 && newCol < size - 1 &&
                   !maze[newRow][newCol] {
                    neighbors.append((newRow, newCol, row + dr/2, col + dc/2))
                }
            }
            
            if neighbors.isEmpty {
                stack.removeLast()
            } else {
                let randomNeighbor = neighbors.randomElement()!
                maze[randomNeighbor.2][randomNeighbor.3] = true // Remove wall
                maze[randomNeighbor.0][randomNeighbor.1] = true // Mark as visited
                stack.append((randomNeighbor.0, randomNeighbor.1))
            }
        }
        
        // Set player and exit positions
        playerPos = (1, 1)
        maze[1][1] = true
        
        // Find a valid exit position on the opposite corner
        exitPos = (size - 2, size - 2)
        maze[exitPos.0][exitPos.1] = true
        
        // Ensure path to exit exists by connecting if needed
        ensurePathToExit(size: size)
        
        trail = [playerPos]
        moveCount = 0
    }
    
    func ensurePathToExit(size: Int) {
        // Simple BFS to check if path exists
        var visited = Array(repeating: Array(repeating: false, count: size), count: size)
        var queue: [(Int, Int)] = [(1, 1)]
        visited[1][1] = true
        
        let directions = [(0, 1), (1, 0), (0, -1), (-1, 0)]
        
        while !queue.isEmpty {
            let (row, col) = queue.removeFirst()
            
            if row == exitPos.0 && col == exitPos.1 {
                return // Path exists
            }
            
            for (dr, dc) in directions {
                let newRow = row + dr
                let newCol = col + dc
                
                if newRow >= 0 && newRow < size && newCol >= 0 && newCol < size &&
                   maze[newRow][newCol] && !visited[newRow][newCol] {
                    visited[newRow][newCol] = true
                    queue.append((newRow, newCol))
                }
            }
        }
        
        // No path found, create one by carving from exit towards start
        var currentRow = exitPos.0
        var currentCol = exitPos.1
        
        while currentRow > 1 || currentCol > 1 {
            maze[currentRow][currentCol] = true
            
            if currentRow > 1 && (currentCol <= 1 || Bool.random()) {
                currentRow -= 1
            } else if currentCol > 1 {
                currentCol -= 1
            }
        }
    }
    
    func movePlayer(dx: Int, dy: Int) {
        guard !hasWon else { return }
        
        let newRow = playerPos.0 + dx
        let newCol = playerPos.1 + dy
        
        if newRow >= 0 && newRow < maze.count &&
           newCol >= 0 && newCol < maze[0].count &&
           maze[newRow][newCol] {
            withAnimation(.easeOut(duration: 0.12)) {
                playerPos = (newRow, newCol)
                if !trail.contains(where: { $0.0 == newRow && $0.1 == newCol }) {
                    trail.append(playerPos)
                }
                moveCount += 1
            }
            
            if playerPos.0 == exitPos.0 && playerPos.1 == exitPos.1 {
                hasWon = true
                timer?.invalidate()
                let score = min(100, timeRemaining + max(0, 50 - moveCount))
                onComplete(score)
            }
        }
    }
    
    func startTimer() {
        timeRemaining = 90 + (difficulty == .easy ? 30 : (difficulty == .medium ? 15 : 0))
        timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { _ in
            if timeRemaining > 0 {
                timeRemaining -= 1
            } else {
                timer?.invalidate()
                onComplete(0)
            }
        }
    }
}

// MARK: - Game 3: Rhythm Sparks Trial
struct RhythmGameView: View {
    @Environment(\.dismiss) var dismiss
    @EnvironmentObject var gameData: GameDataManager
    
    @State private var selectedDifficulty: Difficulty = .easy
    @State private var selectedLevel: Int = 1
    @State private var isPlaying = false
    @State private var showResult = false
    @State private var lastScore = 0
    @State private var shardsEarned = 0
    
    var body: some View {
        ZStack {
            GameBackground(accentColor: Color(red: 0.6, green: 0.5, blue: 0.8))
            
            if showResult {
                GameResultView(
                    score: lastScore,
                    maxScore: 100,
                    shardsEarned: shardsEarned,
                    onContinue: {
                        showResult = false
                        isPlaying = false
                    },
                    onReplay: {
                        showResult = false
                        isPlaying = true
                    }
                )
            } else if isPlaying {
                RhythmPlayView(
                    difficulty: selectedDifficulty,
                    level: selectedLevel,
                    onComplete: { score in
                        lastScore = score
                        if score >= 50 {
                            shardsEarned = selectedDifficulty.shardReward
                            gameData.addShards(shardsEarned)
                            gameData.completeLevel(game: "rhythm", difficulty: selectedDifficulty, level: selectedLevel, score: score)
                        } else {
                            shardsEarned = 0
                        }
                        showResult = true
                    },
                    onBack: {
                        isPlaying = false
                    }
                )
            } else {
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 24) {
                        // Header
                        HStack {
                            Button(action: { dismiss() }) {
                                Image(systemName: "chevron.left")
                                    .font(.system(size: 20, weight: .semibold))
                                    .foregroundColor(.white)
                                    .frame(width: 44, height: 44)
                                    .background(Color.white.opacity(0.1))
                                    .cornerRadius(12)
                            }
                            
                            Spacer()
                            
                            Text("Rhythm Sparks Trial")
                                .font(.system(size: 20, weight: .bold, design: .rounded))
                                .foregroundColor(.white)
                            
                            Spacer()
                            
                            Color.clear.frame(width: 44, height: 44)
                        }
                        .padding(.horizontal, 20)
                        .padding(.top, 20)
                        
                        // Instructions
                        VStack(alignment: .leading, spacing: 12) {
                            Text("How to Play")
                                .font(.system(size: 18, weight: .semibold, design: .rounded))
                                .foregroundColor(.white)
                            
                            Text("Tap the sparks when they reach the target zone. Perfect timing gives maximum points. Miss too many and the trial ends!")
                                .font(.system(size: 15, weight: .regular, design: .rounded))
                                .foregroundColor(AppTheme.metallicGray)
                                .lineSpacing(4)
                        }
                        .padding(20)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(
                            RoundedRectangle(cornerRadius: 16)
                                .fill(Color.white.opacity(0.05))
                        )
                        .padding(.horizontal, 20)
                        
                        // Difficulty
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Select Difficulty")
                                .font(.system(size: 16, weight: .semibold, design: .rounded))
                                .foregroundColor(.white)
                                .padding(.horizontal, 20)
                            
                            DifficultySelector(selectedDifficulty: $selectedDifficulty)
                                .padding(.horizontal, 20)
                        }
                        
                        // Levels
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Select Level")
                                .font(.system(size: 16, weight: .semibold, design: .rounded))
                                .foregroundColor(.white)
                                .padding(.horizontal, 20)
                            
                            LevelSelector(difficulty: selectedDifficulty, gameKey: "rhythm", selectedLevel: $selectedLevel)
                        }
                        
                        // Play button
                        Button(action: { isPlaying = true }) {
                            Text("Begin Trial")
                                .font(.system(size: 18, weight: .semibold, design: .rounded))
                                .foregroundColor(AppTheme.duskBlue)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 18)
                                .background(AppTheme.amberGlow)
                                .cornerRadius(16)
                                .shadow(color: AppTheme.amberGlow.opacity(0.4), radius: 12, y: 4)
                        }
                        .padding(.horizontal, 20)
                        .padding(.top, 20)
                        
                        Spacer(minLength: 100)
                    }
                }
            }
        }
        .navigationBarHidden(true)
        .onChange(of: selectedDifficulty) { _ in
            selectedLevel = 1
        }
    }
}

struct RhythmPlayView: View {
    let difficulty: Difficulty
    let level: Int
    let onComplete: (Int) -> Void
    let onBack: () -> Void
    
    @State private var sparks: [Spark] = []
    @State private var score = 0
    @State private var combo = 0
    @State private var maxCombo = 0
    @State private var hits = 0
    @State private var misses = 0
    @State private var totalSparks = 0
    @State private var spawnedCount = 0
    @State private var gameTimer: Timer?
    @State private var spawnTimer: Timer?
    @State private var isGameOver = false
    @State private var feedbackText = ""
    @State private var showFeedback = false
    
    let targetY: CGFloat = 0.75
    
    var hitWindow: CGFloat {
        switch difficulty {
        case .easy: return 0.18
        case .medium: return 0.14
        case .hard: return 0.10
        }
    }
    
    var sparkSpeed: Double {
        switch difficulty {
        case .easy: return 0.4 + Double(level) * 0.05
        case .medium: return 0.5 + Double(level) * 0.06
        case .hard: return 0.6 + Double(level) * 0.07
        }
    }
    
    var spawnInterval: Double {
        switch difficulty {
        case .easy: return 1.5 - Double(level) * 0.1
        case .medium: return 1.2 - Double(level) * 0.08
        case .hard: return 1.0 - Double(level) * 0.06
        }
    }
    
    var requiredSparks: Int {
        switch difficulty {
        case .easy: return 10 + level * 2
        case .medium: return 12 + level * 3
        case .hard: return 15 + level * 3
        }
    }
    
    var body: some View {
        GeometryReader { geo in
            ZStack {
                // Background
                AppTheme.duskBlue.ignoresSafeArea()
                
                // Target zone - wider and more visible
                Rectangle()
                    .fill(
                        LinearGradient(
                            colors: [Color.clear, AppTheme.amberGlow.opacity(0.25), AppTheme.amberGlow.opacity(0.25), Color.clear],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .frame(height: geo.size.height * hitWindow * 2.5)
                    .position(x: geo.size.width / 2, y: geo.size.height * targetY)
                
                // Target line
                Rectangle()
                    .fill(AppTheme.amberGlow)
                    .frame(height: 4)
                    .position(x: geo.size.width / 2, y: geo.size.height * targetY)
                
                // Sparks
                ForEach(sparks) { spark in
                    if !spark.isHit {
                        SparkView(spark: spark)
                            .position(x: spark.x * geo.size.width, y: spark.y * geo.size.height)
                            .onTapGesture {
                                handleSparkTap(spark: spark, in: geo.size)
                            }
                    }
                }
                
                // Feedback
                if showFeedback {
                    Text(feedbackText)
                        .font(.system(size: 36, weight: .bold, design: .rounded))
                        .foregroundColor(feedbackText == "Miss!" ? .red : AppTheme.amberGlow)
                        .shadow(color: feedbackText == "Miss!" ? .red.opacity(0.5) : AppTheme.amberGlow.opacity(0.5), radius: 10)
                        .position(x: geo.size.width / 2, y: geo.size.height * 0.45)
                        .transition(.scale.combined(with: .opacity))
                }
                
                // UI Overlay
                VStack {
                    // Header
                    HStack {
                        Button(action: {
                            gameTimer?.invalidate()
                            spawnTimer?.invalidate()
                            onBack()
                        }) {
                            Image(systemName: "xmark")
                                .font(.system(size: 18, weight: .semibold))
                                .foregroundColor(.white)
                                .frame(width: 44, height: 44)
                                .background(Color.white.opacity(0.15))
                                .cornerRadius(12)
                        }
                        
                        Spacer()
                        
                        VStack(spacing: 2) {
                            Text("Score")
                                .font(.system(size: 12, weight: .medium, design: .rounded))
                                .foregroundColor(AppTheme.metallicGray)
                            Text("\(score)")
                                .font(.system(size: 26, weight: .bold, design: .rounded))
                                .foregroundColor(.white)
                        }
                        
                        Spacer()
                        
                        VStack(spacing: 2) {
                            Text("Combo")
                                .font(.system(size: 12, weight: .medium, design: .rounded))
                                .foregroundColor(AppTheme.metallicGray)
                            Text("x\(combo)")
                                .font(.system(size: 26, weight: .bold, design: .rounded))
                                .foregroundColor(AppTheme.amberGlow)
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 60)
                    
                    // Progress
                    HStack(spacing: 12) {
                        Text("\(hits)/\(requiredSparks)")
                            .font(.system(size: 15, weight: .semibold, design: .rounded))
                            .foregroundColor(.white)
                        
                        GeometryReader { barGeo in
                            ZStack(alignment: .leading) {
                                RoundedRectangle(cornerRadius: 6)
                                    .fill(AppTheme.metallicGray.opacity(0.2))
                                
                                RoundedRectangle(cornerRadius: 6)
                                    .fill(AppTheme.amberGlow)
                                    .frame(width: barGeo.size.width * min(1, CGFloat(hits) / CGFloat(requiredSparks)))
                            }
                        }
                        .frame(height: 10)
                        
                        Text("Miss: \(misses)/5")
                            .font(.system(size: 13, weight: .medium, design: .rounded))
                            .foregroundColor(misses >= 3 ? .red : AppTheme.metallicGray)
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 12)
                    
                    Spacer()
                    
                    // Instruction
                    Text("Tap sparks when they reach the line!")
                        .font(.system(size: 14, weight: .medium, design: .rounded))
                        .foregroundColor(AppTheme.metallicGray)
                        .padding(.bottom, 30)
                }
            }
            .contentShape(Rectangle())
        }
        .onAppear {
            startGame()
        }
        .onDisappear {
            gameTimer?.invalidate()
            spawnTimer?.invalidate()
        }
    }
    
    func startGame() {
        sparks = []
        score = 0
        combo = 0
        maxCombo = 0
        hits = 0
        misses = 0
        totalSparks = 0
        spawnedCount = 0
        isGameOver = false
        
        // Spawn first spark immediately
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            spawnSpark()
        }
        
        // Spawn timer
        spawnTimer = Timer.scheduledTimer(withTimeInterval: max(0.6, spawnInterval), repeats: true) { _ in
            if spawnedCount < requiredSparks && !isGameOver {
                spawnSpark()
            }
        }
        
        // Game update timer
        gameTimer = Timer.scheduledTimer(withTimeInterval: 1/60, repeats: true) { _ in
            updateSparks()
        }
    }
    
    func spawnSpark() {
        guard spawnedCount < requiredSparks else { return }
        
        let spark = Spark(
            id: UUID(),
            x: CGFloat.random(in: 0.15...0.85),
            y: -0.08,
            speed: sparkSpeed,
            size: 55
        )
        sparks.append(spark)
        spawnedCount += 1
    }
    
    func updateSparks() {
        guard !isGameOver else { return }
        
        for i in sparks.indices.reversed() {
            if !sparks[i].isHit {
                sparks[i].y += CGFloat(sparks[i].speed) / 60.0
                
                // Check if spark passed target without being hit
                if sparks[i].y > targetY + hitWindow + 0.05 {
                    sparks[i].isHit = true
                    misses += 1
                    combo = 0
                    showFeedbackText("Miss!")
                    
                    if misses >= 5 {
                        endGame()
                        return
                    }
                }
            }
            
            // Remove sparks that are off screen
            if sparks[i].y > 1.1 {
                sparks.remove(at: i)
            }
        }
        
        // Check if game is complete
        if hits >= requiredSparks {
            endGame()
        }
    }
    
    func handleSparkTap(spark: Spark, in size: CGSize) {
        guard !isGameOver else { return }
        guard let index = sparks.firstIndex(where: { $0.id == spark.id }) else { return }
        guard !sparks[index].isHit else { return }
        
        let sparkY = sparks[index].y
        let distanceFromTarget = abs(sparkY - targetY)
        
        // Check if in hit zone
        if distanceFromTarget < hitWindow {
            sparks[index].isHit = true
            hits += 1
            combo += 1
            maxCombo = max(maxCombo, combo)
            
            // Score based on timing accuracy
            let accuracy = 1 - (distanceFromTarget / hitWindow)
            let basePoints = 10
            let comboBonus = combo / 3
            let points = Int(Double(basePoints) * accuracy) + comboBonus
            score += max(1, points)
            
            if accuracy > 0.85 {
                showFeedbackText("Perfect!")
            } else if accuracy > 0.6 {
                showFeedbackText("Great!")
            } else {
                showFeedbackText("Good!")
            }
            
            // Remove spark with animation
            withAnimation(.easeOut(duration: 0.2)) {
                sparks[index].size = 0
            }
        }
    }
    
    func showFeedbackText(_ text: String) {
        feedbackText = text
        withAnimation(.easeOut(duration: 0.1)) {
            showFeedback = true
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
            withAnimation(.easeOut(duration: 0.2)) {
                showFeedback = false
            }
        }
    }
    
    func endGame() {
        isGameOver = true
        gameTimer?.invalidate()
        spawnTimer?.invalidate()
        
        let accuracy = requiredSparks > 0 ? Double(hits) / Double(requiredSparks) : 0
        let finalScore = Int(accuracy * 100)
        onComplete(finalScore)
    }
}

struct Spark: Identifiable {
    let id: UUID
    var x: CGFloat
    var y: CGFloat
    var speed: Double
    var size: CGFloat
    var isHit: Bool = false
}

struct SparkView: View {
    let spark: Spark
    @State private var pulse = false
    
    var body: some View {
        ZStack {
            Circle()
                .fill(AppTheme.amberGlow.opacity(0.3))
                .frame(width: spark.size * 1.5, height: spark.size * 1.5)
                .blur(radius: 10)
                .scaleEffect(pulse ? 1.2 : 1)
            
            Circle()
                .fill(
                    RadialGradient(
                        colors: [.white, AppTheme.amberGlow],
                        center: .center,
                        startRadius: 0,
                        endRadius: spark.size / 2
                    )
                )
                .frame(width: spark.size, height: spark.size)
        }
        .opacity(spark.isHit ? 0 : 1)
        .onAppear {
            withAnimation(.easeInOut(duration: 0.5).repeatForever(autoreverses: true)) {
                pulse = true
            }
        }
    }
}

// MARK: - Preview
#Preview {
    ContentView()
}
