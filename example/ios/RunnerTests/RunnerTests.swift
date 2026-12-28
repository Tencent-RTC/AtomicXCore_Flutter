import XCTest

final class RunnerTests: XCTestCase {
  func testAppSupportsPortraitOnly() {
    let orientations = Bundle.main.object(forInfoDictionaryKey: "UISupportedInterfaceOrientations") as? [String]
    XCTAssertEqual(orientations, ["UIInterfaceOrientationPortrait"])
  }

  func testCameraAndMicrophoneUsageIsLocalized() throws {
    let keys = ["NSCameraUsageDescription", "NSMicrophoneUsageDescription"]
    var descriptions = Set<String>()
    for language in ["en", "zh-Hans"] {
      let url = try XCTUnwrap(Bundle.main.url(
        forResource: "InfoPlist", withExtension: "strings", subdirectory: nil, localization: language
      ))
      let data = try Data(contentsOf: url)
      let table = try PropertyListSerialization.propertyList(from: data, format: nil) as? [String: String]
      for key in keys {
        let text = try XCTUnwrap(table?[key])
        XCTAssertFalse(text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
        descriptions.insert(text)
      }
    }
    XCTAssertEqual(descriptions.count, 4)
  }
}
