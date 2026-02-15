import SwiftUI
import CoreData

struct CardEditorView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @Environment(\.dismiss) private var dismiss
    @ObservedObject var card: Card
    
    @State private var title: String = ""
    @State private var notes: String = ""
    @State private var durationMinutes: Int = 30
    @State private var snoozeMinutes: Int = 5
    @State private var selectedSound: String = "Sosumi"
    @State private var showingAddTodo = false
    @State private var newTodoTitle = ""
    @State private var showingFilePicker = false
    @State private var customSounds: [String] = []
    
    // macOS system sounds (guaranteed to work)
    let systemSounds = [
        "Basso", "Blow", "Bottle", "Frog", "Funk", "Glass",
        "Hero", "Morse", "Ping", "Pop", "Purr", "Sosumi",
        "Submarine", "Tink"
    ]
    
    // macOS ringtones (check if they exist on user's system)
    let macosRingtones = [
        "Opening", "Sherwood Forest", "Spell", "Glass",
        "Aurora", "Bamboo", "Chord", "Circles", "Complete",
        "Hello", "Keys", "Note", "Popcorn", "Pulse", "Synth"
    ]
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                // Header with Save button
                HStack {
                    Text("Edit Card")
                        .font(.title2)
                        .fontWeight(.semibold)
                    
                    Spacer()
                    
                    Button("Save") {
                        saveCard()
                        dismiss()
                    }
                    .buttonStyle(.borderedProminent)
                }
                .padding(.horizontal)
                .padding(.top)
                
                // Card Title - bigger text field
                VStack(spacing: 0) {
                    TextField("Card Title", text: $title)
                        .font(.title3)
                        .textFieldStyle(.plain)
                        .padding()
                }
                .background(Color(nsColor: .controlBackgroundColor))
                .cornerRadius(8)
                .padding(.horizontal)
                
                // Notes
                VStack(spacing: 0) {
                    Text("Notes")
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal)
                        .padding(.top, 8)
                    
                    TextEditor(text: $notes)
                        .font(.body)
                        .frame(height: 80)
                        .padding(8)
                        .onChange(of: notes) { _ in
                            card.notes = notes
                            try? viewContext.save()
                        }
                }
                .background(Color(nsColor: .controlBackgroundColor))
                .cornerRadius(8)
                .padding(.horizontal)
                
                // Card Settings
                VStack(alignment: .leading, spacing: 12) {
                    Text("Settings")
                        .font(.headline)
                        .padding(.horizontal)
                    
                    VStack(spacing: 0) {
                        // Duration
                        HStack {
                            Text("Duration")
                            Spacer()
                            Stepper("\(durationMinutes) min", value: $durationMinutes, in: 1...120, step: 5)
                        }
                        .padding()
                        
                        Divider()
                        
                        // Snooze
                        HStack {
                            Text("Snooze")
                            Spacer()
                            Stepper("\(snoozeMinutes) min", value: $snoozeMinutes, in: 1...30)
                        }
                        .padding()
                        
                        Divider()
                        
                        // Alarm Sound - Navigate to sound picker
                        Button(action: { showingFilePicker = true }) {
                            HStack {
                                Text("Alarm Sound")
                                Spacer()
                                Text(selectedSound)
                                    .foregroundColor(.secondary)
                                Image(systemName: "chevron.right")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                            .contentShape(Rectangle())
                            .padding()
                        }
                        .buttonStyle(.plain)
                    }
                    .background(Color(nsColor: .controlBackgroundColor))
                    .cornerRadius(8)
                    .padding(.horizontal)
                }
                
                // To-Do Items
                VStack(alignment: .leading, spacing: 12) {
                    Text("To-Do Items")
                        .font(.headline)
                        .padding(.horizontal)
                    
                    VStack(spacing: 0) {
                        ForEach(card.todosArray, id: \.id) { todo in
                            HStack {
                                TextField("To-Do", text: Binding(
                                    get: { todo.title },
                                    set: { newValue in
                                        todo.title = newValue
                                        try? viewContext.save()
                                    }
                                ))
                                .textFieldStyle(.plain)
                                
                                Button(action: {
                                    deleteTodo(todo)
                                }) {
                                    Image(systemName: "trash")
                                        .foregroundColor(.red)
                                }
                                .buttonStyle(.plain)
                            }
                            .padding()
                            
                            if todo.id != card.todosArray.last?.id {
                                Divider()
                                    .padding(.leading)
                            }
                        }
                        
                        if showingAddTodo {
                            Divider()
                            
                            HStack {
                                TextField("New To-Do", text: $newTodoTitle, onCommit: addTodo)
                                    .textFieldStyle(.plain)
                                
                                Button(action: addTodo) {
                                    Image(systemName: "checkmark.circle.fill")
                                        .foregroundColor(.green)
                                }
                                .buttonStyle(.plain)
                                
                                Button(action: {
                                    showingAddTodo = false
                                    newTodoTitle = ""
                                }) {
                                    Image(systemName: "xmark.circle.fill")
                                        .foregroundColor(.red)
                                }
                                .buttonStyle(.plain)
                            }
                            .padding()
                        }
                        
                        Divider()
                        
                        Button(action: {
                            showingAddTodo = true
                        }) {
                            Label("Add To-Do", systemImage: "plus.circle")
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding()
                        }
                        .buttonStyle(.plain)
                    }
                    .background(Color(nsColor: .controlBackgroundColor))
                    .cornerRadius(8)
                    .padding(.horizontal)
                }
                
                // Delete Button
                HStack {
                    Spacer()
                    Button("Delete Card", role: .destructive) {
                        deleteCard()
                    }
                }
                .padding()
                .padding(.horizontal)
                
                Spacer()
            }
        }
        .onAppear {
            loadCardData()
            loadCustomSounds()
        }
        .sheet(isPresented: $showingFilePicker) {
            SoundPickerView(
                selectedSound: $selectedSound,
                systemSounds: systemSounds,
                ringtones: getAvailableRingtones(),
                customSounds: $customSounds,
                onImport: importCustomSound
            )
        }
    }
    
    func loadCardData() {
        title = card.title
        durationMinutes = Int(card.durationMinutes)
        snoozeMinutes = Int(card.snoozeMinutes)
        selectedSound = card.alarmSoundName ?? "Sosumi"
        notes = card.notes ?? ""
    }
    
    func saveCard() {
        card.title = title
        card.durationMinutes = Int16(durationMinutes)
        card.snoozeMinutes = Int16(snoozeMinutes)
        card.alarmSoundName = selectedSound
        card.notes = notes
        
        try? viewContext.save()
    }
    
    func addTodo() {
        guard !newTodoTitle.isEmpty else { return }
        
        let todo = TodoItem(context: viewContext)
        todo.id = UUID()
        todo.title = newTodoTitle
        todo.isCompleted = false
        todo.orderIndex = Int16(card.todosArray.count)
        todo.card = card
        
        try? viewContext.save()
        
        newTodoTitle = ""
        showingAddTodo = false
    }
    
    func deleteTodo(_ todo: TodoItem) {
        viewContext.delete(todo)
        try? viewContext.save()
    }
    
    func deleteCard() {
        viewContext.delete(card)
        try? viewContext.save()
        dismiss()
    }
    
    
    func loadCustomSounds() {
        let fileManager = FileManager.default
        let appSupport = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        let soundsDir = appSupport.appendingPathComponent("WindDownApp/CustomSounds")
        
        if fileManager.fileExists(atPath: soundsDir.path) {
            if let files = try? fileManager.contentsOfDirectory(at: soundsDir, includingPropertiesForKeys: nil) {
                customSounds = files
                    .filter { ["mp3", "m4a", "wav", "aiff", "caf"].contains($0.pathExtension.lowercased()) }
                    .map { $0.deletingPathExtension().lastPathComponent }
            }
        }
        
        // Check for bundled sounds in app resources
        let bundledSounds = Bundle.main.paths(forResourcesOfType: nil, inDirectory: "Sounds")
        if !bundledSounds.isEmpty {
            let bundledNames = bundledSounds.compactMap { URL(fileURLWithPath: $0).deletingPathExtension().lastPathComponent }
            customSounds.append(contentsOf: bundledNames)
        }
    }
    
    func getAvailableRingtones() -> [String] {
        // Filter ringtones that actually exist
        return macosRingtones.filter { NSSound(named: $0) != nil }
    }
    
    func importCustomSound() {
        let panel = NSOpenPanel()
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        panel.canChooseFiles = true
        panel.allowedContentTypes = [.audio, .mpeg4Audio, .wav, .aiff]
        panel.message = "Select an audio file for your alarm"
        
        if panel.runModal() == .OK, let url = panel.url {
            let fileManager = FileManager.default
            let appSupport = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
            let soundsDir = appSupport.appendingPathComponent("WindDownApp/CustomSounds")
            
            // Create directory if needed
            try? fileManager.createDirectory(at: soundsDir, withIntermediateDirectories: true)
            
            let fileName = url.lastPathComponent
            let destination = soundsDir.appendingPathComponent(fileName)
            
            // Copy file
            try? fileManager.copyItem(at: url, to: destination)
            
            // Add to list and select
            let soundName = url.deletingPathExtension().lastPathComponent
            customSounds.append(soundName)
            selectedSound = soundName
        }
    }
}

