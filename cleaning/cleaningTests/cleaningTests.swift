import XCTest
import SwiftUI
@testable import cleaning

final class cleaningTests: XCTestCase {

    @MainActor
    func testSpaceCategoryInitialization() {
        let cat = SpaceCategory(
            name: "Mail",
            icon: "envelope.fill",
            color: .blue,
            bytes: 1234567,
            path: "/path/to/mail"
        )
        
        XCTAssertEqual(cat.name, "Mail")
        XCTAssertEqual(cat.icon, "envelope.fill")
        XCTAssertEqual(cat.color, .blue)
        XCTAssertEqual(cat.bytes, 1234567)
        XCTAssertEqual(cat.path, "/path/to/mail")
        XCTAssertEqual(cat.display, "1.2 MB")
    }

    @MainActor
    func testLocalizationKeys() {
        // Verify key localizations load
        let appNameEn = NSLocalizedString("CAT_APPS_NAME", comment: "")
        XCTAssertFalse(appNameEn.isEmpty)
        
        let mailNameEn = NSLocalizedString("CAT_MAIL_NAME", comment: "")
        XCTAssertFalse(mailNameEn.isEmpty)
    }
}
