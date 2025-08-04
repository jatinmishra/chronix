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
                    termsOfService: URL(string: "http://swagger.io/terms/"),
                    contact: ContactObject(
                        email: "apiteam@swagger.io"
                    ),
                    license: LicenseObject(
                        name: "Apache 2.0",
                        url: URL(string: "http://www.apache.org/licenses/LICENSE-2.0.html")
                    ),
                    version: Version(1, 0, 17)
                ),
                externalDocs: ExternalDocumentationObject(
                    description: "Find out more about Swagger",
                    url: URL(string: "http://swagger.io")!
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
