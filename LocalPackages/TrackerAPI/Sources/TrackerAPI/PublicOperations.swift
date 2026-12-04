// PublicOperations.swift
// Christmas Tracker
// Copyright © 2026 BMAlberta. All rights reserved.
//
// The five operations that require no bearer token and no 401-refresh attempt
// (getHealth was added with contract rev 51; the app never calls it).
// Derived from the spec: operations with security: [] override the global bearerAuth requirement.
// Pinned by SpecConformanceTests.publicOperationIDsMatchSpec().

public let publicOperationIDs: Set<String> = [
    "checkAppVersion",
    "register",
    "login",
    "refreshToken",
    "getHealth"
]
