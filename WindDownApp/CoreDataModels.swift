import Foundation
import CoreData

// MARK: - Core Data Stack
class PersistenceController {
    static let shared = PersistenceController()
    
    let container: NSPersistentContainer
    
    init() {
        container = NSPersistentContainer(name: "WindDownModel")
        
        container.loadPersistentStores { description, error in
            if let error = error {
                fatalError("Unable to load persistent stores: \(error)")
            }
        }
        
        container.viewContext.automaticallyMergesChangesFromParent = true
    }
}

// MARK: - Routine Entity
@objc(Routine)
public class Routine: NSManagedObject {
    @NSManaged public var id: UUID
    @NSManaged public var name: String
    @NSManaged public var scheduledTime: Date?
    @NSManaged public var isEnabled: Bool
    @NSManaged public var orderIndex: Int16
    @NSManaged public var cards: NSSet?
    
    @nonobjc public class func fetchRequest() -> NSFetchRequest<Routine> {
        return NSFetchRequest<Routine>(entityName: "Routine")
    }
}

extension Routine {
    @objc(addCardsObject:)
    @NSManaged public func addToCards(_ value: Card)
    
    @objc(removeCardsObject:)
    @NSManaged public func removeFromCards(_ value: Card)
    
    @objc(addCards:)
    @NSManaged public func addToCards(_ values: NSSet)
    
    @objc(removeCards:)
    @NSManaged public func removeFromCards(_ values: NSSet)
    
    var cardsArray: [Card] {
        let set = cards as? Set<Card> ?? []
        return set.sorted { $0.orderIndex < $1.orderIndex }
    }
    
    var isScheduled: Bool {
        return scheduledTime != nil && isEnabled
    }
}

// MARK: - Card Entity
@objc(Card)
public class Card: NSManagedObject {
    @NSManaged public var id: UUID
    @NSManaged public var title: String
    @NSManaged public var durationMinutes: Int16
    @NSManaged public var snoozeMinutes: Int16
    @NSManaged public var orderIndex: Int16
    @NSManaged public var alarmSoundName: String?
    @NSManaged public var notes: String?
    @NSManaged public var routine: Routine?
    @NSManaged public var todos: NSSet?
    
    @nonobjc public class func fetchRequest() -> NSFetchRequest<Card> {
        return NSFetchRequest<Card>(entityName: "Card")
    }
}

extension Card {
    @objc(addTodosObject:)
    @NSManaged public func addToTodos(_ value: TodoItem)
    
    @objc(removeTodosObject:)
    @NSManaged public func removeFromTodos(_ value: TodoItem)
    
    @objc(addTodos:)
    @NSManaged public func addToTodos(_ values: NSSet)
    
    @objc(removeTodos:)
    @NSManaged public func removeFromTodos(_ values: NSSet)
    
    var todosArray: [TodoItem] {
        let set = todos as? Set<TodoItem> ?? []
        return set.sorted { $0.orderIndex < $1.orderIndex }
    }
}

// MARK: - TodoItem Entity
@objc(TodoItem)
public class TodoItem: NSManagedObject {
    @NSManaged public var id: UUID
    @NSManaged public var title: String
    @NSManaged public var isCompleted: Bool
    @NSManaged public var orderIndex: Int16
    @NSManaged public var card: Card?
    
    @nonobjc public class func fetchRequest() -> NSFetchRequest<TodoItem> {
        return NSFetchRequest<TodoItem>(entityName: "TodoItem")
    }
}

// MARK: - AppSettings Entity
@objc(AppSettings)
public class AppSettings: NSManagedObject {
    @NSManaged public var id: UUID
    // Global app preferences can be added here as needed
    
    @nonobjc public class func fetchRequest() -> NSFetchRequest<AppSettings> {
        return NSFetchRequest<AppSettings>(entityName: "AppSettings")
    }
}

