import SwiftUI
import CoreData

struct ActiveRoutineView: View {
    @StateObject private var routineManager = RoutineManager.shared
    @Environment(\.managedObjectContext) private var viewContext
    @Binding var showingAllRoutinesEdit: Bool
    
    var body: some View {
        ZStack {
            if let routine = routineManager.currentRoutine {
                let cards = routine.cardsArray
                
                if routineManager.currentCardIndex < cards.count {
                    let currentCard = cards[routineManager.currentCardIndex]
                    
                    VStack(spacing: 0) {
                        // Progress section
                        VStack(spacing: 16) {
                            // Routine name
                            Text(routine.name)
                                .font(.headline)
                                .foregroundColor(.secondary)
                            
                            // Progress dots
                            HStack(spacing: 8) {
                                ForEach(0..<cards.count, id: \.self) { index in
                                    ProgressDot(
                                        state: index < routineManager.currentCardIndex ? .completed :
                                               index == routineManager.currentCardIndex ? .active : .pending
                                    )
                                }
                            }
                            .padding(.vertical, 8)
                            
                            // Card title
                            Text(currentCard.title)
                                .font(.title)
                                .fontWeight(.bold)
                                .multilineTextAlignment(.center)
                            
                            // Timer
                            if let startTime = routineManager.currentCardStartTime {
                                ModernTimerView(
                                    startTime: startTime,
                                    durationMinutes: Int(currentCard.durationMinutes),
                                    isAlarmSounding: routineManager.isAlarmSounding
                                )
                            }
                        }
                        .padding(.vertical, 24)
                        .padding(.horizontal, 20)
                        
                        Divider()
                        
                        // Todo list
                        ScrollView {
                            VStack(spacing: 12) {
                                ForEach(currentCard.todosArray, id: \.id) { todo in
                                    ModernTodoRow(todo: todo)
                                }
                            }
                            .padding(20)
                        }
                        
                        // Action buttons
                        VStack(spacing: 12) {
                            if routineManager.isAlarmSounding {
                                Button(action: {
                                    routineManager.snoozeCurrentCard()
                                }) {
                                    HStack {
                                        Image(systemName: "alarm.fill")
                                        Text("Snooze (\(currentCard.snoozeMinutes) min)")
                                            .fontWeight(.semibold)
                                    }
                                    .frame(maxWidth: .infinity)
                                    .padding()
                                    .background(
                                        LinearGradient(
                                            colors: [.orange, .red],
                                            startPoint: .leading,
                                            endPoint: .trailing
                                        )
                                    )
                                    .foregroundColor(.white)
                                    .cornerRadius(12)
                                }
                                .buttonStyle(.plain)
                            }
                            
                            Button(action: {
                                routineManager.completeCurrentCard()
                            }) {
                                HStack {
                                    Image(systemName: "checkmark.circle.fill")
                                    Text("Complete")
                                        .fontWeight(.semibold)
                                }
                                .frame(maxWidth: .infinity)
                                .padding()
                                .background(
                                    routineManager.isCardComplete(currentCard) ?
                                    LinearGradient(
                                        colors: [.green, .green.opacity(0.8)],
                                        startPoint: .leading,
                                        endPoint: .trailing
                                    ) :
                                    LinearGradient(
                                        colors: [.gray.opacity(0.3), .gray.opacity(0.3)],
                                        startPoint: .leading,
                                        endPoint: .trailing
                                    )
                                )
                                .foregroundColor(.white)
                                .cornerRadius(12)
                            }
                            .buttonStyle(.plain)
                            .disabled(!routineManager.isCardComplete(currentCard))
                            
                            Button(action: {
                                showingAllRoutinesEdit = true
                            }) {
                                Text("Edit All Routines")
                                    .font(.subheadline)
                                    .foregroundColor(.secondary)
                            }
                            .buttonStyle(.plain)
                        }
                        .padding(20)
                    }
                }
            }
        }
    }
}

// Progress dot indicator
struct ProgressDot: View {
    enum State {
        case completed, active, pending
    }
    
    let state: State
    
    var body: some View {
        Circle()
            .fill(fillColor)
            .frame(width: dotSize, height: dotSize)
            .overlay(
                Circle()
                    .strokeBorder(strokeColor, lineWidth: state == .active ? 2 : 0)
            )
            .shadow(color: state == .active ? .blue.opacity(0.3) : .clear, radius: 4)
    }
    
    var dotSize: CGFloat {
        switch state {
        case .active: return 12
        case .completed, .pending: return 8
        }
    }
    
    var fillColor: Color {
        switch state {
        case .completed: return .green
        case .active: return .blue
        case .pending: return .gray.opacity(0.3)
        }
    }
    
