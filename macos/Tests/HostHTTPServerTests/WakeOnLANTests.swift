import Foundation
import XCTest
@testable import TailRemote

final class WakeOnLANTests: XCTestCase {
    func testMagicPacketExact102ByteFormat() {
        let mac = "aa:bb:cc:11:22:33"
        let packet = WakeOnLAN.magicPacket(mac: mac)
        XCTAssertNotNil(packet)
        guard let packet else { return }

        XCTAssertEqual(packet.count, 102)
        // First 6 bytes must be 0xFF
        XCTAssertEqual(Array(packet[0..<6]), [0xFF, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF])

        let expectedMAC: [UInt8] = [0xAA, 0xBB, 0xCC, 0x11, 0x22, 0x33]
        for repetition in 0..<16 {
            let start = 6 + repetition * 6
            XCTAssertEqual(Array(packet[start..<(start + 6)]), expectedMAC, "Mismatch at repetition \(repetition)")
        }
    }

    func testMACParsingAndStrictValidation() {
        XCTAssertEqual(WakeOnLAN.normalizeMAC("00:11:22:aa:bb:cc"), "00:11:22:AA:BB:CC")
        XCTAssertEqual(WakeOnLAN.parseMAC("DE:AD:BE:EF:01:23"), [0xDE, 0xAD, 0xBE, 0xEF, 0x01, 0x23])

        // Reject non-colon separators, wrong length, invalid hex, all-zero, broadcast
        XCTAssertNil(WakeOnLAN.parseMAC("AA-BB-CC-DD-EE-FF"))
        XCTAssertNil(WakeOnLAN.parseMAC("AABBCCDDEEFF"))
        XCTAssertNil(WakeOnLAN.parseMAC("AA:BB:CC:DD:EE"))
        XCTAssertNil(WakeOnLAN.parseMAC("AA:BB:CC:DD:EE:FF:00"))
        XCTAssertNil(WakeOnLAN.parseMAC("GG:11:22:33:44:55"))
        XCTAssertNil(WakeOnLAN.parseMAC("00:00:00:00:00:00"))
        XCTAssertNil(WakeOnLAN.parseMAC("FF:FF:FF:FF:FF:FF"))
        XCTAssertNil(WakeOnLAN.parseMAC("ff:ff:ff:ff:ff:ff"))
        XCTAssertNil(WakeOnLAN.parseMAC(" AA:BB:CC:DD:EE:FF"))
        XCTAssertNil(WakeOnLAN.magicPacket(mac: "invalid"))
    }

    func testSubnetComputationAndMatching() {
        let ip = WakeOnLAN.parseIPv4("192.168.1.42")!
        let mask24 = WakeOnLAN.parseIPv4("255.255.255.0")!
        let sub24 = WakeOnLAN.computeSubnet(ip: ip, mask: mask24)
        XCTAssertNotNil(sub24)
        XCTAssertEqual(sub24?.cidr, "192.168.1.0/24")
        XCTAssertEqual(WakeOnLAN.formatIPv4(sub24!.broadcast), "192.168.1.255")

        let ip25 = WakeOnLAN.parseIPv4("10.0.4.130")!
        let mask25 = WakeOnLAN.parseIPv4("255.255.255.128")!
        let sub25 = WakeOnLAN.computeSubnet(ip: ip25, mask: mask25)
        XCTAssertEqual(sub25?.cidr, "10.0.4.128/25")
        XCTAssertEqual(WakeOnLAN.formatIPv4(sub25!.broadcast), "10.0.4.255")

        // Invalid masks: /32, /31, /0, non-contiguous
        XCTAssertNil(WakeOnLAN.computeSubnet(ip: ip, mask: 0xFFFFFFFF))
        XCTAssertNil(WakeOnLAN.computeSubnet(ip: ip, mask: 0xFFFFFFFE))
        XCTAssertNil(WakeOnLAN.computeSubnet(ip: ip, mask: 0x00000000))
        XCTAssertNil(WakeOnLAN.computeSubnet(ip: ip, mask: 0xFF00FF00))

        XCTAssertTrue(WakeOnLAN.ipInSubnet("192.168.1.99", cidr: "192.168.1.0/24"))
        XCTAssertFalse(WakeOnLAN.ipInSubnet("192.168.2.99", cidr: "192.168.1.0/24"))
        XCTAssertTrue(WakeOnLAN.subnetsMatch("192.168.1.0/24", "192.168.1.50/24"))
        XCTAssertFalse(WakeOnLAN.subnetsMatch("192.168.1.0/24", "192.168.1.0/16"))

        XCTAssertTrue(WakeOnLAN.isValidBroadcastIPv4("192.168.1.255"))
        XCTAssertTrue(WakeOnLAN.isValidBroadcastIPv4("255.255.255.255"))
        XCTAssertFalse(WakeOnLAN.isValidBroadcastIPv4("127.0.0.1"))
        XCTAssertFalse(WakeOnLAN.isValidBroadcastIPv4("0.0.0.0"))
        XCTAssertFalse(WakeOnLAN.isValidBroadcastIPv4("not-an-ip"))
    }

