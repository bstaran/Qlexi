import Carbon
@testable import QLexi
import XCTest

@MainActor
final class TransientEscapeHotkeyRegistryTests: XCTestCase {
    func testRegisterUsesUnmodifiedEscapeAndRoutesItsAction() throws {
        let registrar = FakeTransientHotkeyRegistrar()
        let registry = TransientEscapeHotkeyRegistry(
            registrar: registrar,
            hotkeySignature: OSType(0x454C5148),
            startingID: 1_000
        )
        var actionCount = 0

        let token = try XCTUnwrap(registry.register {
            actionCount += 1
        })

        let request = try XCTUnwrap(registrar.requests.first)
        XCTAssertEqual(request.keyCode, UInt32(kVK_Escape))
        XCTAssertEqual(request.modifiers, 0)
        XCTAssertEqual(request.id, token.id)

        registry.action(for: token.id)?()

        XCTAssertEqual(actionCount, 1)
    }

    func testReplacingRegistrationInvalidatesOldIdentityAndUnregistersOnce() throws {
        let registrar = FakeTransientHotkeyRegistrar()
        let registry = TransientEscapeHotkeyRegistry(
            registrar: registrar,
            hotkeySignature: OSType(0x454C5148),
            startingID: 1_000
        )
        var firstActionCount = 0
        var secondActionCount = 0

        let firstToken = try XCTUnwrap(registry.register {
            firstActionCount += 1
        })
        let secondToken = try XCTUnwrap(registry.register {
            secondActionCount += 1
        })

        XCTAssertNotEqual(firstToken, secondToken)
        XCTAssertEqual(registrar.unregisterCount, 1)
        XCTAssertNil(registry.action(for: firstToken.id))

        registry.action(for: secondToken.id)?()
        XCTAssertEqual(firstActionCount, 0)
        XCTAssertEqual(secondActionCount, 1)

        registry.unregister(firstToken)
        XCTAssertEqual(registrar.unregisterCount, 1)

        registry.unregister(secondToken)
        registry.unregister(secondToken)
        XCTAssertEqual(registrar.unregisterCount, 2)
        XCTAssertNil(registry.action(for: secondToken.id))
    }

    func testFailedRegistrationLeavesNoRoutableAction() {
        let registrar = FakeTransientHotkeyRegistrar()
        registrar.shouldSucceed = false
        let registry = TransientEscapeHotkeyRegistry(
            registrar: registrar,
            hotkeySignature: OSType(0x454C5148),
            startingID: 1_000
        )
        var actionCount = 0

        let token = registry.register {
            actionCount += 1
        }

        XCTAssertNil(token)
        XCTAssertEqual(registrar.requests.count, 1)
        XCTAssertNil(registry.action(for: 1_000))
        XCTAssertEqual(actionCount, 0)
        XCTAssertEqual(registrar.unregisterCount, 0)
    }
}

@MainActor
private final class FakeTransientHotkeyRegistrar: TransientHotkeyRegistering {
    struct Request {
        let keyCode: UInt32
        let modifiers: UInt32
        let id: UInt32
    }

    var shouldSucceed = true
    private(set) var requests: [Request] = []
    private(set) var unregisterCount = 0

    func register(
        keyCode: UInt32,
        modifiers: UInt32,
        hotkeyID: EventHotKeyID
    ) -> TransientHotkeyRegistrationHandle? {
        requests.append(
            Request(
                keyCode: keyCode,
                modifiers: modifiers,
                id: hotkeyID.id
            )
        )
        guard shouldSucceed else { return nil }

        return TransientHotkeyRegistrationHandle { [weak self] in
            self?.unregisterCount += 1
        }
    }
}