    var strokeColor: Color {
        switch state {
        case .active: return .blue.opacity(0.5)
        default: return .clear
        }
    }
}

// Modern timer display
struct ModernTimerView: View {
    let startTime: Date
    let durationMinutes: Int
    let isAlarmSounding: Bool
    
    @State private var timeRemaining: TimeInterval = 0
    
    let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()
    
    var body: some View {
        VStack(spacing: 8) {
            ZStack {
                // Background circle
                Circle()
                    .stroke(Color.secondary.opacity(0.2), lineWidth: 8)
                    .frame(width: 120, height: 120)
                
                // Progress circle
                Circle()
                    .trim(from: 0, to: progress)
                    .stroke(
                        progressGradient,
                        style: StrokeStyle(lineWidth: 8, lineCap: .round)
                    )
                    .frame(width: 120, height: 120)
                    .rotationEffect(.degrees(-90))
                    .animation(.linear(duration: 1), value: progress)
                
                // Time text
                VStack(spacing: 4) {
                    Text(timeRemainingString)
                        .font(.system(size: 28, weight: .bold, design: .rounded))
                        .monospacedDigit()
                        .foregroundColor(textColor)
                    
                    if timeRemaining <= 0 && !isAlarmSounding {
                        Text("Complete!")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
            }
            
            if isAlarmSounding {
                HStack(spacing: 4) {
                    Image(systemName: "bell.fill")
                        .font(.caption)
                    Text("Alarm Sounding")
                        .font(.caption)
                        .fontWeight(.semibold)
                }
                .foregroundColor(.orange)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(Color.orange.opacity(0.15))
                .cornerRadius(8)
            }
        }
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
    
    var progress: CGFloat {
        let total = TimeInterval(durationMinutes * 60)
        return CGFloat(1 - (timeRemaining / total))
    }
    
    var progressGradient: LinearGradient {
        if timeRemaining <= 0 {
            return LinearGradient(
                colors: [.green, .green.opacity(0.7)],
                startPoint: .leading,
                endPoint: .trailing
            )
        } else if timeRemaining < 60 {
            return LinearGradient(
                colors: [.red, .orange],
                startPoint: .leading,
                endPoint: .trailing
            )
        } else if timeRemaining < 300 {
            return LinearGradient(
                colors: [.orange, .yellow],
                startPoint: .leading,
                endPoint: .trailing
            )
        } else {
            return LinearGradient(
                colors: [.blue, .purple],
                startPoint: .leading,
                endPoint: .trailing
            )
        }
    }
    
    var textColor: Color {
        if timeRemaining <= 0 {
            return .green
        } else if timeRemaining < 60 {
            return .red
        } else if timeRemaining < 300 {
            return .orange
        } else {
            return .primary
        }
    }
    
    var timeRemainingString: String {
        if timeRemaining <= 0 {
            return "0:00"
        }
        
        let minutes = Int(timeRemaining) / 60
        let seconds = Int(timeRemaining) % 60
        return String(format: "%d:%02d", minutes, seconds)
    }
}

// Modern todo row
struct ModernTodoRow: View {
    @ObservedObject var todo: TodoItem
    
    var body: some View {
        Button(action: {
            withAnimation(.spring(response: 0.3)) {
                todo.isCompleted.toggle()
                try? todo.managedObjectContext?.save()
            }
        }) {
            HStack(spacing: 12) {
                ZStack {
                    Circle()
                        .strokeBorder(todo.isCompleted ? Color.green : Color.secondary.opacity(0.3), lineWidth: 2)
                        .frame(width: 24, height: 24)
                    
                    if todo.isCompleted {
                        Image(systemName: "checkmark")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundColor(.green)
                    }
                }
                
                Text(todo.title)
                    .font(.body)
                    .strikethrough(todo.isCompleted)
                    .foregroundColor(todo.isCompleted ? .secondary : .primary)
                
                Spacer()
            }
            .padding(14)
            .background(
                RoundedRectangle(cornerRadius: 10)
                    .fill(todo.isCompleted ? Color.green.opacity(0.05) : Color(nsColor: .controlBackgroundColor))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 10)
                    .strokeBorder(
                        todo.isCompleted ? Color.green.opacity(0.3) : Color.secondary.opacity(0.1),
                        lineWidth: 1
                    )
            )
        }
        .buttonStyle(.plain)
    }
}

#Preview {
    ActiveRoutineView(showingAllRoutinesEdit: .constant(false))
        .environment(\.managedObjectContext, PersistenceController.shared.container.viewContext)
}