// MARK: - Core Data Model Creation Helper
extension PersistenceController {
    static func createModel() -> NSManagedObjectModel {
        let model = NSManagedObjectModel()
        
        // Routine Entity
        let routineEntity = NSEntityDescription()
        routineEntity.name = "Routine"
        routineEntity.managedObjectClassName = NSStringFromClass(Routine.self)
        
        let routineId = NSAttributeDescription()
        routineId.name = "id"
        routineId.attributeType = .UUIDAttributeType
        routineId.isOptional = false
        
        let routineName = NSAttributeDescription()
        routineName.name = "name"
        routineName.attributeType = .stringAttributeType
        routineName.isOptional = false
        
        let routineTime = NSAttributeDescription()
        routineTime.name = "scheduledTime"
        routineTime.attributeType = .dateAttributeType
        routineTime.isOptional = true
        
        let routineEnabled = NSAttributeDescription()
        routineEnabled.name = "isEnabled"
        routineEnabled.attributeType = .booleanAttributeType
        routineEnabled.defaultValue = true
        
        let routineOrder = NSAttributeDescription()
        routineOrder.name = "orderIndex"
        routineOrder.attributeType = .integer16AttributeType
        routineOrder.defaultValue = 0
        
        routineEntity.properties = [routineId, routineName, routineTime, routineEnabled, routineOrder]
        
        // Card Entity
        let cardEntity = NSEntityDescription()
        cardEntity.name = "Card"
        cardEntity.managedObjectClassName = NSStringFromClass(Card.self)
        
        let cardId = NSAttributeDescription()
        cardId.name = "id"
        cardId.attributeType = .UUIDAttributeType
        cardId.isOptional = false
        
        let cardTitle = NSAttributeDescription()
        cardTitle.name = "title"
        cardTitle.attributeType = .stringAttributeType
        cardTitle.isOptional = false
        
        let cardDuration = NSAttributeDescription()
        cardDuration.name = "durationMinutes"
        cardDuration.attributeType = .integer16AttributeType
        cardDuration.defaultValue = 30
        
        let cardSnooze = NSAttributeDescription()
        cardSnooze.name = "snoozeMinutes"
        cardSnooze.attributeType = .integer16AttributeType
        cardSnooze.defaultValue = 5
        
        let cardOrder = NSAttributeDescription()
        cardOrder.name = "orderIndex"
        cardOrder.attributeType = .integer16AttributeType
        cardOrder.defaultValue = 0
        
        let cardSound = NSAttributeDescription()
        cardSound.name = "alarmSoundName"
        cardSound.attributeType = .stringAttributeType
        cardSound.isOptional = true
        cardSound.defaultValue = "Sosumi"
        
        cardEntity.properties = [cardId, cardTitle, cardDuration, cardSnooze, cardOrder, cardSound]
        
        // TodoItem Entity
        let todoEntity = NSEntityDescription()
        todoEntity.name = "TodoItem"
        todoEntity.managedObjectClassName = NSStringFromClass(TodoItem.self)
        
        let todoId = NSAttributeDescription()
        todoId.name = "id"
        todoId.attributeType = .UUIDAttributeType
        todoId.isOptional = false
        
        let todoTitle = NSAttributeDescription()
        todoTitle.name = "title"
        todoTitle.attributeType = .stringAttributeType
        todoTitle.isOptional = false
        
        let todoCompleted = NSAttributeDescription()
        todoCompleted.name = "isCompleted"
        todoCompleted.attributeType = .booleanAttributeType
        todoCompleted.defaultValue = false
        
        let todoOrder = NSAttributeDescription()
        todoOrder.name = "orderIndex"
        todoOrder.attributeType = .integer16AttributeType
        todoOrder.defaultValue = 0
        
        todoEntity.properties = [todoId, todoTitle, todoCompleted, todoOrder]
        
        // AppSettings Entity
        let settingsEntity = NSEntityDescription()
        settingsEntity.name = "AppSettings"
        settingsEntity.managedObjectClassName = NSStringFromClass(AppSettings.self)
        
        let settingsId = NSAttributeDescription()
        settingsId.name = "id"
        settingsId.attributeType = .UUIDAttributeType
        settingsId.isOptional = false
        
        settingsEntity.properties = [settingsId]
        
        // Relationships
        let routineCards = NSRelationshipDescription()
        routineCards.name = "cards"
        routineCards.destinationEntity = cardEntity
        routineCards.isOptional = true
        routineCards.deleteRule = .cascadeDeleteRule
        routineCards.minCount = 0
        routineCards.maxCount = 0 // to-many
        
        let cardRoutine = NSRelationshipDescription()
        cardRoutine.name = "routine"
        cardRoutine.destinationEntity = routineEntity
        cardRoutine.isOptional = true
        cardRoutine.deleteRule = .nullifyDeleteRule
        cardRoutine.minCount = 0
        cardRoutine.maxCount = 1 // to-one
        
        routineCards.inverseRelationship = cardRoutine
        cardRoutine.inverseRelationship = routineCards
        
        routineEntity.properties.append(routineCards)
        cardEntity.properties.append(cardRoutine)
        let cardTodos = NSRelationshipDescription()
        cardTodos.name = "todos"
        cardTodos.destinationEntity = todoEntity
        cardTodos.isOptional = true
        cardTodos.deleteRule = .cascadeDeleteRule
        cardTodos.minCount = 0
        cardTodos.maxCount = 0 // to-many
        
        let todoCard = NSRelationshipDescription()
        todoCard.name = "card"
        todoCard.destinationEntity = cardEntity
        todoCard.isOptional = true
        todoCard.deleteRule = .nullifyDeleteRule
        todoCard.minCount = 0
        todoCard.maxCount = 1 // to-one
        
        cardTodos.inverseRelationship = todoCard
        todoCard.inverseRelationship = cardTodos
        
        cardEntity.properties.append(cardTodos)
        todoEntity.properties.append(todoCard)
        
        model.entities = [routineEntity, cardEntity, todoEntity, settingsEntity]
        
        return model
    }
}