struct SoundPickerView: View {
    @Environment(\.dismiss) private var dismiss
    @Binding var selectedSound: String
    
    let systemSounds: [String]
    let ringtones: [String]
    @Binding var customSounds: [String]
    let onImport: () -> Void
    
    @State private var previewingSound: String?
    @State private var currentlyPlayingSound: NSSound?
    
    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                Button("Cancel") {
                    stopCurrentSound()
                    dismiss()
                }
                Spacer()
                Text("Alarm Sound")
                    .font(.headline)
                Spacer()
                Button("Done") {
                    stopCurrentSound()
                    dismiss()
                }
                .buttonStyle(.borderedProminent)
            }
            .padding()
            
            Divider()
            
            ScrollView {
                VStack(spacing: 20) {
                    // System Sounds
                    SoundCategorySection(
                        title: "System Sounds",
                        sounds: systemSounds,
                        selectedSound: $selectedSound,
                        previewingSound: $previewingSound,
                        currentlyPlayingSound: $currentlyPlayingSound
                    )
                    
                    // Ringtones (if any available)
                    if !ringtones.isEmpty {
                        SoundCategorySection(
                            title: "Ringtones",
                            sounds: ringtones,
                            selectedSound: $selectedSound,
                            previewingSound: $previewingSound,
                            currentlyPlayingSound: $currentlyPlayingSound
                        )
                    }
                    
                    // Custom Sounds
                    if !customSounds.isEmpty {
                        SoundCategorySection(
                            title: "Custom Sounds",
                            sounds: customSounds,
                            selectedSound: $selectedSound,
                            previewingSound: $previewingSound,
                            currentlyPlayingSound: $currentlyPlayingSound
                        )
                    }
                    
                    // Import Button
                    VStack(spacing: 8) {
                        Button(action: onImport) {
                            HStack {
                                Image(systemName: "plus.circle.fill")
                                Text("Import Custom Sound")
                            }
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(Color.accentColor.opacity(0.1))
                            .cornerRadius(8)
                        }
                        .buttonStyle(.plain)
                        
                        Text("Supported formats: MP3, M4A, WAV, AIFF, CAF")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    .padding(.horizontal)
                }
                .padding(.vertical)
            }
        }
        .frame(width: 450, height: 600)
        .onDisappear {
            stopCurrentSound()
        }
    }
    
    func stopCurrentSound() {
        currentlyPlayingSound?.stop()
        currentlyPlayingSound = nil
    }
}

