//
//  LoggingMiddleware.swift
//  vapor-be
//
//  Created by Jatin on 07/08/25.
//

import Vapor

/// A custom middleware that logs detailed information about every incoming request and its response.
struct LoggingMiddleware: AsyncMiddleware {
    func respond(to request: Request, chainingTo next: AsyncResponder) async throws -> Response {
        // --- Log Request Details ---
        let startTime = Date()
        
        // Create a unique ID for this request to correlate request/response logs.
        let requestID = UUID().uuidString.prefix(8)
        
        var log = "\n--- Request [\(requestID)] ---\n"
        log += "Timestamp: \(startTime.description)\n"
        log += "Method: \(request.method.string)\n"
        log += "URL: \(request.url.string)\n"
        log += "Client IP: \(request.remoteAddress?.ipAddress ?? "N/A")\n"
        
        // Log all headers
        log += "Headers:\n"
        for (name, value) in request.headers {
            log += "  \(name): \(value)\n"
        }
        
        // Safely log the request body if it exists
        if let body = request.body.string, !body.isEmpty {
            log += "Body: \(body)\n"
        } else {
            log += "Body: [Empty]\n"
        }
        
        request.logger.info(.init(stringLiteral: log))
        
        // --- Process the request and get the response ---
        let response = try await next.respond(to: request)
        
        // --- Log Response Details ---
        let duration = Date().timeIntervalSince(startTime)
        
        var responseLog = "\n--- Response [\(requestID)] ---\n"
        responseLog += "Status: \(response.status.code) \(response.status.reasonPhrase)\n"
        responseLog += "Duration: \(String(format: "%.3f", duration))s\n"
        
        request.logger.info(.init(stringLiteral: responseLog))
        
        return response
    }
}
