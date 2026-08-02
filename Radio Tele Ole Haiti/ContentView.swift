import SwiftUI
import AVKit
import MediaPlayer

struct ContentView: View {
    var body: some View {
        TabView {
            HomeView()
                .tabItem {
                    Label("Home", systemImage: "house.fill")
                }
            
            ContactView()
                .tabItem {
                    Label("Contact", systemImage: "envelope.fill")
                }
            
            SettingsView()
                .tabItem {
                    Label("Settings", systemImage: "gearshape.fill")
                }
        }
    }
}

// MARK: - Home View
struct HomeView: View {
    @State private var player: AVPlayer?
    @State private var isPlaying = false
    @State private var scale: CGFloat = 1.0
    @State private var showAlert = false
    @State private var alertMessage: String? = nil
    @State private var retryCount = 0
    
    var body: some View {
        ZStack {
            // Modern gradient background
            LinearGradient(
                gradient: Gradient(colors: [
                    Color(red: 0.05, green: 0.05, blue: 0.1),
                    Color(red: 0.15, green: 0.1, blue: 0.2),
                    Color(red: 0.1, green: 0.05, blue: 0.15)
                ]),
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()
            
            // Animated background circles
            if isPlaying {
                Circle()
                    .fill(Color.red.opacity(0.1))
                    .frame(width: 400, height: 400)
                    .scaleEffect(scale)
                    .blur(radius: 30)
                    .onAppear {
                        withAnimation(Animation.easeInOut(duration: 2).repeatForever(autoreverses: true)) {
                            scale = 1.3
                        }
                    }
            }
            
            // Content
            VStack(spacing: 25) {
                Spacer()
                
                // Live indicator (appears when playing)
                if isPlaying {
                    HStack(spacing: 8) {
                        Circle()
                            .fill(Color.red)
                            .frame(width: 12, height: 12)
                            .shadow(color: .red, radius: 5, x: 0, y: 0)
                            .scaleEffect(scale > 1.1 ? 1.2 : 1.0)
                        
                        Text("LIVE")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundColor(.white)
                            .tracking(2)
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    .background(
                        Capsule()
                            .fill(Color.red.opacity(0.2))
                            .overlay(
                                Capsule()
                                    .stroke(Color.red.opacity(0.5), lineWidth: 1)
                            )
                    )
                    .transition(.scale.combined(with: .opacity))
                }
                
                // Logo in center (moved up 4 points total)
                ZStack {
                    // Glow effect when playing
                    if isPlaying {
                        RoundedRectangle(cornerRadius: 25)
                            .fill(Color.red.opacity(0.2))
                            .frame(width: 260, height: 260)
                            .blur(radius: 20)
                            .scaleEffect(scale)
                    }
                    
                    Image("logo12")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 250, height: 250)
                        .cornerRadius(25)
                        .shadow(color: isPlaying ? .red.opacity(0.4) : .black.opacity(0.3),
                                radius: isPlaying ? 15 : 10, x: 0, y: 5)
                }
                .offset(y: -4)
                
                // Animated sound waves when playing
                if isPlaying {
                    ModernWaveAnimation()
                        .frame(height: 60)
                        .padding(.horizontal, 50)
                        .transition(.scale.combined(with: .opacity))
                }
                
                // Play/Pause Button with modern design
                Button(action: togglePlayPause) {
                    ZStack {
                        // Outer ring animation
                        if isPlaying {
                            Circle()
                                .stroke(Color.red.opacity(0.3), lineWidth: 2)
                                .frame(width: 100, height: 100)
                                .scaleEffect(scale)
                        }
                        
                        // Main button
                        Circle()
                            .fill(
                                LinearGradient(
                                    gradient: Gradient(colors: [Color.red, Color.red.opacity(0.8)]),
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                            .frame(width: 85, height: 85)
                            .shadow(color: .red.opacity(0.6), radius: isPlaying ? 15 : 10, x: 0, y: 5)
                            .overlay(
                                Circle()
                                    .stroke(Color.white.opacity(0.2), lineWidth: 2)
                                    .padding(4)
                            )
                        
                        Image(systemName: isPlaying ? "pause.fill" : "play.fill")
                            .font(.system(size: 36, weight: .bold))
                            .foregroundColor(.white)
                            .offset(x: isPlaying ? 0 : 3)
                    }
                }
                .scaleEffect(isPlaying ? 1.05 : 1.0)
                .animation(.spring(response: 0.3, dampingFraction: 0.6), value: isPlaying)
                
                // Status Text with modern styling
                VStack(spacing: 8) {
                    Text(isPlaying ? "NOW PLAYING" : "TAP TO PLAY")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(isPlaying ? .red : .white.opacity(0.6))
                        .tracking(1.5)
                    
                    Text("Radio Télé Olé Haïti")
                        .font(.system(size: 18, weight: .medium))
                        .foregroundColor(.white)
                }
                
                Spacer()
            }
            .padding()
        }
        .onAppear {
            setupPlayer()
        }
        .alert(isPresented: $showAlert) {
            Alert(title: Text("Flux audio"), message: Text(alertMessage ?? "Erreur inconnue"), dismissButton: .default(Text("OK")))
        }
    }
    
    private func setupPlayer() {
        // Nouveau lien du flux radio fourni par l'utilisateur
        guard let url = URL(string: "https://a4.asurahosting.com:8920/radio.mp3") else { return }

        // Validate the stream quickly (download a small chunk) before initializing AVPlayer.
        validateStream(url: url) { success, errorMessage in
            DispatchQueue.main.async {
                if success {
                    createPlayer(url: url)
                } else {
                    self.alertMessage = errorMessage ?? "Flux indisponible"
                    self.showAlert = true
                }
            }
        }
    }

    private func validateStream(url: URL, completion: @escaping (Bool, String?) -> Void) {
        var request = URLRequest(url: url)
        // Ask for first kilobyte to check availability
        request.setValue("bytes=0-1023", forHTTPHeaderField: "Range")
        request.timeoutInterval = 10

        let task = URLSession.shared.dataTask(with: request) { data, response, error in
            if let error = error {
                completion(false, "Erreur réseau: \(error.localizedDescription)")
                return
            }

            guard let http = response as? HTTPURLResponse else {
                completion(false, "Réponse invalide du serveur")
                return
            }

            // Accept 200 or 206 (partial content) as valid for streams
            if http.statusCode == 200 || http.statusCode == 206 {
                if let data = data, data.count > 0 {
                    completion(true, nil)
                } else {
                    completion(false, "Aucune donnée reçue du flux (0 octets)")
                }
            } else {
                completion(false, "Code HTTP: \(http.statusCode)")
            }
        }

        task.resume()
    }

    private func createPlayer(url: URL) {
        // Configure audio session for background playback
        do {
            try AVAudioSession.sharedInstance().setCategory(.playback, mode: .default)
            try AVAudioSession.sharedInstance().setActive(true)
        } catch {
            print("Failed to set audio session category: \(error)")
        }

        // Use AVPlayerItem and observe for errors/stalls so we can retry if needed
        let item = AVPlayerItem(url: url)

        NotificationCenter.default.addObserver(forName: .AVPlayerItemFailedToPlayToEndTime, object: item, queue: .main) { note in
            self.handlePlayerError(note: note)
        }

        NotificationCenter.default.addObserver(forName: .AVPlayerItemPlaybackStalled, object: item, queue: .main) { _ in
            // Try to recover
            self.attemptRetry(url: url)
        }

        self.player = AVPlayer(playerItem: item)
        // Let the player try to buffer; can be toggled if needed
        self.player?.automaticallyWaitsToMinimizeStalling = true

        // Setup Now Playing Info and remote controls
        setupNowPlayingInfo()
        setupRemoteTransportControls()
    }

    private func handlePlayerError(note: Notification) {
        if let item = note.object as? AVPlayerItem, let err = item.error as NSError? {
            print("AVPlayerItem failed with error: \(err)")
            attemptRetry(url: (item.asset as? AVURLAsset)?.url)
        } else {
            attemptRetry(url: nil)
        }
    }

    private func attemptRetry(url: URL?) {
        // Limit retries to avoid infinite loops
        guard retryCount < 3 else {
            self.alertMessage = "Impossible de lire le flux après plusieurs tentatives."
            self.showAlert = true
            return
        }

        retryCount += 1
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
            if let url = url {
                self.setupPlayer()
            } else {
                self.alertMessage = "Erreur du lecteur audio."
                self.showAlert = true
            }
        }
    }
    
    private func setupNowPlayingInfo() {
        var nowPlayingInfo = [String: Any]()
        nowPlayingInfo[MPMediaItemPropertyTitle] = "Radio Télé Olé Haïti"
        nowPlayingInfo[MPMediaItemPropertyArtist] = "Live Stream"
        nowPlayingInfo[MPMediaItemPropertyAlbumTitle] = "Haitian Music & Entertainment"
        
        // Set artwork if available
        if let image = UIImage(named: "logo12") {
            nowPlayingInfo[MPMediaItemPropertyArtwork] = MPMediaItemArtwork(boundsSize: image.size) { _ in image }
        }
        
        MPNowPlayingInfoCenter.default().nowPlayingInfo = nowPlayingInfo
    }
    
    private func setupRemoteTransportControls() {
        let commandCenter = MPRemoteCommandCenter.shared()
        
        commandCenter.playCommand.addTarget { [self] _ in
            if let player = self.player {
                player.play()
                withAnimation {
                    self.isPlaying = true
                }
                return .success
            }
            return .commandFailed
        }
        
        commandCenter.pauseCommand.addTarget { [self] _ in
            if let player = self.player {
                player.pause()
                withAnimation {
                    self.isPlaying = false
                }
                return .success
            }
            return .commandFailed
        }
    }
    
    private func togglePlayPause() {
        guard let player = player else { return }
        
        withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) {
            if isPlaying {
                player.pause()
                updateNowPlayingPlaybackState(isPlaying: false)
            } else {
                player.play()
                updateNowPlayingPlaybackState(isPlaying: true)
            }
            isPlaying.toggle()
        }
    }
    
    private func updateNowPlayingPlaybackState(isPlaying: Bool) {
        var nowPlayingInfo = MPNowPlayingInfoCenter.default().nowPlayingInfo ?? [String: Any]()
        nowPlayingInfo[MPNowPlayingInfoPropertyPlaybackRate] = isPlaying ? 1.0 : 0.0
        MPNowPlayingInfoCenter.default().nowPlayingInfo = nowPlayingInfo
    }
}


// MARK: - Modern Wave Animation
struct ModernWaveAnimation: View {
    @State private var phase: CGFloat = 0
    
