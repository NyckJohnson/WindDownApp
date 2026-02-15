import SwiftUI
import CoreData
import UniformTypeIdentifiers

struct AllRoutinesEditView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @Binding var showingAllRoutinesEdit: Bool
    @StateObject private var routineManager = RoutineManager.shared
    
    @State private var routines: [Routine] = []
    @State private var editingCard: Card?
    @State private var showingCardEditor = false
    @State private var editingRoutine: Routine?
    @State private var showingRoutineEditor = false
    
    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                Text("Edit Routines")
                    .font(.title2)
                    .fontWeight(.semibold)
                
                Spacer()
                
                Button(action: {
                    showingAllRoutinesEdit = false
                }) {
                    Text("Back to Current")
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(Color.accentColor)
                        .foregroundColor(.white)
                        .cornerRadius(8)
                }
                .buttonStyle(.plain)
            }
            .padding()
            
            Divider()
            
            // Routines in columns
            ScrollView(.horizontal, showsIndicators: true) {
                HStack(alignment: .top, spacing: 20) {
                    ForEach(routines, id: \.id) { routine in
                        RoutineColumnView(
                            routine: routine,
                            editingCard: $editingCard,
                            showingCardEditor: $showingCardEditor,
                            editingRoutine: $editingRoutine,
                            showingRoutineEditor: $showingRoutineEditor,
                            onRefresh: loadRoutines
                        )
                    }
                    
                    // Add routine button
                    VStack {
                        Button(action: addRoutine) {
                            VStack(spacing: 8) {
                                Image(systemName: "plus.circle.fill")
                                    .font(.largeTitle)
                                Text("Add Routine")
                                    .font(.caption)
                            }
                            .frame(width: 250)
                            .frame(minHeight: 200)
                            .background(Color.gray.opacity(0.1))
                            .cornerRadius(12)
                        }
                        .buttonStyle(.plain)
                        
                        Spacer()
                    }
                }
                .padding()
            }
        }
        .onAppear {
            loadRoutines()
        }
        .sheet(isPresented: $showingCardEditor) {
            if let card = editingCard {
                CardEditorView(card: card)
            }
        }
        .sheet(isPresented: $showingRoutineEditor) {
            if let routine = editingRoutine {
                RoutineDetailView(routine: routine)
            }
        }
    }
    
    func loadRoutines() {
        routines = routineManager.fetchRoutines()
    }
    
    func addRoutine() {
        let newRoutine = Routine(context: viewContext)
        newRoutine.id = UUID()
        newRoutine.name = "New Routine"
        newRoutine.isEnabled = true
        newRoutine.orderIndex = Int16(routines.count)
        newRoutine.scheduledTime = nil
        
        try? viewContext.save()
        
        loadRoutines()
        
        editingRoutine = newRoutine
        showingRoutineEditor = true
    }
}

struct RoutineColumnView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @ObservedObject var routine: Routine
    @Binding var editingCard: Card?
    @Binding var showingCardEditor: Bool
    @Binding var editingRoutine: Routine?
    @Binding var showingRoutineEditor: Bool
    let onRefresh: () -> Void
    
    @State private var draggedCard: Card?
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Routine header
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(routine.name)
                            .font(.headline)
                        
                        if let scheduledTime = routine.scheduledTime {
                            HStack(spacing: 4) {
                                Image(systemName: "clock")
                                    .font(.caption2)
                                Text(scheduledTime, style: .time)
                                    .font(.caption)
                            }
                            .foregroundColor(routine.isEnabled ? .secondary : .red)
                        } else {
                            Text("Not scheduled")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                    
                    Spacer()
                    
                    Button(action: {
                        editingRoutine = routine
                        showingRoutineEditor = true
                    }) {
                        Image(systemName: "pencil.circle")
                            .imageScale(.large)
                    }
                    .buttonStyle(.plain)
                }
                .padding()
                .background(Color.accentColor.opacity(0.1))
                .cornerRadius(8)
            }
            
            // Cards
            ScrollView {
                VStack(spacing: 8) {
                    ForEach(routine.cardsArray, id: \.id) { card in
                        DraggableCardView(
                            card: card,
                            routine: routine,
                            draggedCard: $draggedCard,
                            onTap: {
                                editingCard = card
                                showingCardEditor = true
                            },
                            onRefresh: onRefresh
                        )
                    }
                }
            }
            .frame(maxHeight: .infinity)
            .onDrop(of: [.text], delegate: RoutineDropDelegate(
                routine: routine,
                draggedCard: $draggedCard,
                viewContext: viewContext,
                onRefresh: onRefresh
            ))
            
            // Add card button
            Button(action: {
                addCard(to: routine)
            }) {
                Label("Add Card", systemImage: "plus.circle")
                    .font(.caption)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                    .background(Color.gray.opacity(0.1))
                    .cornerRadius(6)
            }
            .buttonStyle(.plain)
        }
        .frame(width: 250)
        .padding()
        .background(Color.gray.opacity(0.05))
        .cornerRadius(12)
    }
    
    func addCard(to routine: Routine) {
        let newCard = Card(context: viewContext)
        newCard.id = UUID()
        newCard.title = "New Card"
        newCard.durationMinutes = 30
        newCard.snoozeMinutes = 5
        newCard.orderIndex = Int16(routine.cardsArray.count)
        newCard.alarmSoundName = "Sosumi"
        newCard.routine = routine
        
        try? viewContext.save()
        
        editingCard = newCard
        showingCardEditor = true
        onRefresh()
    }
}

struct DraggableCardView: View {
    @ObservedObject var card: Card
    let routine: Routine
    @Binding var draggedCard: Card?
    let onTap: () -> Void
    let onRefresh: () -> Void
    
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(card.title)
                .font(.subheadline)
                .fontWeight(.medium)
            
            HStack {
                Label("\(card.durationMinutes) min", systemImage: "clock")
                    .font(.caption2)
                
                Spacer()
                
                Text("\(card.todosArray.count) items")
                    .font(.caption2)
            }
            .foregroundColor(.secondary)
        }
        .padding(12)
        .background(draggedCard?.id == card.id ? Color.accentColor.opacity(0.2) : Color.white)
        .cornerRadius(8)
        .shadow(color: .black.opacity(0.1), radius: 2)
        .onTapGesture {
            onTap()
        }
        .onDrag {
            draggedCard = card
            return NSItemProvider(object: card.id.uuidString as NSString)
        }
    }
}

struct RoutineDropDelegate: DropDelegate {
    let routine: Routine
    @Binding var draggedCard: Card?
    let viewContext: NSManagedObjectContext
    let onRefresh: () -> Void
    
    func performDrop(info: DropInfo) -> Bool {
        guard let draggedCard = draggedCard else { return false }
        
        // Move card to this routine
        if draggedCard.routine?.id != routine.id {
            draggedCard.routine = routine
            draggedCard.orderIndex = Int16(routine.cardsArray.count)
            
            try? viewContext.save()
            
            // Reorder cards in source routine
            if let sourceRoutine = draggedCard.routine {
                let sourceCards = sourceRoutine.cardsArray
                for (index, card) in sourceCards.enumerated() {
                    card.orderIndex = Int16(index)
                }
            }
            
            try? viewContext.save()
            onRefresh()
        }
        
        self.draggedCard = nil
        return true
    }
    
    func dropUpdated(info: DropInfo) -> DropProposal? {
        return DropProposal(operation: .move)
    }
}

#Preview {
    AllRoutinesEditView(showingAllRoutinesEdit: .constant(true))
        .environment(\.managedObjectContext, PersistenceController.shared.container.viewContext)
}
