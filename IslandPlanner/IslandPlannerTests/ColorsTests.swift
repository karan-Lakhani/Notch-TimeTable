import Testing

@testable import IslandPlanner

private func isClose(_ a: Double, _ b: Double, tolerance: Double = 0.001) -> Bool {
    abs(a - b) <= tolerance
}

@Suite("RGBColor hex parsing")
struct HexParsingTests {
    @Test(arguments: ["#FF8000", "FF8000", "#ff8000", "fF8000"])
    func parsesSixDigitsWithOptionalHash(hex: String) throws {
        let color = try #require(RGBColor(hex: hex))
        #expect(color == RGBColor(red: 1, green: 128.0 / 255, blue: 0))
    }

    @Test func parsesExtremes() {
        #expect(RGBColor(hex: "#000000") == .black)
        #expect(RGBColor(hex: "#FFFFFF") == .white)
    }

    @Test(arguments: [
        "", "#", "#FFF", "FFFFF", "FFFFFFF", "#FFFFFFFF", "##FFFFFF", "FFFFFF#",
        "GGGGGG", "#12345G", "0xFFFF", "+12345", "-12345", " FFFFFF", "FFFFFF ",
        "#FF FF F", "ＦＦＦＦＦＦ",
    ])
    func rejectsBadInput(hex: String) {
        #expect(RGBColor(hex: hex) == nil)
    }
}

@Suite("RGBColor contrast")
struct ContrastTests {
    /// Expected values are the WCAG 2.x ratios for these pairs.
    @Test(arguments: [
        ("#000000", "#FFFFFF", 21.0),
        ("#FFFFFF", "#FFFFFF", 1.0),
        ("#FF0000", "#FFFFFF", 3.998),
        ("#00FF00", "#FFFFFF", 1.372),
        ("#0000FF", "#FFFFFF", 8.592),
        ("#767676", "#FFFFFF", 4.542),
        ("#777777", "#FFFFFF", 4.478),
        ("#FF0000", "#000000", 5.252),
    ])
    func matchesKnownRatios(first: String, second: String, expected: Double) throws {
        let a = try #require(RGBColor(hex: first))
        let b = try #require(RGBColor(hex: second))
        #expect(isClose(a.contrastRatio(with: b), expected))
        #expect(isClose(b.contrastRatio(with: a), expected))
    }

    @Test func luminanceRunsFromBlackToWhite() {
        #expect(isClose(RGBColor.black.relativeLuminance, 0))
        #expect(isClose(RGBColor.white.relativeLuminance, 1))
    }

    @Test func mixingInterpolatesBetweenEndpoints() {
        #expect(RGBColor.black.mixed(with: .white, amount: 0) == .black)
        #expect(RGBColor.black.mixed(with: .white, amount: 1) == .white)
        #expect(
            RGBColor.black.mixed(with: .white, amount: 0.5)
                == RGBColor(red: 0.5, green: 0.5, blue: 0.5)
        )
    }
}

@Suite("Category palette")
struct CategoryPaletteTests {
    @Test func matchesTheSpecifiedDefaults() {
        #expect(
            CategoryPalette.allCases.map(\.hex)
                == ["#5E5CE6", "#30D158", "#0A84FF", "#FF9F0A", "#FF375F", "#BF5AF2"]
        )
    }

    @Test(arguments: CategoryPalette.allCases, [RGBColor.black, RGBColor.white])
    func readableShadeReachesAA(entry: CategoryPalette, background: RGBColor) throws {
        let base = try #require(RGBColor(hex: entry.hex))
        let shade = base.readable(on: background)
        #expect(shade.contrastRatio(with: background) >= 4.5)
    }

    /// A colour that already passes must not be shifted away from the category's hue.
    @Test(arguments: CategoryPalette.allCases, [RGBColor.black, RGBColor.white])
    func readableLeavesPassingColoursUnchanged(
        entry: CategoryPalette,
        background: RGBColor
    ) throws {
        let base = try #require(RGBColor(hex: entry.hex))
        if base.contrastRatio(with: background) >= 4.5 {
            #expect(base.readable(on: background) == base)
        } else {
            #expect(base.readable(on: background) != base)
        }
    }

    @Test func readableFallsBackToTheExtremeWhenTheRatioIsUnreachable() {
        #expect(RGBColor.black.readable(on: .black, minimumRatio: 22) == .white)
        #expect(RGBColor.white.readable(on: .white, minimumRatio: 22) == .black)
    }
}