    var body: some View {
        GeometryReader { geometry in
            ZStack {
                // Multiple wave layers for depth
                ForEach(0..<3) { index in
                    WavePath(phase: phase + CGFloat(index) * 0.3,
                            amplitude: 0.3 - CGFloat(index) * 0.08,
                            frequency: 4)
                        .stroke(
                            LinearGradient(
                                gradient: Gradient(colors: [
                                    Color.red.opacity(0.8 - Double(index) * 0.2),
                                    Color.orange.opacity(0.6 - Double(index) * 0.2)
                                ]),
                                startPoint: .leading,
                                endPoint: .trailing
                            ),
                            lineWidth: 3 - CGFloat(index) * 0.5
                        )
                        .blur(radius: CGFloat(index) * 0.5)
                }
            }
            .onAppear {
                withAnimation(Animation.linear(duration: 2.5).repeatForever(autoreverses: false)) {
                    phase = 2 * .pi
                }
            }
        }
    }
}

struct WavePath: Shape {
    var phase: CGFloat
    var amplitude: CGFloat
    var frequency: CGFloat
    
    var animatableData: CGFloat {
        get { phase }
        set { phase = newValue }
    }
    
    func path(in rect: CGRect) -> Path {
        var path = Path()
        let width = rect.width
        let height = rect.height
        let midHeight = height / 2
        
        path.move(to: CGPoint(x: 0, y: midHeight))
        
        for x in stride(from: 0, through: width, by: 2) {
            let relativeX = x / width
            let sine = sin((relativeX * frequency * .pi * 2) + phase)
            let y = midHeight + sine * (height * amplitude)
            path.addLine(to: CGPoint(x: x, y: y))
        }
        
        return path
    }
}

// MARK: - Contact View
struct ContactView: View {
    var body: some View {
        ZStack {
            LinearGradient(
                gradient: Gradient(colors: [
                    Color(red: 0.8, green: 0.4, blue: 0.3),
                    Color(red: 0.7, green: 0.7, blue: 0.7)
                ]),
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()
            
            ScrollView {
                VStack(spacing: 20) {
                    Text("Contact")
                        .font(.largeTitle)
                        .fontWeight(.bold)
                        .foregroundColor(.white)
                        .padding(.top, 50)
                    
                    // Description
                    VStack(alignment: .leading, spacing: 10) {
                        Text("📻 Radio Télé Olé Haïti – Stay Connected to Haitian Culture")
                            .font(.headline)
                            .foregroundColor(.white)
                        
                        Text("Radio Télé Olé Haïti is your all-in-one mobile destination for Haitian music, news, culture, and live entertainment. Whether you're in Haiti or anywhere in the world, our app keeps you connected to the heartbeat of the Haitian community—24/7.")
                            .font(.body)
                            .foregroundColor(.white.opacity(0.9))
                    }
                    .padding()
                    .background(Color.black.opacity(0.3))
                    .cornerRadius(12)
                    .padding(.horizontal)
                    
                    // Features Section
                    VStack(alignment: .leading, spacing: 15) {
                        Text("🔥 Features")
                            .font(.title2)
                            .fontWeight(.bold)
                            .foregroundColor(.white)
                        
                        // Live Radio Streaming
                        VStack(alignment: .leading, spacing: 8) {
                            Text("🎶 Live Radio Streaming")
                                .font(.headline)
                                .foregroundColor(.white)
                            
                            Text("Enjoy nonstop Haitian music:")
                                .font(.subheadline)
                                .foregroundColor(.white.opacity(0.9))
                            
                            VStack(alignment: .leading, spacing: 4) {
                                Text("• Kompa")
                                Text("• Zouk")
                                Text("• Raboday")
                                Text("• Gospel")
                                Text("• Classics & more")
                            }
                            .font(.body)
                            .foregroundColor(.white.opacity(0.85))
                            .padding(.leading, 10)
                            
                            Text("Crystal-clear audio with fast loading.")
                                .font(.subheadline)
                                .foregroundColor(.white.opacity(0.9))
                                .italic()
                        }
                        
                        Divider()
                            .background(Color.white.opacity(0.3))
                        
                        // Latest News & Updates
                        VStack(alignment: .leading, spacing: 8) {
                            Text("📰 Latest News & Updates")
                                .font(.headline)
                                .foregroundColor(.white)
                            
                            Text("Stay informed with real-time Haitian news, diaspora updates, and breaking stories.")
                                .font(.subheadline)
                                .foregroundColor(.white.opacity(0.9))
                        }
                    }
                    .padding()
                    .background(Color.black.opacity(0.3))
                    .cornerRadius(12)
                    .padding(.horizontal)
                    
                    Text("Follow us on social media")
                        .font(.title3)
                        .foregroundColor(.white)
                        .padding(.top, 20)
                    
                    // Social Media Buttons
                    VStack(spacing: 15) {
                        SocialMediaButton(
                            icon: "▶",
                            name: "YouTube",
                            color: Color(red: 1.0, green: 0.0, blue: 0.0),
                            url: "https://m.youtube.com/@RadioTeleOleHaiti"
                        )
                        
                        SocialMediaButton(
                            icon: "f",
                            name: "Facebook",
                            color: Color(red: 0.2, green: 0.3, blue: 0.8),
                            url: "https://www.facebook.com/radioteleolehaititv"
                        )
                        
                        SocialMediaButton(
                            icon: "📷",
                            name: "Instagram",
                            color: Color(red: 0.8, green: 0.2, blue: 0.5),
                            url: "https://www.instagram.com/radioteleole/"
                        )
                        
                        SocialMediaButton(
                            icon: "𝕏",
                            name: "X (Twitter)",
                            color: Color(red: 0.1, green: 0.1, blue: 0.1),
                            url: "https://x.com/radioteleole"
                        )
                    }
                    .padding(.horizontal)
                    .padding(.bottom, 30)
                }
            }
        }
    }
}

struct SocialMediaButton: View {
    let icon: String
    let name: String
    let color: Color
    let url: String
    
