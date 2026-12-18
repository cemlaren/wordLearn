import SwiftData
import SwiftUI
import UserNotifications
import Speech

struct ContentView: View {
#if DEBUG
private let adUnitID = "ca-app-pub-3940256099942544/2934735716"
#else
private let adUnitID = "ca-app-pub-2114011327177161/5483748505"
#endif
    
    @State private var entryData = ""
    @State private var entryDataTurkish = ""
    @State private var notificationDenied = false
    
    @AppStorage("aktiveEngWord") private var learnedWord = ""
    @AppStorage("aktiveTurkWord") private var learnedWordT = ""
    @FocusState private var keyboardOpen: Bool
    @AppStorage("firstDowload") private var firstDown = false
    @AppStorage("openNotf") private var isVoiceOVer = false
   
    
    private let synthesizer = AVSpeechSynthesizer()
    private let synthesizerFile = AVSpeechSynthesizer()
    private let notificationHours = Array(8...23)
    
    @Environment(\.modelContext) private var context
    @Query private var words: [WordModel]

    var body: some View {
        NavigationStack {
            ZStack {
                Color(red: 0.90, green: 0.95, blue: 1.0)
                    .ignoresSafeArea()
                
                ScrollView {
                    VStack(spacing: 16) {
                        Spacer()
                        WordLearnHeaderView()
                        if notificationDenied {
                            HStack(spacing: 10) {
                                Image(systemName: "bell.slash.fill")
                                    .foregroundStyle(.orange)
                                Text("Kelime bildirimleri için izin kapalı.")
                                    .font(.caption)
                                    .foregroundStyle(.primary)
                                Spacer()
                                Button("Ayarlar") {
                                    if let url = URL(string: UIApplication.openSettingsURLString) {
                                        UIApplication.shared.open(url)
                                    }
                                }
                                .font(.caption.bold())
                                .buttonStyle(.borderedProminent)
                                .tint(.orange)
                            }
                            .padding(12)
                            .background(.orange.opacity(0.15))
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                        }
                        VStack(alignment: .leading, spacing: 12) {
                            Text("* Kendi kelimenizi girmek için bu alanı kullanın.")
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                                .frame(maxWidth: .infinity, alignment: .leading)
                            Label("Yeni Kelime", systemImage: "text.badge.plus")
                                .font(.subheadline)
                                .fontWeight(.semibold)
                                .foregroundStyle(.cyan)
                            
                            TextField("Kelime giriniz...", text: $entryData)
                                .textFieldStyle(.plain)
                                .textInputAutocapitalization(.never)
                                .autocorrectionDisabled()
                                .padding(12)
                                .background(Color(.systemBackground))
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                                .focused($keyboardOpen)
                                .submitLabel(.next)
                            
                            HStack(spacing: 10) {
                                TextField("Türkçesini giriniz...", text: $entryDataTurkish)
                                    .textFieldStyle(.plain)
                                    .padding(12)
                                    .background(Color(.systemBackground))
                                    .clipShape(RoundedRectangle(cornerRadius: 12))
                                    .focused($keyboardOpen)
                                    .submitLabel(.done)
                                    .onSubmit(learnWord)
                                
                                Button("Öğren",systemImage:"plus.circle.fill") {
                                    learnWord()
                                }
                                .buttonStyle(.borderedProminent)
                                .buttonBorderShape(.roundedRectangle(radius: 12))
                                .tint(.cyan)
                                .disabled(
                                    entryData.trimmingCharacters(in: .whitespaces).isEmpty ||
                                    entryDataTurkish.trimmingCharacters(in: .whitespaces).isEmpty
                                )
                            }
                            
                        }
                        .padding()
                        .background(.white.opacity(0.85))
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                        
                        VStack(alignment: .leading, spacing: 12) {
                            Text("* Rastgele ingilizce kelime için bu alanı kullanın.")
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                                .frame(maxWidth: .infinity, alignment: .leading)
                            HStack {
                                Label("Çalışılan Kelime", systemImage: "brain.head.profile")
                                    .font(.subheadline)
                                    .fontWeight(.semibold)
                                    .foregroundStyle(.cyan)
                                
                                Spacer()
                                
                                if !learnedWord.isEmpty {
                                    Button(role: .destructive) {
                                        deleteWord()
                                    } label: {
                                        Label("Sil", systemImage: "trash")
                                            .font(.caption)
                                            .fontWeight(.medium)
                                    }
                                    .buttonStyle(.bordered)
                                    .buttonBorderShape(.capsule)
                                }
                            }
                            
                            HStack(alignment: .center, spacing: 8) {
                                VStack(alignment: .leading, spacing: 4) {
                                    HStack(){
                                        Text(learnedWord.isEmpty ? "Empty" : learnedWord.capitalized)
                                            .font(learnedWord.isEmpty ? .body : .title2)
                                            .fontWeight(learnedWord.isEmpty ? .regular : .bold)
                                            .foregroundStyle(learnedWord.isEmpty ? .tertiary : .primary)
                                            .lineLimit(1)
                                            .minimumScaleFactor(0.75)
                                        Button("", systemImage: "speaker.wave.2.fill"){
                                            let utterance = AVSpeechUtterance(string: learnedWord)
                                                utterance.voice = AVSpeechSynthesisVoice(language: "en-US")
                                                synthesizer.speak(utterance)
                                        }
                                    }
                                    
                                    Text(learnedWordT.isEmpty ? "Boş" : learnedWordT.capitalized)
                                        .font(learnedWordT.isEmpty ? .subheadline : .title3)
                                        .fontWeight(learnedWordT.isEmpty ? .regular : .light)
                                        .foregroundStyle(learnedWordT.isEmpty ? .tertiary : .secondary)
                                        .lineLimit(2)
                                        .minimumScaleFactor(0.8)
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                                
                                Button("Yenile",systemImage:"arrow.trianglehead.2.clockwise") {
                                    randomWordChoose()
                                }
                                .font(.subheadline)
                                .fontWeight(.semibold)
                                .buttonStyle(.bordered)
                                .tint(.cyan)
                                .disabled(words.isEmpty)
                            }
                        }
                        
                        .padding()
                        .background(.white.opacity(0.85))
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                        
                        VStack(alignment: .leading, spacing: 6) {
                            Toggle("Kelime Telaffuzu", isOn: $isVoiceOVer)
                                .tint(.cyan)
                                .foregroundStyle(Color(red: 0.02, green: 0.10, blue: 0.24))
                                .fontWeight(.medium)
                                .onChange(of: isVoiceOVer) { _, _ in
                                    if !learnedWord.isEmpty {
                                        scheduleSpecificHours(hours: notificationHours)
                                    }
                                }
                            
                            Text("*Açıldığında bildirim sesi olarak çalışılan İngilizce kelime telaffuz edilir.")
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                        }
                        .padding()
                        .background(.white.opacity(0.85))
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                        
                        Text("• Bildirimler standart olarak sabah 08:00'dan gece 23:00'a kadar her saat başı gönderilir.\n• Yenile butonuna tıklandığında kelime daha sonra çalışılmak üzere havuza bırakılır.\n• Sil butonuna basıldığında kelime havuzdan tamamen çıkartılır.")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.horizontal, 4)
                        
                    }
                    .padding()
                }
                .scrollIndicators(.hidden)
            }
            .scrollDismissesKeyboard(.interactively)
            .preferredColorScheme(.light)
            .toolbar(.hidden, for: .navigationBar)
            .onAppear {
                checkAndRequestNotificationPermission { granted in
                    notificationDenied = !granted
                }
                jsonData()
            }
            .safeAreaInset(edge: .bottom) {
                BannerAdView(adUnitID: adUnitID)
                    .frame(width: 320, height: 50)
                    .padding(.top, 4)
            }
        }
    }
    
    
    private func learnWord() {
        let cleanData = entryData.trimmingCharacters(in: .whitespaces)
        let cleanDataT = entryDataTurkish.trimmingCharacters(in: .whitespaces)
        guard !cleanData.isEmpty, !cleanDataT.isEmpty else { return }
        
        let newWord = WordModel(engWord: cleanData, turkWord: cleanDataT)
        context.insert(newWord)
        try? context.save()
        
        withAnimation(.snappy) {
            learnedWord = cleanData
            learnedWordT = cleanDataT
            entryData = ""
            entryDataTurkish = ""
            keyboardOpen = false
        }
        
        scheduleSpecificHours(hours: notificationHours)
    }
    
