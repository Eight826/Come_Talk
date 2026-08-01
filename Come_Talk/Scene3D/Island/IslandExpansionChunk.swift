//
//  IslandExpansionChunk.swift
//  Come_Talk
//
//  小島擴張模板 — 旋轉、邊緣貼合與放置評分。
//

import Foundation

struct IslandExpansionChunk {
  /// 表面格相對於錨點 (0, 0) 的 XZ 偏移
  let surfaceOffsets: [(x: Int, z: Int)]

  static let templates: [IslandExpansionChunk] = [
    // 小半島 2x2
    IslandExpansionChunk(surfaceOffsets: [(0, 0), (1, 0), (0, 1), (1, 1)]),
    // L 形岬角
    IslandExpansionChunk(surfaceOffsets: [(0, 0), (1, 0), (1, 1), (1, 2)]),
    // 三角礁
    IslandExpansionChunk(surfaceOffsets: [(0, 0), (1, 0), (0, 1)]),
    // 沙洲
    IslandExpansionChunk(surfaceOffsets: [(0, 0), (1, 0), (2, 0), (1, 1)]),
    // 彎月灣
    IslandExpansionChunk(surfaceOffsets: [(0, 0), (0, 1), (1, 1), (2, 1)]),
    // 圓潰岬
    IslandExpansionChunk(surfaceOffsets: [(0, 0), (1, 0), (2, 0), (1, 1), (2, 1)]),
    // 狹長沙嘴
    IslandExpansionChunk(surfaceOffsets: [(0, 0), (1, 0), (2, 0), (0, 1)]),
    // 小浮島
    IslandExpansionChunk(surfaceOffsets: [(0, 0), (1, 0), (0, 1), (1, 1), (2, 1)]),
  ]

  func rotated(steps: Int) -> IslandExpansionChunk {
    let normalized = ((steps % 4) + 4) % 4
    guard normalized != 0 else { return self }

    let rotatedOffsets = surfaceOffsets.map { offset -> (x: Int, z: Int) in
      switch normalized {
      case 1: return (offset.z, -offset.x)
      case 2: return (-offset.x, -offset.z)
      case 3: return (-offset.z, offset.x)
      default: return offset
      }
    }
    return IslandExpansionChunk(surfaceOffsets: rotatedOffsets)
  }

  func blocks(anchoredAt anchor: VoxelCoord) -> Set<VoxelCoord> {
    var result = Set<VoxelCoord>()
    for offset in surfaceOffsets {
      let surface = VoxelCoord(x: anchor.x + offset.x, y: 1, z: anchor.z + offset.z)
      result.insert(surface)
      result.insert(VoxelCoord(x: surface.x, y: 0, z: surface.z))
    }
    return result
  }

  // MARK: - Placement

  static func placement(onto existing: Set<VoxelCoord>, seed: Int) -> Set<VoxelCoord> {
    let orderedTemplates = rotatedTemplateOrder(seed: seed)
    var best: (blocks: Set<VoxelCoord>, score: Int)?

    for template in orderedTemplates {
      for rotation in 0 ..< 4 {
        let chunk = template.rotated(steps: rotation)
        for anchor in candidateAnchors(on: existing) {
          let placed = chunk.blocks(anchoredAt: anchor)
          guard isValidPlacement(placed, onto: existing) else { continue }
          let score = scorePlacement(placed, onto: existing, seed: seed)
          if best == nil || score > best!.score {
            best = (placed, score)
          }
        }
      }
    }

    if let best {
      return best.blocks
    }

    return fallbackPlacement(onto: existing, seed: seed)
  }

  // MARK: - Private

  private static func rotatedTemplateOrder(seed: Int) -> [IslandExpansionChunk] {
    let offset = ((seed - 1) % templates.count + templates.count) % templates.count
    return Array(templates.dropFirst(offset)) + templates.prefix(offset)
  }

