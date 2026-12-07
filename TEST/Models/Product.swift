import SwiftUI

// MARK: - Product model

struct ProductColor: Identifiable, Hashable, Codable {
    let id: String
    let name: String
    let hex: String

    var color: Color { Color(hex: hex) }
}

struct ProductSpec: Identifiable, Hashable, Codable {
    let id: String
    let title: String
    let value: String
}

struct Product: Identifiable, Hashable, Codable {
    let id: String
    let name: String
    let collection: String
    let tagline: String
    let summary: String
    let description: String
    let price: Int
    let imageName: String
    let colors: [ProductColor]
    let specs: [ProductSpec]

    var accent: Color { colors.first?.color ?? .emerald }
}

// MARK: - Catalog

enum Catalog {
    static let products: [Product] = [
        Product(
            id: "obsidian-x1",
            name: "OBSIDIAN X1",
            collection: "Audio",
            tagline: "Silence, engineered.",
            summary: "Reference over-ear headphones milled from a single billet of titanium.",
            description: "OBSIDIAN X1 is built around a machined titanium chassis, acoustic memory-foam cushions and a 42 mm beryllium-coated driver. Adaptive spatial rendering places every instrument with cinematic precision, while the emerald light ring reports battery and pairing state without a single word.",
            price: 749,
            imageName: "Product-obsidian-x1",
            colors: [
                ProductColor(id: "x1-black", name: "Obsidian", hex: "08090B"),
                ProductColor(id: "x1-titanium", name: "Titanium", hex: "8A919B"),
                ProductColor(id: "x1-emerald", name: "Emerald", hex: "006B50")
            ],
            specs: [
                ProductSpec(id: "x1-s1", title: "Driver", value: "42 mm beryllium"),
                ProductSpec(id: "x1-s2", title: "Battery", value: "38 h playback"),
                ProductSpec(id: "x1-s3", title: "Weight", value: "268 g"),
                ProductSpec(id: "x1-s4", title: "Chassis", value: "Grade 5 titanium")
            ]
        ),
        Product(
            id: "vision-pro-x",
            name: "VISION PRO X",
            collection: "Spatial",
            tagline: "The room disappears.",
            summary: "A single sheet of optical glass with a titanium exoskeleton.",
            description: "VISION PRO X projects a 120-degree field of view through laminated optical glass. Micro-OLED panels render at 4K per eye, and the visor reacts to ambient light with a subtle emerald inner glow. Designed to be worn for hours, balanced to the gram.",
            price: 3499,
            imageName: "Product-vision-pro-x",
            colors: [
                ProductColor(id: "vp-graphite", name: "Graphite", hex: "24292F"),
                ProductColor(id: "vp-silver", name: "Silver", hex: "B9C0C8"),
                ProductColor(id: "vp-emerald", name: "Emerald", hex: "006B50")
            ],
            specs: [
                ProductSpec(id: "vp-s1", title: "Display", value: "4K micro-OLED"),
                ProductSpec(id: "vp-s2", title: "Field of view", value: "120°"),
                ProductSpec(id: "vp-s3", title: "Frame", value: "Titanium"),
                ProductSpec(id: "vp-s4", title: "Weight", value: "412 g")
            ]
        ),
        Product(
            id: "aura-watch",
            name: "AURA WATCH",
            collection: "Wearables",
            tagline: "Time, reimagined.",
            summary: "Sapphire display, titanium case, a single emerald dial.",
            description: "AURA WATCH pairs a 46 mm titanium case with a curved sapphire crystal that fades into the band. The emerald dial is drawn in real time, tracking recovery, focus and daylight exposure. Battery lasts nine days in ambient mode.",
            price: 899,
            imageName: "Product-aura-watch",
            colors: [
                ProductColor(id: "aw-black", name: "Obsidian", hex: "08090B"),
                ProductColor(id: "aw-titanium", name: "Titanium", hex: "8A919B"),
                ProductColor(id: "aw-emerald", name: "Emerald", hex: "00DFA2")
            ],
            specs: [
                ProductSpec(id: "aw-s1", title: "Case", value: "46 mm titanium"),
                ProductSpec(id: "aw-s2", title: "Crystal", value: "Sapphire"),
                ProductSpec(id: "aw-s3", title: "Battery", value: "9 days"),
                ProductSpec(id: "aw-s4", title: "Water", value: "100 m")
            ]
        ),
        Product(
            id: "core-one",
            name: "CORE ONE",
            collection: "Audio",
            tagline: "One object. Full room.",
            summary: "A portable acoustic column with a machined titanium cap.",
            description: "CORE ONE hides a five-driver array behind woven acoustic mesh. Room sensing maps reflections in real time and shapes a soundstage larger than the object itself. The emerald ring doubles as a volume indicator.",
            price: 549,
            imageName: "Product-core-one",
            colors: [
                ProductColor(id: "co-black", name: "Obsidian", hex: "08090B"),
                ProductColor(id: "co-silver", name: "Silver", hex: "8A919B"),
                ProductColor(id: "co-emerald", name: "Emerald", hex: "006B50")
            ],
            specs: [
                ProductSpec(id: "co-s1", title: "Drivers", value: "5-way array"),
                ProductSpec(id: "co-s2", title: "Output", value: "120 W"),
                ProductSpec(id: "co-s3", title: "Battery", value: "22 h"),
                ProductSpec(id: "co-s4", title: "Body", value: "Titanium + mesh")
            ]
        ),
        Product(
            id: "emerald-pods",
            name: "EMERALD PODS",
            collection: "Audio",
            tagline: "Disappear into sound.",
            summary: "Glossy resin earbuds with polished titanium stems.",
            description: "EMERALD PODS weigh 3.8 grams each and seal with a soft silicone anchor. Adaptive noise cancellation samples the room 48,000 times a second, and the resin shell refracts light like deep water.",
            price: 299,
            imageName: "Product-emerald-pods",
            colors: [
                ProductColor(id: "ep-emerald", name: "Emerald", hex: "00DFA2"),
                ProductColor(id: "ep-obsidian", name: "Obsidian", hex: "08090B"),
                ProductColor(id: "ep-silver", name: "Silver", hex: "B9C0C8")
            ],
            specs: [
                ProductSpec(id: "ep-s1", title: "Driver", value: "11 mm dynamic"),
                ProductSpec(id: "ep-s2", title: "Battery", value: "8 h + 32 h"),
                ProductSpec(id: "ep-s3", title: "Weight", value: "3.8 g"),
                ProductSpec(id: "ep-s4", title: "ANC", value: "Adaptive")
            ]
        ),
        Product(
            id: "phantom",
            name: "PHANTOM",
            collection: "Mobile",
            tagline: "A slab of pure intent.",
            summary: "A concept phone with an edge-to-edge emerald camera island.",
            description: "PHANTOM is 5.9 mm of milled titanium and ceramic glass. The emerald camera island houses three floating lenses and a LiDAR plane. There is no logo on the back — only light.",
            price: 1899,
            imageName: "Product-phantom",
            colors: [
                ProductColor(id: "ph-black", name: "Obsidian", hex: "08090B"),
                ProductColor(id: "ph-titanium", name: "Titanium", hex: "8A919B"),
                ProductColor(id: "ph-emerald", name: "Emerald", hex: "006B50")
            ],
            specs: [
                ProductSpec(id: "ph-s1", title: "Display", value: "6.7\" LTPO"),
                ProductSpec(id: "ph-s2", title: "Body", value: "5.9 mm titanium"),
                ProductSpec(id: "ph-s3", title: "Camera", value: "3 × 48 MP"),
                ProductSpec(id: "ph-s4", title: "Glass", value: "Ceramic shield")
            ]
        )
    ]

    static func product(id: String) -> Product? {
        products.first { $0.id == id }
    }
}
