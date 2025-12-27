import Foundation
import simd

/// A node in the force-directed graph
class GraphNode: Identifiable {
    let id: UUID
    var position: SIMD2<Double>
    var velocity: SIMD2<Double>
    var force: SIMD2<Double>
    let mass: Double
    let note: Note

    init(note: Note, position: SIMD2<Double> = .zero) {
        self.id = note.id
        self.note = note
        self.position = position
        self.velocity = .zero
        self.force = .zero
        // Mass based on note size (more connections = more mass)
        self.mass = max(1.0, Double(note.totalConnections) * 0.5)
    }
}

/// Physics-based force-directed graph layout engine
class PhysicsEngine {
    var nodes: [GraphNode] = []
    var links: [(source: UUID, target: UUID)] = []

    // Physics parameters
    var springConstant: Double = 0.01
    var springRestLength: Double = 100.0
    var repulsionConstant: Double = 1000.0
    var damping: Double = 0.9
    var centeringForce: Double = 0.001
    var timeStep: Double = 1.0

    init() {}

    /// Initialize nodes from notes
    func initializeNodes(from notes: [Note], links: [Link]) {
        // Create nodes with random initial positions
        self.nodes = notes.map { note in
            let angle = Double.random(in: 0..<(2 * .pi))
            let radius = Double.random(in: 50...300)
            let x = cos(angle) * radius
            let y = sin(angle) * radius
            return GraphNode(note: note, position: SIMD2(x, y))
        }

        // Store links
        self.links = links.map { ($0.sourceNoteId, $0.targetNoteId) }
    }

    /// Run one iteration of the physics simulation
    func step() {
        // Reset forces
        for node in nodes {
            node.force = .zero
        }

        // Apply repulsion forces (all nodes repel each other)
        applyRepulsionForces()

        // Apply spring forces (connected nodes attract)
        applySpringForces()

        // Apply centering force (keep graph centered)
        applyCenteringForce()

        // Update velocities and positions
        updatePositions()
    }

    /// Apply repulsion forces between all nodes
    private func applyRepulsionForces() {
        for i in 0..<nodes.count {
            for j in (i + 1)..<nodes.count {
                let nodeA = nodes[i]
                let nodeB = nodes[j]

                let delta = nodeB.position - nodeA.position
                let distanceSquared = simd_length_squared(delta)

                // Avoid division by zero
                guard distanceSquared > 0.01 else { continue }

                let distance = sqrt(distanceSquared)
                let force = (repulsionConstant / distanceSquared) * (delta / distance)

                nodeA.force -= force
                nodeB.force += force
            }
        }
    }

    /// Apply spring forces between connected nodes
    private func applySpringForces() {
        for (sourceId, targetId) in links {
            guard let sourceNode = nodes.first(where: { $0.id == sourceId }),
                  let targetNode = nodes.first(where: { $0.id == targetId }) else {
                continue
            }

            let delta = targetNode.position - sourceNode.position
            let distance = simd_length(delta)

            guard distance > 0.01 else { continue }

            let displacement = distance - springRestLength
            let force = springConstant * displacement * (delta / distance)

            sourceNode.force += force
            targetNode.force -= force
        }
    }

    /// Apply centering force to keep the graph centered
    private func applyCenteringForce() {
        let center = SIMD2<Double>(0, 0)

        for node in nodes {
            let delta = center - node.position
            node.force += delta * centeringForce
        }
    }

    /// Update node velocities and positions
    private func updatePositions() {
        for node in nodes {
            // F = ma, so a = F/m
            let acceleration = node.force / node.mass

            // Update velocity with damping
            node.velocity = (node.velocity + acceleration * timeStep) * damping

            // Limit velocity to prevent instability
            let speed = simd_length(node.velocity)
            if speed > 100.0 {
                node.velocity = (node.velocity / speed) * 100.0
            }

            // Update position
            node.position += node.velocity * timeStep
        }
    }

    /// Run the simulation for multiple steps or until stable
    func stabilize(maxIterations: Int = 500, threshold: Double = 0.1) {
        for _ in 0..<maxIterations {
            step()

            // Check if system is stable (all velocities below threshold)
            let maxSpeed = nodes.map { simd_length($0.velocity) }.max() ?? 0
            if maxSpeed < threshold {
                break
            }
        }
    }

    /// Reorganize nodes based on different criteria
    func reorganize(mode: ReorganizeMode) {
        switch mode {
        case .chronological:
            organizeChronologically()
        case .frequency:
            organizeByFrequency()
        case .random:
            organizeRandomly()
        case .semantic:
            // TODO: Implement semantic clustering with ML
            organizeRandomly()
        }
    }

    private func organizeChronologically() {
        let sortedNodes = nodes.sorted { $0.note.createdDate < $1.note.createdDate }

        for (index, node) in sortedNodes.enumerated() {
            let angle = Double(index) / Double(nodes.count) * 2 * .pi
            let radius = 200.0 + Double(index) * 5.0
            node.position = SIMD2(cos(angle) * radius, sin(angle) * radius)
            node.velocity = .zero
        }
    }

    private func organizeByFrequency() {
        let sortedNodes = nodes.sorted { $0.note.totalConnections > $1.note.totalConnections }

        for (index, node) in sortedNodes.enumerated() {
            if index == 0 {
                // Most connected at center
                node.position = .zero
            } else {
                let angle = Double(index) / Double(nodes.count) * 2 * .pi
                let radius = 50.0 + Double(index) * 10.0
                node.position = SIMD2(cos(angle) * radius, sin(angle) * radius)
            }
            node.velocity = .zero
        }
    }

    private func organizeRandomly() {
        for node in nodes {
            let angle = Double.random(in: 0..<(2 * .pi))
            let radius = Double.random(in: 50...400)
            node.position = SIMD2(cos(angle) * radius, sin(angle) * radius)
            node.velocity = .zero
        }
    }
}

enum ReorganizeMode {
    case chronological
    case frequency
    case semantic
    case random
}
