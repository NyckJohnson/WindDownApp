import SwiftUI
import CoreData

struct RoutineDetailView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @ObservedObject var routine: Routine
    
    @State private var name: String = ""
    @State private var scheduledTime: Date = Date()
    @State private var hasScheduledTime: Bool = true
    @State private var isEnabled: Bool = true
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                // Header
                Text("Edit Routine")
                    .font(.title2)
                    .fontWeight(.semibold)
                    .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal)
                .padding(.top)
                
                // Routine Name - bigger text field
                VStack(spacing: 0) {
                    TextField("", text: $name)
                        .font(.title3)
                        .textFieldStyle(.plain)
                        .padding()
                        .onChange(of: name) { _ in saveRoutine() }
                }
                .background(Color(nsColor: .controlBackgroundColor))
                .cornerRadius(8)
                .padding(.horizontal)
                
                // Schedule Settings
                VStack(spacing: 0) {
                    HStack {
                        Toggle("", isOn: $hasScheduledTime)
                            .toggleStyle(.checkbox)
                            .onChange(of: name) { _ in saveRoutine() }
                        
                        Text("Start Time")
                            .foregroundColor(hasScheduledTime ? .primary : .secondary)
                        
                        Spacer()
                        
                        if hasScheduledTime {
                            DatePicker("", selection: $scheduledTime, displayedComponents: .hourAndMinute)
                                .datePickerStyle(.field)
                                .labelsHidden()
                                .onChange(of: name) { _ in saveRoutine() }
                        } else {
                            Text("Not scheduled")
                                .foregroundColor(.secondary)
                                .font(.subheadline)
                        }
                    }
                    .padding()
                }
                .background(Color(nsColor: .controlBackgroundColor))
                .cornerRadius(8)
                .padding(.horizontal)
                
                // Cards Section
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Text("Cards")
                            .font(.headline)
                        Spacer()
                        Button(action: addCard) {
                            Label("Add Card", systemImage: "plus.circle")
                                .font(.subheadline)
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(.horizontal)
                    
                    // Using List with onMove for reliable reordering
                    List {
                        ForEach(routine.cardsArray, id: \.id) { card in
                            ExpandableCardView(card: card, viewContext: viewContext)
                                .listRowInsets(EdgeInsets())
                                .listRowSeparator(.hidden)
                        }
                        .onMove { source, destination in
                            moveCards(from: source, to: destination)
                        }
                    }
                    .listStyle(.plain)
                    .frame(height: CGFloat(routine.cardsArray.count) * 80 + 20)
                    .padding(.horizontal)
                }
                
                // Action Buttons at bottom
                HStack {
                    Spacer()
                    
                    Button("Delete Routine", role: .destructive) {
                        deleteRoutine()
                    }
                }
                .padding()
                .padding(.horizontal)
                
                Spacer()
            }
        }
        .onAppear {
            loadRoutineData()
        }
    }
    
    func loadRoutineData() {
        name = routine.name
        hasScheduledTime = routine.scheduledTime != nil
        isEnabled = routine.isEnabled
        if let time = routine.scheduledTime {
            scheduledTime = time
        }
    }
    
    func saveRoutine() {
        routine.name = name
        routine.isEnabled = hasScheduledTime  // Auto-set based on schedule
        routine.scheduledTime = hasScheduledTime ? scheduledTime : nil
        
        try? viewContext.save()
        
        // Reschedule timers
        RoutineManager.shared.scheduleDailyResets()
    }
    
    func addCard() {
        let newCard = Card(context: viewContext)
        newCard.id = UUID()
        newCard.title = "New Card"
        newCard.durationMinutes = 30
        newCard.snoozeMinutes = 5
        newCard.orderIndex = Int16(routine.cardsArray.count)
        newCard.alarmSoundName = "Sosumi"
        newCard.routine = routine
        
        try? viewContext.save()
    }
    
    func moveCard(from source: IndexSet, to destination: Int) {
        var cards = routine.cardsArray
        cards.move(fromOffsets: source, toOffset: destination)
        
        for (index, card) in cards.enumerated() {
            card.orderIndex = Int16(index)
        }
        
        try? viewContext.save()
    }
    
    func deleteCard(_ card: Card) {
        viewContext.delete(card)
        try? viewContext.save()
        
        // Reorder remaining cards
        let remainingCards = routine.cardsArray
        for (index, card) in remainingCards.enumerated() {
            card.orderIndex = Int16(index)
        }
        try? viewContext.save()
    }
    
    func deleteCards(at offsets: IndexSet) {
        let cards = routine.cardsArray
        for index in offsets {
            let card = cards[index]
            viewContext.delete(card)
        }
        
        try? viewContext.save()
        
        // Reorder remaining cards
        let remainingCards = routine.cardsArray
        for (index, card) in remainingCards.enumerated() {
            card.orderIndex = Int16(index)
        }
        try? viewContext.save()
    }
    
    func moveCards(from source: IndexSet, to destination: Int) {
        var cards = routine.cardsArray
        cards.move(fromOffsets: source, toOffset: destination)
        
        // Update orderIndex for all cards
        for (index, card) in cards.enumerated() {
            card.orderIndex = Int16(index)
        }
        
        routine.objectWillChange.send()
        try? viewContext.save()
    }
    
    func deleteRoutine() {
        viewContext.delete(routine)
        try? viewContext.save()
        
        // Close the window
        if let window = NSApplication.shared.windows.first(where: { $0.isKeyWindow }) {
            window.close()
        }
    }
}

