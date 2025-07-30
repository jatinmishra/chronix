//
//  UserToken.swift
//  vapor-be
//
//  Created by Jatin on 30/07/25.
//

import Vapor
@preconcurrency import JWT

struct UserToken: Content, JWTPayload, Authenticatable {
    var exp: ExpirationClaim
    var sub: SubjectClaim // User's ID

    func verify(using signer: JWTKit.JWTSigner) throws {
        // Use the correct method to verify the expiration claim
        try self.exp.verifyNotExpired()
    }
}