    func testWakeRoutingLocalAndSubnetMismatch() async throws {
        let homeLAN = LANInterface(name: "en0", mac: "AA:11:22:33:44:55", ip: "192.168.1.10", broadcast: "192.168.1.255", subnet: "192.168.1.0/24")
        let remoteLAN = LANInterface(name: "en0", mac: "BB:11:22:33:44:55", ip: "10.99.0.5", broadcast: "10.99.0.255", subnet: "10.99.0.0/24")

        var sentLocal: (String, String?)?
        let localRes = try await WakeOnLAN.wake(
            mac: "12:34:56:78:9a:bc",
            broadcast: "192.168.1.255",
            subnet: "192.168.1.0/24",
            localDeviceName: "MacBook Pro",
            localLANs: [homeLAN],
            localSender: { mac, bcast in sentLocal = (mac, bcast) }
        )
        XCTAssertEqual(localRes, WakeResult(mac: "12:34:56:78:9A:BC", via: "MacBook Pro"))
        XCTAssertEqual(sentLocal?.0, "12:34:56:78:9A:BC")
        XCTAssertEqual(sentLocal?.1, "192.168.1.255")

        do {
            _ = try await WakeOnLAN.wake(
                mac: "12:34:56:78:9a:bc",
                broadcast: "192.168.1.255",
                subnet: "192.168.1.0/24",
                localDeviceName: "MacBook Pro",
                localLANs: [remoteLAN],
                localSender: { _, _ in XCTFail("Should not send locally on mismatched subnet") }
            )
            XCTFail("Expected local network unavailable error")
        } catch let err as PlatformError {
            XCTAssertEqual(err.status, 409)
        }
    }

    @MainActor
    func testWakeEndpointRejectsInvalidInput() async {
        let host = HostController()
        let badMacReq = HostRequest(
            method: "POST",
            path: "/api/wake",
            body: Data("{\"mac\":\"AA-BB-CC-DD-EE-01\"}".utf8),
            local: true,
            direct: false,
            directToken: nil,
            clientIP: nil,
            hostHeader: "127.0.0.1:17581"
        )
        let badMacResp = await host.handle(badMacReq)
        XCTAssertEqual(badMacResp.status, 400)

        let badBcastReq = HostRequest(
            method: "POST",
            path: "/api/wake",
            body: Data("{\"mac\":\"AA:BB:CC:DD:EE:01\",\"broadcast\":\"127.0.0.1\"}".utf8),
            local: true,
            direct: false,
            directToken: nil,
            clientIP: nil,
            hostHeader: "127.0.0.1:17581"
        )
        let badBcastResp = await host.handle(badBcastReq)
        XCTAssertEqual(badBcastResp.status, 400)

        // Arbitrary public/unicast IP must be rejected with 400 (no arbitrary UDP send)
        let publicIPReq = HostRequest(
            method: "POST",
            path: "/api/wake",
            body: Data("{\"mac\":\"AA:BB:CC:DD:EE:01\",\"broadcast\":\"8.8.8.8\"}".utf8),
            local: true,
            direct: false,
            directToken: nil,
            clientIP: nil,
            hostHeader: "127.0.0.1:17581"
        )
        let publicIPResp = await host.handle(publicIPReq)
        XCTAssertEqual(publicIPResp.status, 400)
    }

    func testAllowedLocalBroadcastRejectsUnicastAndForeignBroadcasts() {
        let localLAN = [
            LANInterface(name: "en0", mac: "AA:11:22:33:44:55", ip: "192.168.1.10", broadcast: "192.168.1.255", subnet: "192.168.1.0/24")
        ]
        XCTAssertTrue(WakeOnLAN.isAllowedLocalBroadcast("192.168.1.255", localLANs: localLAN))
        XCTAssertTrue(WakeOnLAN.isAllowedLocalBroadcast("255.255.255.255", localLANs: localLAN))
        XCTAssertFalse(WakeOnLAN.isAllowedLocalBroadcast("8.8.8.8", localLANs: localLAN))
        XCTAssertFalse(WakeOnLAN.isAllowedLocalBroadcast("192.168.1.42", localLANs: localLAN))
        XCTAssertFalse(WakeOnLAN.isAllowedLocalBroadcast("10.0.0.255", localLANs: localLAN))
    }

    func testMultiHomedSecondaryMACAndInterfaceSelection() async throws {
        let primaryIface = LANInterface(name: "en0", mac: "11:22:33:44:55:01", ip: "10.0.0.10", broadcast: "10.0.0.255", subnet: "10.0.0.0/24")
        let secondaryIface = LANInterface(name: "en1", mac: "11:22:33:44:55:02", ip: "192.168.2.10", broadcast: "192.168.2.255", subnet: "192.168.2.0/24")
        let cached = CachedPeerWOL(
            id: "node-multi",
            name: "Workstation",
            dns: "workstation.local",
            deviceType: "desktop",
            mac: primaryIface.mac,
            ip: primaryIface.ip,
            broadcast: primaryIface.broadcast,
            subnet: primaryIface.subnet,
            lan: [primaryIface, secondaryIface]
        )

        // Explicit secondary MAC must resolve to secondary interface, not primary
        let resolvedExplicit = WakeOnLAN.resolveInterfaces(for: "11:22:33:44:55:02", cached: cached)
        XCTAssertEqual(resolvedExplicit, [secondaryIface])

        // Peer name resolves all cached interfaces and wakes via the reachable secondary LAN
        let resolvedByName = WakeOnLAN.resolveInterfaces(for: "Workstation", cached: cached)
        XCTAssertEqual(resolvedByName.count, 2)

        let localOnSecondary = [
            LANInterface(name: "en0", mac: "AA:BB:CC:DD:EE:01", ip: "192.168.2.50", broadcast: "192.168.2.255", subnet: "192.168.2.0/24")
        ]
        var sentMAC: String?
        var sentBcast: String?
        let res = try await WakeOnLAN.wakeInterfaces(
            resolvedByName,
            localDeviceName: "Laptop",
            localLANs: localOnSecondary,
            localSender: { mac, bcast in sentMAC = mac; sentBcast = bcast }
        )
        XCTAssertEqual(res, WakeResult(mac: secondaryIface.mac, via: "Laptop"))
        XCTAssertEqual(sentMAC, secondaryIface.mac)
        XCTAssertEqual(sentBcast, secondaryIface.broadcast)
    }
}