    var body: some View {
        Button(action: {
            if let url = URL(string: url) {
                UIApplication.shared.open(url)
            }
        }) {
            HStack {
                ZStack {
                    Circle()
                        .fill(color)
                        .frame(width: 50, height: 50)
                    
                    Text(icon)
                        .font(.system(size: 24))
                        .foregroundColor(.white)
                }
                
                VStack(alignment: .leading, spacing: 2) {
                    Text(name)
                        .font(.headline)
                        .foregroundColor(.white)
                    Text("Follow us")
                        .font(.caption)
                        .foregroundColor(.white.opacity(0.7))
                }
                
                Spacer()
                
                Image(systemName: "arrow.right")
                    .foregroundColor(.white)
            }
            .padding()
            .background(Color.black.opacity(0.3))
            .cornerRadius(12)
        }
    }
}

// MARK: - Settings View
struct SettingsView: View {
    var body: some View {
        NavigationView {
            ZStack {
                LinearGradient(
                    gradient: Gradient(colors: [
                        Color(red: 0.1, green: 0.1, blue: 0.2),
                        Color(red: 0.2, green: 0.1, blue: 0.2)
                    ]),
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .ignoresSafeArea()
                
                List {
                    Section(header: Text("About App")) {
                        HStack {
                            Text("Version")
                            Spacer()
                            Text("2.1 (Build 2)")
                                .foregroundColor(.gray)
                        }
                        HStack {
                            Text("Developer")
                            Spacer()
                            Text("Radio Télé Olé Haïti")
                                .foregroundColor(.gray)
                        }
                    }
                    
                    Section(header: Text("Support")) {
                        Button(action: {
                            if let url = URL(string: "https://www.radioteleole.com/") {
                                UIApplication.shared.open(url)
                            }
                        }) {
                            Text("Visit our Website")
                        }
                    }
                    
                    Section(header: Text("Legal")) {
                        Button(action: {
                            if let url = URL(string: "https://www.radioteleole.com/") {
                                UIApplication.shared.open(url)
                            }
                        }) {
                            Text("Privacy Policy")
                        }
                        Button(action: {
                            if let url = URL(string: "https://www.radioteleole.com/") {
                                UIApplication.shared.open(url)
                            }
                        }) {
                            Text("Terms of Service")
                        }
                    }
                }
                .scrollContentBackground(.hidden)
            }
            .navigationTitle("Configuraciones")
        }
    }
}

#Preview {
    ContentView()
}
