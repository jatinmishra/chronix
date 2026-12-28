/// An OpenStreetMap identifier: N (node), W (way) or R (relation) followed by digits.
enum OSMPlaceID {
    static func isValid(_ value: String) -> Bool {
        guard let type = value.first, "NWR".contains(type) else { return false }
        let digits = value.dropFirst()
        return (1...19).contains(digits.count) && digits.allSatisfy { $0.isASCII && $0.isNumber }
    }
}