struct ExpandableCardView: View {
    @ObservedObject var card: Card
    let viewContext: NSManagedObjectContext
    
    @State private var showingEditSheet: Bool = false
    @State private var isExpanded: Bool = false
    
    var body: some View {
        VStack(spacing: 0) {
            // Card Header
            HStack(spacing: 12) {
                // Expand/collapse button
                Button(action: { isExpanded.toggle() }) {
                    Image(systemName: isExpanded ? "chevron.down" : "chevron.right")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                .buttonStyle(.plain)
                
                VStack(alignment: .leading, spacing: 4) {
                    Text(card.title)
                        .font(.headline)
                    
                    HStack(spacing: 12) {
                        Label("\(card.durationMinutes) min", systemImage: "clock")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        
                        if card.todosArray.isEmpty {
                            Text("No items")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        } else {
                            let completed = card.todosArray.filter { $0.isCompleted }.count
                            Text("\(completed)/\(card.todosArray.count) done")
                                .font(.caption)
                                .foregroundColor(completed == card.todosArray.count ? .green : .secondary)
                        }
                    }
                }
                
                Spacer()
                
                // Edit button
                Button(action: { showingEditSheet = true }) {
                    Image(systemName: "pencil.circle")
                        .font(.title3)
                        .foregroundColor(.blue)
                }
                .buttonStyle(.plain)
            }
            .padding()
            .background(Color(nsColor: .controlBackgroundColor))
            
            // Expanded content
            if isExpanded {
                VStack(spacing: 0) {
                    // Notes section
                    if let notes = card.notes, !notes.isEmpty {
                        Divider()
                        
                        HStack {
                            Text(notes)
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }
                        .padding()
                        .background(Color(nsColor: .controlBackgroundColor).opacity(0.5))
                    }
                    
                    // To-dos section
                    if !card.todosArray.isEmpty {
                        Divider()
                        
                        ForEach(card.todosArray, id: \.id) { todo in
                            HStack {
                                Button(action: {
                                    todo.isCompleted.toggle()
                                    try? viewContext.save()
                                }) {
                                    Image(systemName: todo.isCompleted ? "checkmark.circle.fill" : "circle")
                                        .foregroundColor(todo.isCompleted ? .green : .secondary)
                                }
                                .buttonStyle(.plain)
                                
                                Text(todo.title)
                                    .strikethrough(todo.isCompleted)
                                    .foregroundColor(todo.isCompleted ? .secondary : .primary)
                                
                                Spacer()
                            }
                            .padding(.horizontal)
                            .padding(.vertical, 8)
                            .background(Color(nsColor: .controlBackgroundColor))
                            
                            if todo.id != card.todosArray.last?.id {
                                Divider()
                                    .padding(.leading, 48)
                            }
                        }
                    }
                }
            }
        }
        .background(Color(nsColor: .controlBackgroundColor))
        .cornerRadius(8)
        .sheet(isPresented: $showingEditSheet) {
            CardEditorView(card: card)
                .environment(\.managedObjectContext, viewContext)
        }
    }
}

struct CardRowView: View {
    @ObservedObject var card: Card
    
    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(card.title)
                    .font(.headline)
                
                HStack(spacing: 12) {
                    Label("\(card.durationMinutes) min", systemImage: "clock")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    
                    Text("\(card.todosArray.count) items")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            
            Spacer()
        }
        .padding(.vertical, 4)
    }
}


#Preview {
    RoutineDetailView(routine: RoutineManager.shared.createDefaultRoutine())
        .environment(\.managedObjectContext, PersistenceController.shared.container.viewContext)
}
