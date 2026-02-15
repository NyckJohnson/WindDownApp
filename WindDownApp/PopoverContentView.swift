import SwiftUI
import CoreData

struct PopoverContentView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @StateObject private var routineManager = RoutineManager.shared
    
    let onRoutineTap: (Routine) -> Void
    let onStartRoutine: (Routine) -> Void
    
    @FetchRequest(
        sortDescriptors: [NSSortDescriptor(keyPath: \Routine.orderIndex, ascending: true)],
        animation: .default)
    private var routines: FetchedResults<Routine>
    
    @State private var showingManualStart = false
    
    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                Text("Wind Down")
                    .font(.headline)
                Spacer()
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            
            Divider()
            
            // Routine list
            if routines.isEmpty {
                emptyState
            } else {
                ScrollView {
                    VStack(spacing: 0) {
                        ForEach(routines, id: \.id) { routine in
                            Button(action: {
                                print("Button tapped for routine: \(routine.name)")
                                onRoutineTap(routine)
                            }) {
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
                            .buttonStyle(.plain)
                            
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
            
            // Start button at bottom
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
        .frame(width: 280, height: 400)
        .sheet(isPresented: $showingManualStart) {
            ManualStartSheet(
                routines: routines.filter { $0.isScheduled },
                onStart: onStartRoutine
            )
        }
    }
    
    var emptyState: some View {
        VStack(spacing: 12) {
            Image(systemName: "moon.stars")
                .font(.system(size: 32))
                .foregroundColor(.secondary)
            
            Text("No Routines")
                .font(.headline)
            
            Button(action: addRoutine) {
                HStack {
                    Image(systemName: "plus.circle.fill")
                    Text("Create Routine")
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(Color.accentColor)
                .foregroundColor(.white)
                .cornerRadius(6)
            }
            .buttonStyle(.plain)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
    
    func addRoutine() {
        let newRoutine = Routine(context: viewContext)
        newRoutine.id = UUID()
        newRoutine.name = "New Routine"
        newRoutine.isEnabled = false
        newRoutine.orderIndex = Int16(routines.count)
        newRoutine.scheduledTime = nil
        
        try? viewContext.save()
        
        // Open window for new routine
        onRoutineTap(newRoutine)
    }
}

struct ManualStartSheet: View {
    @Environment(\.dismiss) private var dismiss
    let routines: [Routine]
    let onStart: (Routine) -> Void
    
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
                            onStart(routine)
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
