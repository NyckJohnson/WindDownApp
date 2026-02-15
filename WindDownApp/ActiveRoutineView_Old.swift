import SwiftUI
import CoreData

struct ActiveRoutineView: View {
    @StateObject private var routineManager = RoutineManager.shared
    @Environment(\.managedObjectContext) private var viewContext
    @Binding var showingAllRoutinesEdit: Bool
    
    var body: some View {
        VStack(spacing: 20) {
            if let routine = routineManager.currentRoutine {
                let cards = routine.cardsArray
                
                if routineManager.currentCardIndex < cards.count {
                    let currentCard = cards[routineManager.currentCardIndex]
                    
                    // Progress indicator
                    HStack(spacing: 8) {
                        ForEach(0..<cards.count, id: \.self) { index in
                            Circle()
                                .fill(index < routineManager.currentCardIndex ? Color.green :
                                      index == routineManager.currentCardIndex ? Color.accentColor :
                                      Color.gray.opacity(0.3))
                                .frame(width: 8, height: 8)
                        }
                    }
                    .padding(.top)
                    
                    // Routine and card info
                    VStack(spacing: 8) {
                        Text(routine.name)
                            .font(.headline)
                            .foregroundColor(.secondary)
                        
                        Text(currentCard.title)
                            .font(.title3)
                            .fontWeight(.semibold)
                        
                        if let startTime = routineManager.currentCardStartTime {
                            TimeRemainingView(startTime: startTime, durationMinutes: Int(currentCard.durationMinutes))
                        }
                    }
                    .padding()
                    
                    // Todo list
                    ScrollView {
                        VStack(spacing: 12) {
                            ForEach(currentCard.todosArray, id: \.id) { todo in
                                TodoRowView(todo: todo)
                            }
                        }
                        .padding()
                    }
                    
                    Spacer()
                    
                    // Action buttons
                    VStack(spacing: 12) {
                        if routineManager.isAlarmSounding {
                            Button(action: {
                                routineManager.snoozeCurrentCard()
                            }) {
                                Text("Snooze (\(currentCard.snoozeMinutes) min)")
                                    .frame(maxWidth: .infinity)
                                    .padding()
                                    .background(Color.orange)
                                    .foregroundColor(.white)
                                    .cornerRadius(10)
                            }
                            .buttonStyle(.plain)
                        }
                        
                        Button(action: {
                            routineManager.completeCurrentCard()
                        }) {
                            Text("Finished")
                                .frame(maxWidth: .infinity)
                                .padding()
                                .background(routineManager.isCardComplete(currentCard) ? Color.green : Color.gray)
                                .foregroundColor(.white)
                                .cornerRadius(10)
                        }
                        .buttonStyle(.plain)
                        .disabled(!routineManager.isCardComplete(currentCard))
                        
                        Button(action: {
                            showingAllRoutinesEdit = true
                        }) {
                            Text("Edit All Routines")
                                .frame(maxWidth: .infinity)
                                .padding()
                                .background(Color.gray.opacity(0.2))
                                .foregroundColor(.primary)
                                .cornerRadius(10)
                        }
                        .buttonStyle(.plain)
                    }
                    .padding()
                }
            }
        }
    }
}

struct TimeRemainingView: View {
    let startTime: Date
    let durationMinutes: Int
    @State private var timeRemaining: TimeInterval = 0
    
    let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()
    
    var body: some View {
        Text(timeRemainingString)
            .font(.system(.title, design: .rounded))
            .monospacedDigit()
            .foregroundColor(timeRemaining < 60 ? .red : timeRemaining < 300 ? .orange : .primary)
            .onReceive(timer) { _ in
                updateTimeRemaining()
            }
            .onAppear {
                updateTimeRemaining()
            }
    }
    
    func updateTimeRemaining() {
        let elapsed = Date().timeIntervalSince(startTime)
        let total = TimeInterval(durationMinutes * 60)
        timeRemaining = max(0, total - elapsed)
    }
    
    var timeRemainingString: String {
        if timeRemaining <= 0 {
            return "Time's Up!"
        }
        
        let minutes = Int(timeRemaining) / 60
        let seconds = Int(timeRemaining) % 60
        return String(format: "%d:%02d", minutes, seconds)
    }
}

struct TodoRowView: View {
    @ObservedObject var todo: TodoItem
    
    var body: some View {
        HStack(spacing: 12) {
            Button(action: {
                todo.isCompleted.toggle()
                try? todo.managedObjectContext?.save()
            }) {
                Image(systemName: todo.isCompleted ? "checkmark.circle.fill" : "circle")
                    .imageScale(.large)
                    .foregroundColor(todo.isCompleted ? .green : .gray)
            }
            .buttonStyle(.plain)
            
            Text(todo.title)
                .strikethrough(todo.isCompleted)
                .foregroundColor(todo.isCompleted ? .secondary : .primary)
            
            Spacer()
        }
        .padding()
        .background(Color.gray.opacity(0.05))
        .cornerRadius(8)
    }
}

#Preview {
    ActiveRoutineView(showingAllRoutinesEdit: .constant(false))
        .environment(\.managedObjectContext, PersistenceController.shared.container.viewContext)
}