  private static func candidateAnchors(on existing: Set<VoxelCoord>) -> [VoxelCoord] {
    var anchors: [VoxelCoord] = []
    let surfaceBlocks = existing.filter { $0.y == 1 }

    for block in surfaceBlocks {
      for neighbor in emptySurfaceNeighbors(of: block, in: existing) {
        for dx in -2 ... 2 {
          for dz in -2 ... 2 {
            let anchor = VoxelCoord(x: neighbor.x - dx, y: 1, z: neighbor.z - dz)
            if !anchors.contains(anchor) {
              anchors.append(anchor)
            }
          }
        }
      }
    }

    return anchors
  }

  private static func emptySurfaceNeighbors(
    of block: VoxelCoord,
    in existing: Set<VoxelCoord>
  ) -> [VoxelCoord] {
    cardinalSurfaceNeighbors(of: block).filter { !existing.contains($0) }
  }

  private static func cardinalSurfaceNeighbors(of block: VoxelCoord) -> [VoxelCoord] {
    [
      VoxelCoord(x: block.x + 1, y: 1, z: block.z),
      VoxelCoord(x: block.x - 1, y: 1, z: block.z),
      VoxelCoord(x: block.x, y: 1, z: block.z + 1),
      VoxelCoord(x: block.x, y: 1, z: block.z - 1),
    ]
  }

  private static func isValidPlacement(_ placed: Set<VoxelCoord>, onto existing: Set<VoxelCoord>) -> Bool {
    guard placed.isDisjoint(with: existing) else { return false }

    let placedSurface = placed.filter { $0.y == 1 }
    let existingSurface = existing.filter { $0.y == 1 }

    let touchesExisting = placedSurface.contains { block in
      cardinalSurfaceNeighbors(of: block).contains { existingSurface.contains($0) }
    }
    return touchesExisting
  }

  private static func scorePlacement(
    _ placed: Set<VoxelCoord>,
    onto existing: Set<VoxelCoord>,
    seed: Int
  ) -> Int {
    let placedSurface = placed.filter { $0.y == 1 }
    let existingSurface = existing.filter { $0.y == 1 }
    let combinedSurface = existingSurface.union(placedSurface)

    var score = 0

    for block in placedSurface {
      let neighborCount = cardinalSurfaceNeighbors(of: block)
        .filter { existingSurface.contains($0) }
        .count
      score += neighborCount * 12
      if neighborCount >= 2 {
        score += 18
      }
    }

    let xs = combinedSurface.map(\.x)
    let zs = combinedSurface.map(\.z)
    let width = (xs.max() ?? 0) - (xs.min() ?? 0) + 1
    let depth = (zs.max() ?? 0) - (zs.min() ?? 0) + 1
    let longSide = max(width, depth)
    let shortSide = max(min(width, depth), 1)
    score -= (longSide - shortSide) * 8
    if longSide > shortSide * 2 {
      score -= 24
    }

    let center = IslandLayoutBuilder.islandCenter
    let outward = placedSurface.reduce(0) { partial, block in
      let distance = abs(block.x - center.x) + abs(block.z - center.z)
      return partial + distance
    }
    score += outward

    score += (seed % 5)
    return score
  }

  private static func fallbackPlacement(onto existing: Set<VoxelCoord>, seed: Int) -> Set<VoxelCoord> {
    let miniChunk = templates[seed % templates.count].rotated(steps: seed % 4)
    let surfaceBlocks = existing.filter { $0.y == 1 }

    for block in surfaceBlocks.sorted(by: { lhs, rhs in
      let l = abs(lhs.x - IslandLayoutBuilder.islandCenter.x) + abs(lhs.z - IslandLayoutBuilder.islandCenter.z)
      let r = abs(rhs.x - IslandLayoutBuilder.islandCenter.x) + abs(rhs.z - IslandLayoutBuilder.islandCenter.z)
      return l > r
    }) {
      for neighbor in emptySurfaceNeighbors(of: block, in: existing) {
        let placed: Set<VoxelCoord> = [
          neighbor,
          VoxelCoord(x: neighbor.x, y: 0, z: neighbor.z),
        ]
        if placed.isDisjoint(with: existing) {
          return placed
        }

        let anchored = miniChunk.blocks(anchoredAt: VoxelCoord(x: neighbor.x, y: 1, z: neighbor.z))
        if isValidPlacement(anchored, onto: existing) {
          return anchored
        }
      }
    }

    return []
  }
}
