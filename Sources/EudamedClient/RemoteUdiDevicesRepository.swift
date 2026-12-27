//
// This File belongs to EudamedPublicSwift
// Copyright © 2026 Thomas Kausch.
// All Rights Reserved.

import EudamedRest
import Foundation
import Logging

private let logger = Logger(label: "EudamedDataModel.udi")

public protocol UdiDevicesRepository: Sendable {
    func search(query: UdiDevicesQuery) async throws -> [UdiDevice]
    func device(primaryDi: String) async throws -> UdiDevice?
}

public struct UdiDevicesQuery: Sendable {
    public var primaryDi: String?
    public var basicUdi: String?
    public var tradeName: String?
    public var deviceName: String?
    public var deviceModel: String?
    public var reference: String?
    public var nomenclatureCode: String?
    public var riskClassId: Double?
    public var applicableLegislationId: Double?
    public var placedOnTheMarketId: Double?
    public var mfSrn: String?
    public var specialDeviceTypeId: Double?
    public var medicalPurpose: String?

    public init(
        primaryDi: String? = nil,
        basicUdi: String? = nil,
        tradeName: String? = nil,
        deviceName: String? = nil,
        deviceModel: String? = nil,
        reference: String? = nil,
        nomenclatureCode: String? = nil,
        riskClassId: Double? = nil,
        applicableLegislationId: Double? = nil,
        placedOnTheMarketId: Double? = nil,
        mfSrn: String? = nil,
        specialDeviceTypeId: Double? = nil,
        medicalPurpose: String? = nil
    ) {
        self.primaryDi = primaryDi
        self.basicUdi = basicUdi
        self.tradeName = tradeName
        self.deviceName = deviceName
        self.deviceModel = deviceModel
        self.reference = reference
        self.nomenclatureCode = nomenclatureCode
        self.riskClassId = riskClassId
        self.applicableLegislationId = applicableLegislationId
        self.placedOnTheMarketId = placedOnTheMarketId
        self.mfSrn = mfSrn
        self.specialDeviceTypeId = specialDeviceTypeId
        self.medicalPurpose = medicalPurpose
    }
}

public struct RemoteUdiDevicesRepository: UdiDevicesRepository {

    private let client: any APIProtocol

    public init(client: any APIProtocol) {
        self.client = client
    }

    /// Creates a repository backed by a live client.
    ///
    /// - Parameter server: The server to connect to. Defaults to ``EudamedServer/default`` (local services).
    public init(server: EudamedServer = .default) throws {
        self.client = try Client(server: server)
    }

    /// Creates a repository backed by a live client at the given base URL.
    public init(baseURL: URL) {
        self.client = Client(baseURL: baseURL)
    }

    public func search(query: UdiDevicesQuery = UdiDevicesQuery()) async throws -> [UdiDevice] {
        // The REST API ignores the NOMENCLATURE_CODE query parameter, so it is
        // omitted from the request and applied as a client-side filter below.
        var input = Operations.getUdi.Input(
            query: .init(
                PRIMARY_DI: query.primaryDi,
                BASIC_UDI: query.basicUdi,
                TRADE_NAME: query.tradeName,
                DEVICE_NAME: query.deviceName,
                DEVICE_MODEL: query.deviceModel,
                REFERENCE: query.reference,
                NOMENCLATURE_CODE: nil,
                RISK_CLASS_ID: query.riskClassId,
                APPLICABLE_LEGISLATION_ID: query.applicableLegislationId,
                PLACED_ON_THE_MARKET_ID: query.placedOnTheMarketId,
                MF_SRN: query.mfSrn,
                SPECIAL_DEVICE_TYPE_ID: query.specialDeviceTypeId,
                MEDICAL_PURPOSE: query.medicalPurpose
            )
        )
        var result = [UdiDevice]()
        var page = 1
        while true {
            let body = try await client.getUdi(input).ok.body.json
            var pageDevices: [UdiDevice] = []
            for raw in body.value ?? [] {
                if let device = await UdiDevice(raw) {
                    pageDevices.append(device)
                }
            }
            pageDevices.forEach { logger.debug("\($0.debugLog())") }
            result += pageDevices
            logger.info("getUdi: page \(page) — \(pageDevices.count) devices, \(result.count) total")
            guard let cursor = body.nextLink.flatMap({ Self.extractAfterCursor(from: $0) }) else { break }
            logger.info("getUdi: following nextLink to page \(page + 1) (cursor: \(cursor))")
            input.query._dollar_after = cursor
            page += 1
        }
        if let nomenclatureCode = query.nomenclatureCode {
            result = result.filter { $0.nomenclatureCode == nomenclatureCode }
        }
        return result.sorted { $0.primaryDi < $1.primaryDi }
    }

    public func device(primaryDi: String) async throws -> UdiDevice? {
        try await search(query: UdiDevicesQuery(primaryDi: primaryDi)).first
    }

    private static func extractAfterCursor(from nextLink: String) -> String? {
        URLComponents(string: nextLink)?.queryItems?.first(where: { $0.name == "$after" })?.value
    }
}
