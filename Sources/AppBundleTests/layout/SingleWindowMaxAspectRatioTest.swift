@testable import AppBundle
import AppKit
import Common
import Testing

// The test monitor is 1920x1080
@MainActor
@Suite(.serializedGlobally)
struct SingleWindowMaxAspectRatioTest {
    let root: TilingContainer

    init() {
        setUpWorkspacesForTests()
        config.accordionPadding = 0
        config.singleWindowMaxAspectRatio = AspectRatio(width: 1, height: 1)
        root = Workspace.get(byName: name).rootTilingContainer
    }

    private func layoutAndGetRect(_ window: Window) async throws -> Rect {
        try await root.nodeWorkspace.orDie().layoutWorkspace()
        return try #require(window.lastAppliedLayoutPhysicalRect)
    }

    private func assertCapped(_ window: Window, sourceLocation: SourceLocation = #_sourceLocation) async throws {
        let rect = try await layoutAndGetRect(window)
        assertEquals(rect.width, 1079, sourceLocation: sourceLocation)
        assertEquals(rect.height, 1079, sourceLocation: sourceLocation)
        assertEquals(rect.topLeftX, 420.5, sourceLocation: sourceLocation) // Centered
    }

    private func assertNotCapped(_ window: Window, sourceLocation: SourceLocation = #_sourceLocation) async throws {
        let rect = try await layoutAndGetRect(window)
        assertEquals(rect.width, 1920, sourceLocation: sourceLocation)
        assertEquals(rect.topLeftX, 0, sourceLocation: sourceLocation)
    }

    @Test func testSingleWindow() async throws {
        try await assertCapped(TestWindow.new(id: 1, parent: root))
    }

    @Test func testDisabledByDefault() async throws {
        config.singleWindowMaxAspectRatio = defaultConfig.singleWindowMaxAspectRatio
        try await assertNotCapped(TestWindow.new(id: 1, parent: root))
    }

    @Test func testMonitorNarrowerThanRatio() async throws {
        config.singleWindowMaxAspectRatio = AspectRatio(width: 21, height: 9)
        try await assertNotCapped(TestWindow.new(id: 1, parent: root))
    }

    @Test func testTwoTilesAreNotCapped() async throws {
        let window1 = TestWindow.new(id: 1, parent: root)
        let window2 = TestWindow.new(id: 2, parent: root)
        assertEquals(try await layoutAndGetRect(window1).width, 960)
        assertEquals(try await layoutAndGetRect(window2).width, 960)
    }

    @Test func testAccordion() async throws {
        root.layout = .accordion // horizontal
        let window = TestWindow.new(id: 1, parent: root)
        TestWindow.new(id: 2, parent: root)
        for orientation in [ApplyAspectOrientation.all, .horizontal] {
            config.applyAspectToAccordion = orientation
            try await assertCapped(window)
        }
        for orientation in [ApplyAspectOrientation.none, .vertical] {
            config.applyAspectToAccordion = orientation
            try await assertNotCapped(window)
        }
    }
}