    private func randomWordChoose() {
        let candidates = words.filter { $0.engWord != learnedWord }
        if let newWord = (candidates.isEmpty ? words : candidates).randomElement() {
            withAnimation(.snappy) {
                learnedWord = newWord.engWord
                learnedWordT = newWord.turkWord
            }
            scheduleSpecificHours(hours: notificationHours)
        }
    }
    
    private func deleteWord() {
        withAnimation(.snappy) {
            let deleted = learnedWord
            if let willDeleted = words.first(where: { $0.engWord == deleted }) {
                context.delete(willDeleted)
                try? context.save()
            }
            
            let remains = words.filter { $0.engWord != deleted }
            if let newWord = remains.randomElement() {
                learnedWord = newWord.engWord
                learnedWordT = newWord.turkWord
                scheduleSpecificHours(hours: notificationHours)
            } else {
                learnedWord = ""
                learnedWordT = ""
                UNUserNotificationCenter.current().removeAllPendingNotificationRequests()
            }
        }
    }
    
    private func voiceFolderCreate(word: String, completion: @escaping (String?) -> Void) {
        let fileManager = FileManager.default
        guard let libraryUrl = fileManager.urls(for: .libraryDirectory, in: .userDomainMask).first else {
            completion(nil)
            return
        }
        let soundsFolder = libraryUrl.appendingPathComponent("Sounds")
        try? fileManager.createDirectory(at: soundsFolder, withIntermediateDirectories: true)
        
        if let existingFiles = try? fileManager.contentsOfDirectory(at: soundsFolder, includingPropertiesForKeys: nil) {
            for file in existingFiles where file.pathExtension == "caf" {
                try? fileManager.removeItem(at: file)
            }
        }
        
        let fileName = "word_\(UUID().uuidString).caf"
        let fileURL = soundsFolder.appendingPathComponent(fileName)
        
        let utterance = AVSpeechUtterance(string: word)
        utterance.voice = AVSpeechSynthesisVoice(language: "en-US")
        utterance.rate = 0.45
        
        var audioFile: AVAudioFile?
        
        synthesizerFile.write(utterance) { buffer in
            guard let pcmBuffer = buffer as? AVAudioPCMBuffer, pcmBuffer.frameLength > 0 else {
                DispatchQueue.main.async {
                    completion(fileName)
                }
                return
            }
            if audioFile == nil {
                audioFile = try? AVAudioFile(
                    forWriting: fileURL,
                    settings: pcmBuffer.format.settings,
                    commonFormat: pcmBuffer.format.commonFormat,
                    interleaved: false
                )
            }
            try? audioFile?.write(from: pcmBuffer)
        }
    }
    
