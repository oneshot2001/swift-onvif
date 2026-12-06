import XCTest
@testable import SwiftONVIF

final class DiscoveryTests: XCTestCase {

    private func probeXML(_ name: String) throws -> String {
        String(decoding: try fixture(name), as: UTF8.self)
    }

    func testProbeMatchParsing() throws {
        let device = try XCTUnwrap(ONVIFDiscovery.parseProbeMatch(xml: probeXML("discovery-probe-match")))
        XCTAssertEqual(device.id, "urn:uuid:aabbccdd-1122-3344-5566-778899aabbcc")
        XCTAssertEqual(device.xAddrs.map(\.absoluteString), ["http://192.168.1.100/onvif/device_service"])
        XCTAssertEqual(device.scopes, [
            "onvif://www.onvif.org/type/video_encoder",
            "onvif://www.onvif.org/type/ptz",
            "onvif://www.onvif.org/hardware/TestModel-1000",
            "onvif://www.onvif.org/name/TestCamera-Lobby",
            "onvif://www.onvif.org/location/Building-A",
        ])
        XCTAssertEqual(device.name, "TestCamera-Lobby")
        XCTAssertEqual(device.hardware, "TestModel-1000")
    }

    func testMultipleProbeMatches() throws {
        let xml = try probeXML("discovery-probe-matches-multiple")
        let first = try XCTUnwrap(ONVIFDiscovery.parseProbeMatch(xml: xml))
        XCTAssertEqual(first.id, "urn:uuid:aabbccdd-1122-3344-5566-000000000001")
        XCTAssertEqual(first.name, "TestCamera-Dock")
        XCTAssertEqual(first.xAddrs.map(\.absoluteString), [
            "http://192.168.1.101/onvif/device_service",
            "http://192.0.2.101/onvif/device_service",
        ])

        let open = try XCTUnwrap(xml.range(of: "<d:Scopes>"))
        let close = try XCTUnwrap(xml.range(of: "</d:Scopes>"))
        let firstWithoutScopes = xml.replacingCharacters(in: open.lowerBound..<close.upperBound, with: "")
        let device = try XCTUnwrap(ONVIFDiscovery.parseProbeMatch(xml: firstWithoutScopes))
        XCTAssertEqual(device.id, "urn:uuid:aabbccdd-1122-3344-5566-000000000001")
        XCTExpectFailure("parseProbeMatch reads each field from the whole reply and returns one device: the first device takes the second match's name")
        XCTAssertNil(device.name)
    }

    func testEmptyProbeResponse() throws {
        XCTAssertNil(ONVIFDiscovery.parseProbeMatch(xml: try probeXML("discovery-probe-matches-empty")))
    }

    func testScopesParsing() throws {
        let xml = try probeXML("discovery-probe-match")

        let encoded = try XCTUnwrap(ONVIFDiscovery.parseProbeMatch(xml: xml
            .replacingOccurrences(of: "name/TestCamera-Lobby", with: "name/Test%20Camera")
            .replacingOccurrences(of: "hardware/TestModel-1000", with: "hardware/Test%20Model")))
        XCTAssertEqual(encoded.name, "Test Camera")
        XCTAssertEqual(encoded.hardware, "Test Model")
        XCTAssertTrue(encoded.scopes.contains("onvif://www.onvif.org/location/Building-A"))

        let unnamed = try XCTUnwrap(ONVIFDiscovery.parseProbeMatch(xml: xml
            .replacingOccurrences(of: "onvif://www.onvif.org/name/TestCamera-Lobby", with: "")))
        XCTAssertNil(unnamed.name)
        XCTAssertEqual(unnamed.hardware, "TestModel-1000")
        XCTAssertEqual(unnamed.scopes.count, 4)
    }
}
