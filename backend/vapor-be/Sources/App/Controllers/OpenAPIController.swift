//
//  OpenAPIController.swift
//  vapor-be
//
//  Created by Jatin on 04/08/25.
//

import Foundation
import Vapor
import VaporToOpenAPI

struct OpenAPIController: RouteCollection {
    
    // MARK: Internal
    
    func boot(routes: RoutesBuilder) throws {
        
        // Generate an OpenAPI documentation JSON
        routes.get("swagger", "swagger.json") { req in
            req.application.routes.openAPI(
                info: InfoObject(
                    title: "Chronix API",
                    description: "The API for the Chronix Event Management App. This provides endpoints for managing users, events, and guests.",
                    version: Version(1, 1, 0)
                )
            )
        }
        .excludeFromOpenAPI()
        
        // Generate a Stoplight page with the OpenAPI documentation
        routes.stoplightDocumentation(
            "stoplight",
            openAPIPath: "/swagger/swagger.json"
        )
    }
}
