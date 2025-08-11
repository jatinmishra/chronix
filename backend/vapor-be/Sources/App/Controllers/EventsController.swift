//
//  EventsController.swift
//  vapor-be
//
//  Created by Jatin on 30/07/25.
//

import Vapor
import Fluent
import VaporToOpenAPI

struct EventsController: RouteCollection {
    func boot(routes: RoutesBuilder) throws {
        let events = routes.grouped("api", "events")
        let tokenProtected = events.grouped(UserToken.authenticator(), UserToken.guardMiddleware(), UserLoader())
        
        tokenProtected.post(use: create)
            .openAPI(
                summary: "Create a new event",
                body: .type(EventDTO.self),
                contentType: .application(.json),
                response: .type(EventDTO.self),
                responseContentType: .application(.json),
                auth: .bearer()
            )
        tokenProtected.get(use: getAllForUser)
            .openAPI(
                summary: "Get all events for the current user",
                contentType: .application(.json),
                response: .type([EventDTO].self),
                responseContentType: .application(.json),
                auth: .bearer()
            )
        tokenProtected.group(":eventID") { event in
            event.get(use: get)
                .openAPI(
                    summary: "Get a single event by ID",
                    contentType: .application(.json),
                    response: .type(EventDTO.self),
                    responseContentType: .application(.json),
                    auth: .bearer()
                )
            event.put(use: update)
                .openAPI(
                    summary: "Update an event",
                    body: .type(EventDTO.self),
                    contentType: .application(.json),
                    response: .type(EventDTO.self),
                    responseContentType: .application(.json),
                    auth: .bearer()
                )
            event.delete(use: delete)
                .openAPI(
                    summary: "Delete an event",
                    contentType: .application(.json),
                    responseContentType: .application(.json),
                    auth: .bearer()
                )
            event.get("guests", use: getGuestsForEvent)
            event.post("guests", ":guestID", use: addGuest)
            event.delete("guests", ":guestID", use: removeGuest)
        }
    }
    
    struct EventDTO: Content {
        var id: UUID?
        var name: String
        var startDateTime: Date
        var endDateTime: Date
        var notes: String?
        var guestIDs: [UUID]?
        var guests: [Guest]?
    }
    
    // In Sources/App/Controllers/EventsController.swift
    func create(req: Request) async throws -> EventDTO {
        let user = try req.auth.require(User.self)
        let createData = try req.content.decode(EventDTO.self)
        
        // Ensure the end time is after the start time.
        guard createData.endDateTime > createData.startDateTime else {
            throw Abort(.badRequest, reason: "Event end time must be after the start time.")
        }
        
        let event = Event(
            name: createData.name,
            startDateTime: createData.startDateTime,
            endDateTime: createData.endDateTime,
            notes: createData.notes,
            userID: try user.requireID()
        )
        
        try await event.save(on: req.db)
        
        // If guestIDs were provided, find and attach them
        if let guestIDs = createData.guestIDs, !guestIDs.isEmpty {
            let guests = try await Guest.query(on: req.db).filter(\.$id ~~ guestIDs).all()
            try await event.$guests.attach(guests, on: req.db)
        }
        
        // To include the guests in the response, we load them
        try await event.$guests.load(on: req.db)
        
        return EventDTO(
            id: event.id,
            name: event.name,
            startDateTime: event.startDateTime,
            endDateTime: event.endDateTime,
            notes: event.notes,
            guests: event.guests // Return the full guest objects
        )
    }
    
    func getAllForUser(req: Request) async throws -> [EventDTO] {
        let user = try req.auth.require(User.self)
        // Eager load the events to get them in one query
        let events = try await Event.query(on: req.db)
            .filter(\.$user.$id == user.id ?? UUID())
            .all()
        
        // Use an event loop to fetch all guest relationships concurrently
        var eventDTOs: [EventDTO] = []
        for event in events {
            try await event.$guests.load(on: req.db)
            let guests = try event.guests.map { guest in
                return Guest(id: try guest.requireID(), name: guest.name, phone: guest.phone, email: guest.email, notes: guest.notes)
            }
            let dto = EventDTO(
                id: try event.requireID(),
                name: event.name,
                startDateTime: event.startDateTime,
                endDateTime: event.endDateTime,
                notes: event.notes,
                guests: guests
            )
            eventDTOs.append(dto)
        }
        
        return eventDTOs
    }
    