    private func jsonData() {
        guard !firstDown else { return }

        guard let url = Bundle.main.url(forResource: "words", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let jsonList = try? JSONDecoder().decode([WordJSON].self, from: data) else {
            return
        }

        for item in jsonList {
            let newWord = WordModel(engWord: item.engWord, turkWord: item.turkWord)
            context.insert(newWord)
        }

        try? context.save()
        firstDown = true
    }

    func scheduleSpecificHours(hours: [Int]) {
        guard !learnedWord.isEmpty else { return }
        let center = UNUserNotificationCenter.current()
        center.removeAllPendingNotificationRequests()
        
        voiceFolderCreate(word: learnedWord) { fileName in
            for hour in hours {
                let content = UNMutableNotificationContent()
                content.title = learnedWord.capitalized
                content.body = learnedWordT.capitalized
                
                if isVoiceOVer, let fileName = fileName {
                    content.sound = UNNotificationSound(named: UNNotificationSoundName(fileName))
                } else {
                    content.sound = .default
                }
                
                var dateComponents = DateComponents()
                dateComponents.hour = hour
                dateComponents.minute = 0
                
                let trigger = UNCalendarNotificationTrigger(dateMatching: dateComponents, repeats: true)
                let request = UNNotificationRequest(
                    identifier: "hourly_notification_\(hour)",
                    content: content,
                    trigger: trigger
                )
                
                center.add(request)
            }
        }
    }
}

struct WordLearnHeaderView: View {
    var body: some View {
        HStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [
                                Color(red: 1.0, green: 0.82, blue: 0.15),
                                Color(red: 0.96, green: 0.62, blue: 0.04)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 44, height: 44)
                    .shadow(color: Color.orange.opacity(0.25), radius: 6, y: 3)

                Image(systemName: "bell.badge.fill")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundStyle(Color(red: 0.02, green: 0.10, blue: 0.24))
            }

            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text("wordLearn")
                        .font(.system(size: 24, weight: .heavy, design: .rounded))
                        .foregroundStyle(Color(red: 0.02, green: 0.10, blue: 0.24))

                    Text("LANG")
                        .font(.system(size: 11, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Color(red: 0.04, green: 0.16, blue: 0.34), in: Capsule())

                   
                }

                HStack(spacing: 12){
                    Text("Bildirimle Kelime Öğren")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(Color(red: 0.04, green: 0.16, blue: 0.34).opacity(0.75))
                    Spacer()
                    ShareLink(item: URL(string:"https://apps.apple.com/app/id6847480137")!,
                              message: Text("Bildirimle Kelime Öğren!!"))
                    {
                        Label("",systemImage: "square.and.arrow.up")
                            
                    }
                }
            }

            Spacer()
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(.white.opacity(0.85))
                .shadow(color: Color(red: 0.02, green: 0.10, blue: 0.24).opacity(0.08), radius: 10, y: 4)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .stroke(.white, lineWidth: 1)
        )
    }
}


#Preview {
    ContentView()
        .modelContainer(for: WordModel.self, inMemory: true)
}


