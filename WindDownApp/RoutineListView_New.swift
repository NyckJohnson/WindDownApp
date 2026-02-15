import SwiftUI
import CoreData

struct RoutineListView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @StateObject private var routineManager = RoutineManager.shared
    
    @State private var routines: [Routine] = []
    @State private var selectedRoutine: Routine?
    @State private var showingRoutineDetail = false
    @State private var showingManualStart = false
    
    var body: some View {
        ZStack {
            if routines.isEmpty {
                emptyStateView
            } else {
                ScrollView {
                    VStack(spacing: 16) {
                        ForEach(routines, id: \.id) { routine in
                            ModernRoutineCard(routine: routine)
                                .onTapGesture {
                                    selectedRoutine = routine
                                    showingRoutineDetail = true
                                }
                        }
                        
                        // Add routine button
                        Button(action: addRoutine) {
                            HStack {
                                Image(systemName: "plus.circle.fill")
                                    .font(.title3)
                                Text("New Routine")
                                    .font(.headline)
                            }
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(
                                RoundedRectangle(cornerRadius: 12)
                                    .strokeBorder(style: StrokeStyle(lineWidth: 2, dash: [8]))
                                    .foregroundColor(.accentColor.opacity(0.5))
                            )
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(20)
                }
            }
            
            // Floating action button for manual start
            if !routines.isEmpty && routines.contains(where: { $0.isScheduled }) {
                VStack {
                    Spacer()
                    HStack {
                        Spacer()
                        Button(action: { showingManualStart = true }) {
                            HStack(spacing: 8) {
                                Image(systemName: "play.fill")
                                Text("Start Now")
                                    .fontWeight(.semibold)
                            }
                            .foregroundColor(.white)
                            .padding(.horizontal, 20)
                            .padding(.vertical, 12)
                            .background(
                                LinearGradient(
                                    colors: [.blue, .purple],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                            .cornerRadius(20)
                            .shadow(color: .blue.opacity(0.3), radius: 8, x: 0, y: 4)
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(20)
                }
            }
        }
        .onAppear {
            loadRoutines()
        }
        .onChange(of: viewContext) { _ in
            loadRoutines()
        }
        .sheet(isPresented: $showingRoutineDetail) {
            if let routine = selectedRoutine {
                RoutineDetailView(routine: routine)
            }
        }
        .sheet(isPresented: $showingManualStart) {
            ManualStartView(routines: routines.filter { $0.isScheduled })
        }
    }
    
    var emptyStateView: some View {
        VStack(spacing: 24) {
            Image(systemName: "moon.stars.fill")
                .font(.system(size: 64))
                .foregroundStyle(
                    LinearGradient(
                        colors: [.purple.opacity(0.6), .blue.opacity(0.6)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
            
            VStack(spacing: 8) {
                Text("No Routines Yet")
                    .font(.title2)
                    .fontWeight(.semibold)
                
                Text("Create your first routine to get started")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
            }
            
            Button(action: addRoutine) {
                HStack {
                    Image(systemName: "plus.circle.fill")
                    Text("Create Routine")
                        .fontWeight(.semibold)
                }
                .foregroundColor(.white)
                .padding(.horizontal, 24)
                .padding(.vertical, 12)
                .background(
                    LinearGradient(
                        colors: [.blue, .purple],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .cornerRadius(12)
                .shadow(color: .blue.opacity(0.3), radius: 8, x: 0, y: 4)
            }
            .buttonStyle(.plain)
        }
        .padding()
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
    
    func loadRoutines() {
        routines = routineManager.fetchRoutinesSortedByNextOccurrence()
        
        if routines.isEmpty {
            let defaultRoutine = routineManager.createDefaultRoutine()
            routines = [defaultRoutine]
        }
    }
    
    func addRoutine() {
        let newRoutine = Routine(context: viewContext)
        newRoutine.id = UUID()
        newRoutine.name = "New Routine"
        newRoutine.isEnabled = true
        newRoutine.orderIndex = Int16(routines.count)
        newRoutine.scheduledTime = nil
        
        try? viewContext.save()
        
        selectedRoutine = newRoutine
        showingRoutineDetail = true
        loadRoutines()
    }
}

// Modern card design for routines
struct ModernRoutineCard: View {
    @ObservedObject var routine: Routine
    
    var body: some View {
        HStack(spacing: 16) {
            // Icon circle
            ZStack {
                Circle()
                    .fill(iconBackgroundColor)
                    .frame(width: 50, height: 50)
                
                Image(systemName: iconName)
                    .font(.title3)
                    .foregroundColor(iconColor)
            }
            
            // Content
            VStack(alignment: .leading, spacing: 6) {
                Text(routine.name)
                    .font(.headline)
                    .foregroundColor(.primary)
                
                HStack(spacing: 12) {
                    if let scheduledTime = routine.scheduledTime {
                        Label {
                            Text(scheduledTime, style: .time)
                                .font(.subheadline)
                        } icon: {
                            Image(systemName: "clock.fill")
                                .font(.caption)
                        }
                        .foregroundColor(routine.isEnabled ? .secondary : .red)
                    } else {
                        Label("Not scheduled", systemImage: "clock.badge.xmark")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }
                    
                    Label("\(routine.cardsArray.count)", systemImage: "square.stack.fill")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
            }
            
            Spacer()
            
            // Status badge
            if !routine.isEnabled {
                Text("Disabled")
                    .font(.caption2)
                    .fontWeight(.semibold)
                    .foregroundColor(.white)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Color.red)
                    .cornerRadius(6)
            }
            
            Image(systemName: "chevron.right")
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color(nsColor: .controlBackgroundColor))
                .shadow(color: .black.opacity(0.05), radius: 4, x: 0, y: 2)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .strokeBorder(Color.secondary.opacity(0.1), lineWidth: 1)
        )
    }
    
    var iconName: String {
        if routine.name.lowercased().contains("morning") {
            return "sunrise.fill"
        } else if routine.name.lowercased().contains("night") || routine.name.lowercased().contains("bed") {
            return "moon.stars.fill"
        } else if routine.name.lowercased().contains("work") {
            return "briefcase.fill"
        } else {
            return "star.fill"
        }
    }
    
    var iconColor: Color {
        if routine.name.lowercased().contains("morning") {
            return .orange
        } else if routine.name.lowercased().contains("night") || routine.name.lowercased().contains("bed") {
            return .purple
        } else if routine.name.lowercased().contains("work") {
            return .blue
        } else {
            return .pink
        }
    }
    
    var iconBackgroundColor: Color {
        iconColor.opacity(0.15)
    }
}

struct ManualStartView: View {
    @Environment(\.dismiss) private var dismiss
    let routines: [Routine]
    @StateObject private var routineManager = RoutineManager.shared
    
    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                Text("Start Routine")
                    .font(.title2)
                    .fontWeight(.semibold)
                
                Spacer()
                
                Button(action: { dismiss() }) {
                    Image(systemName: "xmark.circle.fill")
                        .font(.title2)
                        .foregroundColor(.secondary)
                }
                .buttonStyle(.plain)
            }
            .padding()
            
            Divider()
            
            ScrollView {
                VStack(spacing: 12) {
                    ForEach(routines, id: \.id) { routine in
                        Button(action: {
                            routineManager.startRoutine(routine)
                            dismiss()
                        }) {
                            HStack(spacing: 12) {
                                ModernRoutineCard(routine: routine)
                            }
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding()
            }
        }
        .frame(width: 400, height: 450)
    }
}

#Preview {
    RoutineListView()
        .environment(\.managedObjectContext, PersistenceController.shared.container.viewContext)
}
