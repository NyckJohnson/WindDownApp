import SwiftUI
import CoreData

struct RoutineListView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @StateObject private var routineManager = RoutineManager.shared
    
    let onRoutineTap: (Routine) -> Void
    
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
                    VStack(spacing: 0) {
                        ForEach(routines, id: \.id) { routine in
                            CompactRoutineRow(routine: routine)
                                .onTapGesture {
                                    onRoutineTap(routine)
                                }
                            
                            if routine.id != routines.last?.id {
                                Divider()
                                    .padding(.leading, 12)
                            }
                        }
                        
                        Divider()
                        
                        // Add routine button
                        Button(action: addRoutine) {
                            HStack(spacing: 8) {
                                Image(systemName: "plus.circle.fill")
                                Text("New Routine")
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .contentShape(Rectangle())
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            
            Spacer()
            
            // Start button at bottom if routines exist
            if !routines.isEmpty && routines.contains(where: { $0.isScheduled }) {
                Divider()
                Button(action: { showingManualStart = true }) {
                    HStack {
                        Image(systemName: "play.fill")
                        Text("Start Routine")
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                }
                .buttonStyle(.plain)
                .background(Color.accentColor.opacity(0.1))
            }
        }
        .onAppear {
            loadRoutines()
        }
        .onChange(of: viewContext) { _ in
            loadRoutines()
        }
        .sheet(isPresented: $showingManualStart) {
            ManualStartView(routines: routines.filter { $0.isScheduled })
        }
    }
    
    var emptyStateView: some View {
        VStack(spacing: 16) {
            Image(systemName: "moon.stars")
                .font(.system(size: 40))
                .foregroundColor(.secondary)
            
            Text("No Routines")
                .font(.headline)
            
            Text("Create your first routine")
                .font(.caption)
                .foregroundColor(.secondary)
            
            Button(action: addRoutine) {
                HStack {
                    Image(systemName: "plus.circle.fill")
                    Text("Create Routine")
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .background(Color.accentColor)
                .foregroundColor(.white)
                .cornerRadius(8)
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
        loadRoutines()
        
        // Open window for new routine
        onRoutineTap(newRoutine)
    }
}

// Compact single-line routine row
struct CompactRoutineRow: View {
    @ObservedObject var routine: Routine
    
    var body: some View {
        HStack(spacing: 8) {
            Text(routine.name)
                .font(.body)
            
            Spacer()
            
            if let scheduledTime = routine.scheduledTime {
                Text(scheduledTime, style: .time)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            Image(systemName: "chevron.right")
                .font(.caption2)
                .foregroundColor(.secondary)
        }
        .contentShape(Rectangle())
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
    }
}

struct ManualStartView: View {
    @Environment(\.dismiss) private var dismiss
    let routines: [Routine]
    @StateObject private var routineManager = RoutineManager.shared
    
    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text("Start Routine")
                    .font(.headline)
                Spacer()
                Button("Cancel") { dismiss() }
            }
            .padding()
            
            Divider()
            
            ScrollView {
                VStack(spacing: 0) {
                    ForEach(routines, id: \.id) { routine in
                        Button(action: {
                            routineManager.startRoutine(routine)
                            dismiss()
                        }) {
                            HStack {
                                Text(routine.name)
                                Spacer()
                                if let time = routine.scheduledTime {
                                    Text(time, style: .time)
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                }
                            }
                            .contentShape(Rectangle())
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                        }
                        .buttonStyle(.plain)
                        
                        if routine.id != routines.last?.id {
                            Divider()
                                .padding(.leading, 12)
                        }
                    }
                }
            }
        }
        .frame(width: 250, height: 300)
    }
}

#Preview {
    RoutineListView(onRoutineTap: { _ in })
        .environment(\.managedObjectContext, PersistenceController.shared.container.viewContext)
}
