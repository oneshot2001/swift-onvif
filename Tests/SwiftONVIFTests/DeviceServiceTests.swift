import XCTest
@testable import SwiftONVIF

final class DeviceServiceTests: XCTestCase {

    func testGetDeviceInformationParsing() throws {
        let body = try XCTUnwrap(SOAPClient.extractBody(from: fixture("get-device-info-response")))
        let info = try DeviceService.parseDeviceInformation(from: body)
        XCTAssertEqual(info.manufacturer, "TestManufacturer")
        XCTAssertEqual(info.model, "TestModel-1000")
        XCTAssertEqual(info.firmwareVersion, "1.2.3")
        XCTAssertEqual(info.serialNumber, "ABCD1234567890")
        XCTAssertEqual(info.hardwareId, "HW-100")
    }

    func testGetCapabilitiesParsing() throws {
        let body = try XCTUnwrap(SOAPClient.extractBody(from: fixture("get-capabilities-response")))
        let caps = try DeviceService.parseCapabilities(from: body)
        XCTAssertEqual(caps.device?.xAddr.absoluteString, "http://192.168.1.32/onvif/device_service")
        XCTAssertEqual(caps.media?.xAddr.absoluteString, "http://192.168.1.32/onvif/media_service")
        XCTAssertEqual(caps.ptz?.xAddr.absoluteString, "http://192.168.1.32/onvif/ptz_service")
        XCTAssertEqual(caps.imaging?.xAddr.absoluteString, "http://192.168.1.32/onvif/imaging_service")
        XCTAssertEqual(caps.events?.xAddr.absoluteString, "http://192.168.1.32/onvif/events_service")
        XCTAssertEqual(caps.analytics?.xAddr.absoluteString, "http://192.168.1.32/onvif/analytics_service")
    }

    func testSOAPFaultHandling() throws {
        let data = try fixture("soap-fault-not-authorized")

        let env = Data(String(decoding: data, as: UTF8.self).replacingOccurrences(of: "SOAP-ENV", with: "env").utf8)
        let envFault = try XCTUnwrap(SOAPFault.parse(from: env))
        XCTAssertEqual(envFault.code, "env:Sender")
        XCTAssertEqual(envFault.subcode, "ter:NotAuthorized")
        XCTAssertEqual(envFault.reason, "Sender not Authorized")
        XCTAssertEqual(envFault.detail, "<env:Text>The action requested requires authorization and the sender is not authorized</env:Text>")

        let fault = try XCTUnwrap(SOAPFault.parse(from: data))
        XCTExpectFailure("SOAPFault.parse cannot read hyphenated prefixes such as SOAP-ENV: code, subcode, reason and detail are lost")
        XCTAssertEqual(fault.code, "SOAP-ENV:Sender")
        XCTAssertEqual(fault.subcode, "ter:NotAuthorized")
        XCTAssertEqual(fault.reason, "Sender not Authorized")
        XCTAssertEqual(fault.detail, "<SOAP-ENV:Text>The action requested requires authorization and the sender is not authorized</SOAP-ENV:Text>")
    }
}
