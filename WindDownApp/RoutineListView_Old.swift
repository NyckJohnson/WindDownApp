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
        VStack(spacing: 0) {
            if routines.isEmpty {
                emptyStateView
            } else {
                ScrollView {
                    VStack(spacing: 12) {
                        ForEach(routines, id: \.id) { routine in
                            RoutineSummaryView(routine: routine)
                                .onTapGesture {
                                    selectedRoutine = routine
                                    showingRoutineDetail = true
                                }
                        }
                        
                        Button(action: addRoutine) {
                            Label("Add Routine", systemImage: "plus.circle.fill")
                                .frame(maxWidth: .infinity)
                                .padding()
                                .background(Color.accentColor.opacity(0.1))
                                .cornerRadius(10)
                        }
                        .buttonStyle(.plain)
                    }
                    .padding()
                }
            }
            
            Spacer()
            
            // Manual start button
            Button(action: {
                showingManualStart = true
            }) {
                Text("Start Routine")
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.accentColor)
                    .foregroundColor(.white)
                    .cornerRadius(10)
            }
            .buttonStyle(.plain)
            .padding()
            .disabled(routines.filter { $0.isScheduled }.isEmpty)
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
        VStack(spacing: 20) {
            Image(systemName: "moon.stars")
                .font(.system(size: 60))
                .foregroundColor(.secondary)
            
            Text("No Routines")
                .font(.title3)
                .fontWeight(.semibold)
            
            Text("Create your first routine to get started")
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
            
            Button(action: addRoutine) {
                Label("Add Routine", systemImage: "plus.circle.fill")
                    .padding()
                    .background(Color.accentColor)
                    .foregroundColor(.white)
                    .cornerRadius(10)
            }
            .buttonStyle(.plain)
        }
        .padding()
    }
    
    func loadRoutines() {
        routines = routineManager.fetchRoutinesSortedByNextOccurrence()
        
        // Create default routine if none exist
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

struct RoutineSummaryView: View {
    @ObservedObject var routine: Routine
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(routine.name)
                        .font(.headline)
                    
                    if let scheduledTime = routine.scheduledTime {
                        HStack(spacing: 4) {
                            Image(systemName: "clock")
                                .font(.caption)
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
                
                VStack(alignment: .trailing, spacing: 4) {
                    Text("\(routine.cardsArray.count) cards")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    
                    if !routine.isEnabled {
                        Text("Disabled")
                            .font(.caption2)
                            .foregroundColor(.red)
                    }
                }
                
                Image(systemName: "chevron.right")
                    .foregroundColor(.secondary)
                    .font(.caption)
            }
        }
        .padding()
        .background(Color.gray.opacity(0.05))
        .cornerRadius(10)
    }
}

struct ManualStartView: View {
    @Environment(\.dismiss) private var dismiss
    let routines: [Routine]
    @StateObject private var routineManager = RoutineManager.shared
    
    var body: some View {
        NavigationView {
            List(routines, id: \.id) { routine in
                Button(action: {
                    routineManager.startRoutine(routine)
                    dismiss()
                }) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(routine.name)
                            .font(.headline)
                        
                        if let scheduledTime = routine.scheduledTime {
                            Text("Scheduled for \(scheduledTime, style: .time)")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                        
                        Text("\(routine.cardsArray.count) cards")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
            }
            .navigationTitle("Start Routine")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
            }
        }
        .frame(width: 300, height: 400)
    }
}

#Preview {
    RoutineListView()
        .environment(\.managedObjectContext, PersistenceController.shared.container.viewContext)
}