    func get(req: Request) async throws -> EventDTO {
        let event = try await findEvent(req)
        try await event.$guests.load(on: req.db)
        return EventDTO(id: event.id, name: event.name, startDateTime: event.startDateTime, endDateTime: event.endDateTime, notes: event.notes, guests: event.guests)
    }
    
    func update(req: Request) async throws -> EventDTO {
        let user = try req.auth.require(User.self)
        let updateData = try req.content.decode(EventDTO.self)
        
        guard let eventID = req.parameters.get("eventID", as: UUID.self) else {
            throw Abort(.badRequest)
        }
        
        guard let event = try await Event.find(eventID, on: req.db) else {
            throw Abort(.notFound)
        }
        
        guard event.$user.id == user.id else {
            throw Abort(.forbidden)
        }
        
        // Ensure the end time is after the start time.
        guard event.endDateTime > event.startDateTime else {
            throw Abort(.badRequest, reason: "Event end time must be after the start time.")
        }
        
        event.name = updateData.name
        event.startDateTime = updateData.startDateTime
        event.endDateTime = updateData.endDateTime
        event.notes = updateData.notes
        
        if let guestIDs = updateData.guestIDs {
            // 1. Find the new set of guests from the database.
            let guestsToAttach = try await Guest.query(on: req.db).filter(\.$id ~~ guestIDs).all()
            
            // 2. Detach all current guests and then attach the new ones.
            try await event.$guests.detachAll(on: req.db)
            try await event.$guests.attach(guestsToAttach, on: req.db)
        }
        
        try await event.save(on: req.db)
        
        try await event.$guests.load(on: req.db)
        
        let guestDTOs = try event.guests.map { guest in
            return Guest(id: try guest.requireID(), name: guest.name,phone: guest.phone, email: guest.email, notes: guest.notes)
        }
        
        return EventDTO(
            id: event.id,
            name: event.name,
            startDateTime: event.startDateTime,
            endDateTime: event.endDateTime,
            notes: event.notes,
            guests: guestDTOs
        )
    }
    
    func delete(req: Request) async throws -> HTTPStatus {
        let event = try await findEvent(req)
        try await event.delete(on: req.db)
        return .noContent
    }
    
    func addGuest(req: Request) async throws -> HTTPStatus {
        let event = try await findEvent(req)
        guard let guestID = req.parameters.get("guestID", as: UUID.self),
              let guest = try await Guest.find(guestID, on: req.db) else {
            throw Abort(.notFound, reason: "Guest not found.")
        }
        try await event.$guests.attach(guest, on: req.db)
        return .created
    }
    
    func removeGuest(req: Request) async throws -> HTTPStatus {
        let event = try await findEvent(req)
        guard let guestID = req.parameters.get("guestID", as: UUID.self),
              let guest = try await Guest.find(guestID, on: req.db) else {
            throw Abort(.notFound, reason: "Guest not found.")
        }
        try await event.$guests.detach(guest, on: req.db)
        return .noContent
    }
    
    func getGuestsForEvent(req: Request) async throws -> [Guest] {
        let event = try await findEvent(req)
        try await event.$guests.load(on: req.db)
        return event.guests
    }
    
    // Helper to find an event and check ownership
    private func findEvent(_ req: Request) async throws -> Event {
        let user = try req.auth.require(User.self)
        guard let eventID = req.parameters.get("eventID", as: UUID.self) else {
            throw Abort(.badRequest, reason: "Invalid event ID.")
        }
        guard let event = try await Event.find(eventID, on: req.db) else {
            throw Abort(.notFound, reason: "Event not found.")
        }
        guard event.$user.id == user.id else {
            throw Abort(.forbidden, reason: "You do not have access to this event.")
        }
        return event
    }
}
