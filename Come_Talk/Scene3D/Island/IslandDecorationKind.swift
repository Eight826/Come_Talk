//
//  IslandDecorationKind.swift
//  Come_Talk
//
//  島嶼裝飾種類（voxel／primitive 拼裝；path 為地表材質）。
//

import Foundation

enum IslandDecorationKind: String, Equatable, Codable {
    case smallTree
    case bigTree
    case bench
    case lamp
    case path

    /// path 為地表材質，旋轉無視覺效果。
    var supportsRotation: Bool {
        self != .path
    }
}

struct IslandDecorationPlacement: Equatable, Hashable, Codable {
    let coord: VoxelCoord
    let kind: IslandDecorationKind
    /// 繞 Y 軸旋轉格數，每格 90°（0...3）。
    var rotationSteps: Int

    init(coord: VoxelCoord, kind: IslandDecorationKind, rotationSteps: Int = 0) {
        self.coord = coord
        self.kind = kind
        self.rotationSteps = Self.normalized(rotationSteps)
    }

    var yawRadians: Float {
        Float(rotationSteps) * (.pi / 2)
    }

    enum CodingKeys: String, CodingKey {
        case coord
        case kind
        case rotationSteps
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        coord = try container.decode(VoxelCoord.self, forKey: .coord)
        kind = try container.decode(IslandDecorationKind.self, forKey: .kind)
        rotationSteps = Self.normalized(
            try container.decodeIfPresent(Int.self, forKey: .rotationSteps) ?? 0
        )
    }

    private static func normalized(_ steps: Int) -> Int {
        ((steps % 4) + 4) % 4
    }
}
