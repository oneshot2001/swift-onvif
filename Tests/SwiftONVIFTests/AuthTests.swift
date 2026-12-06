import XCTest
@testable import SwiftONVIF

final class AuthTests: XCTestCase {

    private let credential = ONVIFCredential(username: "admin", password: "password123")

    private func knownToken() -> WSSecurity.UsernameToken {
        WSSecurity.usernameToken(credential: credential, nonce: Data(0..<16), created: "2026-04-09T12:00:00Z")
    }

    func testUsernameTokenDigest() throws {
        let token = knownToken()
        XCTAssertEqual(token.username, "admin")
        XCTAssertEqual(token.nonce, "AAECAwQFBgcICQoLDA0ODw==")
        XCTAssertEqual(token.created, "2026-04-09T12:00:00Z")
        // python3 -c "import hashlib,base64; print(base64.b64encode(hashlib.sha1(bytes(range(16))+b'2026-04-09T12:00:00Z'+b'password123').digest()).decode())"
        XCTAssertEqual(token.passwordDigest, "EujmzP/1AOkPCR2u14wAVGMcgBg=")

        let live = WSSecurity.usernameToken(credential: credential)
        let replayed = WSSecurity.usernameToken(
            credential: credential,
            nonce: try XCTUnwrap(Data(base64Encoded: live.nonce)),
            created: live.created
        )
        XCTAssertEqual(live.passwordDigest, replayed.passwordDigest, "usernameToken(credential:) digest differs from the pinned seam")
    }

    func testNonceIsSixteenBytesAndDiffersBetweenTokens() throws {
        let first = WSSecurity.usernameToken(credential: credential)
        let second = WSSecurity.usernameToken(credential: credential)
        XCTAssertNotEqual(first.nonce, second.nonce)
        XCTAssertEqual(Data(base64Encoded: first.nonce)?.count, 16)
    }

    func testTimestampFormat() throws {
        let created = WSSecurity.usernameToken(credential: credential).created
        XCTAssertNotNil(created.range(of: #"^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}Z$"#, options: .regularExpression), created)
        XCTAssertNotNil(ISO8601DateFormatter().date(from: created), created)
    }

    func testSecurityXMLOutput() throws {
        let xml = knownToken().xmlElement
        XCTAssertTrue(XMLParser(data: Data(xml.utf8)).parse())
        XCTAssertEqual(xml, [
            #"<wsse:Security xmlns:wsse="http://docs.oasis-open.org/wss/2004/01/oasis-200401-wss-wssecurity-secext-1.0.xsd" "#,
            #"xmlns:wsu="http://docs.oasis-open.org/wss/2004/01/oasis-200401-wss-wssecurity-utility-1.0.xsd">"#,
            "<wsse:UsernameToken><wsse:Username>admin</wsse:Username>",
            ##"<wsse:Password Type="http://docs.oasis-open.org/wss/2004/01/oasis-200401-wss-username-token-profile-1.0#PasswordDigest">EujmzP/1AOkPCR2u14wAVGMcgBg=</wsse:Password>"##,
            ##"<wsse:Nonce EncodingType="http://docs.oasis-open.org/wss/2004/01/oasis-200401-wss-soap-message-security-1.0#Base64Binary">AAECAwQFBgcICQoLDA0ODw==</wsse:Nonce>"##,
            "<wsu:Created>2026-04-09T12:00:00Z</wsu:Created></wsse:UsernameToken></wsse:Security>",
        ].joined())
    }
}