struct SoundCategorySection: View {
    let title: String
    let sounds: [String]
    @Binding var selectedSound: String
    @Binding var previewingSound: String?
    @Binding var currentlyPlayingSound: NSSound?
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.headline)
                .foregroundColor(.secondary)
                .padding(.horizontal)
            
            VStack(spacing: 0) {
                ForEach(sounds, id: \.self) { sound in
                    Button(action: {
                        selectedSound = sound
                        previewSound(sound)
                    }) {
                        HStack {
                            Text(sound)
                            Spacer()
                            if selectedSound == sound {
                                Image(systemName: "checkmark")
                                    .foregroundColor(.blue)
                            }
                        }
                        .contentShape(Rectangle())
                        .padding()
                        .background(selectedSound == sound ? Color.accentColor.opacity(0.1) : Color.clear)
                    }
                    .buttonStyle(.plain)
                    
                    if sound != sounds.last {
                        Divider()
                            .padding(.leading)
                    }
                }
            }
            .background(Color(nsColor: .controlBackgroundColor))
            .cornerRadius(8)
            .padding(.horizontal)
        }
    }
    
    func previewSound(_ soundName: String) {
        // Stop any currently playing sound
        currentlyPlayingSound?.stop()
        
        previewingSound = soundName
        
        // Try system sound first
        if let sound = NSSound(named: soundName) {
            currentlyPlayingSound = sound
            sound.play()
        } else {
            // Try custom sound from app support
            let fileManager = FileManager.default
            let appSupport = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
            let soundsDir = appSupport.appendingPathComponent("WindDownApp/CustomSounds")
            
            if let files = try? fileManager.contentsOfDirectory(at: soundsDir, includingPropertiesForKeys: nil) {
                if let file = files.first(where: { $0.deletingPathExtension().lastPathComponent == soundName }) {
                    if let sound = NSSound(contentsOf: file, byReference: false) {
                        currentlyPlayingSound = sound
                        sound.play()
                    }
                }
            }
        }
    }
}
