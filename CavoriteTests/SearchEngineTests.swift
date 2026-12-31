import SwiftData
import XCTest
@testable import Cavorite

@MainActor
final class SearchEngineTests: XCTestCase {
    func testXHouseFindsContactPlace() throws {
        let container = Persistence.previewContainer()
        let places = try container.mainContext.fetch(FetchDescriptor<Place>())
        let hits = SearchEngine.hits(places: places, query: "X House", origin: nil, radiusKm: nil)
        XCTAssertEqual(hits.count, 1)
        XCTAssertEqual(hits.first?.place.houseName, "X House")
        XCTAssertEqual(hits.first?.place.addendum, "A")
        XCTAssertTrue(hits.first?.place.contactNames.contains("X") == true)
        XCTAssertTrue(hits.first?.snippet.contains("Addendum A") == true)
    }

    func testPizzaInAmsterdamRequiresCity() throws {
        let container = Persistence.previewContainer()
        let places = try container.mainContext.fetch(FetchDescriptor<Place>())
        let hits = SearchEngine.hits(places: places, query: "Pizza in Amsterdam", origin: nil, radiusKm: nil)
        XCTAssertFalse(hits.isEmpty)
        XCTAssertTrue(hits.allSatisfy { $0.place.city == "Amsterdam" })
        XCTAssertTrue(hits.contains(where: { $0.place.houseName == "Pizzeria Noord" }))
    }

    func testParseCityQuery() {
        let parsed = SearchEngine.parse("Pizza in Amsterdam")
        XCTAssertEqual(parsed.city, "Amsterdam")
        XCTAssertEqual(parsed.terms, ["Pizza"])
    }
}
