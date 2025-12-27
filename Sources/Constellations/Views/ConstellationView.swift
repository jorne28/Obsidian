import SwiftUI
import SpriteKit

/// Main constellation visualization view
struct ConstellationView: View {
    @ObservedObject var vault: Vault
    @StateObject private var sceneManager = ConstellationSceneManager()
    @State private var showingCollisionMode = false
    @State private var showingTimeTravel = false
    @State private var isDrawingMode = false

    var body: some View {
        ZStack {
            // Deep space background
            Color.black
                .ignoresSafeArea()

            // SpriteKit scene for rendering
            if let scene = sceneManager.scene {
                SpriteView(scene: scene)
                    .ignoresSafeArea()
            }

            // Collision Mode overlay
            if showingCollisionMode {
                CollisionModeView(
                    vault: vault,
                    onDismiss: {
                        showingCollisionMode = false
                    },
                    onCreate: { sourceId, targetId in
                        Task {
                            await sceneManager.createLink(sourceId: sourceId, targetId: targetId, vault: vault)
                        }
                    }
                )
                .transition(.opacity)
            }

            // Time Travel overlay
            if showingTimeTravel {
                TimeTravelView(
                    vault: vault,
                    onDismiss: {
                        showingTimeTravel = false
                    }
                )
                .transition(.opacity)
            }

            // Overlay UI
            if !showingCollisionMode && !showingTimeTravel {
                VStack {
                    // Top toolbar
                    HStack {
                        Toggle("Drawing Mode", isOn: $isDrawingMode)
                            .toggleStyle(.button)
                            .buttonStyle(.bordered)

                        Spacer()

                        Text("Hold ⌥ to draw links")
                            .font(.caption)
                            .foregroundColor(.secondary)
                            .opacity(isDrawingMode ? 1 : 0)
                    }
                    .padding()
                    .background(.ultraThinMaterial)

                    Spacer()

                    // Bottom toolbar
                    HStack(spacing: 20) {
                        // Mode buttons
                        Menu("Modes") {
                            Button("Shuffle Layout") {
                                sceneManager.shuffleLayout()
                            }

                            Button("Collision Mode") {
                                showingCollisionMode = true
                            }

                            Button("Time Travel") {
                                showingTimeTravel = true
                            }
                        }
                        .buttonStyle(.borderedProminent)

                        Spacer()

                        // Info display
                        if let selectedNote = sceneManager.selectedNote {
                            NoteInfoPanel(note: selectedNote)
                        }
                    }
                    .padding()
                    .background(.ultraThinMaterial)
                }
            }
        }
        .onAppear {
            sceneManager.initializeScene(with: vault)
        }
        .onChange(of: vault.notes) { _ in
            sceneManager.updateScene(with: vault)
        }
        .onChange(of: isDrawingMode) { newValue in
            sceneManager.scene?.isDrawingMode = newValue
        }
    }
}

/// Scene manager for the constellation
class ConstellationSceneManager: ObservableObject {
    @Published var scene: ConstellationScene?
    @Published var selectedNote: Note?

    func initializeScene(with vault: Vault) {
        let newScene = ConstellationScene()
        newScene.scaleMode = .resizeFill
        newScene.backgroundColor = .black
        newScene.vault = vault
        newScene.onNoteSelected = { [weak self] note in
            self?.selectedNote = note
        }
        newScene.onLinkCreated = { [weak self] sourceId, targetId in
            Task {
                await self?.createLink(sourceId: sourceId, targetId: targetId, vault: vault)
            }
        }
        newScene.setupConstellation()

        self.scene = newScene
    }

    func updateScene(with vault: Vault) {
        scene?.vault = vault
        scene?.setupConstellation()
    }

    func shuffleLayout() {
        scene?.shuffleLayout()
    }

    func createLink(sourceId: UUID, targetId: UUID, vault: Vault) async {
        guard let sourceNote = vault.note(withId: sourceId),
              let targetNote = vault.note(withId: targetId) else {
            return
        }

        do {
            try await LinkCreator.createLink(from: sourceNote, to: targetNote)

            // Reload vault to reflect changes
            await MainActor.run {
                if let vaultURL = scene?.vault?.vaultPath {
                    Task {
                        if let updatedVault = try? await VaultParser.parseVault(at: vaultURL) {
                            await MainActor.run {
                                self.updateScene(with: updatedVault)
                            }
                        }
                    }
                }
            }
        } catch {
            print("Error creating link: \(error)")
        }
    }
}

/// SpriteKit scene for rendering the constellation
class ConstellationScene: SKScene {
    var vault: Vault?
    var physicsEngine = PhysicsEngine()

    var nodeSprites: [UUID: NoteNode] = [:]
    var linkSprites: [SKShapeNode] = []
    var cameraNode: SKCameraNode!

    var onNoteSelected: ((Note) -> Void)?
    var onLinkCreated: ((UUID, UUID) -> Void)?

    // Interaction state
    var isDragging = false
    var draggedNode: NoteNode?
    var isDrawingMode = false
    var drawingPath: SKShapeNode?
    var drawingStartNode: NoteNode?
    var currentDrawingLine: SKShapeNode?

    // Camera control
    var lastCameraPosition: CGPoint = .zero
    var cameraScale: CGFloat = 1.0

    override func didMove(to view: SKView) {
        // Setup camera
        cameraNode = SKCameraNode()
        camera = cameraNode
        addChild(cameraNode)

        backgroundColor = SKColor.black
    }

    func setupConstellation() {
        guard let vault = vault else { return }

        // Clear existing nodes
        nodeSprites.values.forEach { $0.removeFromParent() }
        linkSprites.forEach { $0.removeFromParent() }
        nodeSprites.removeAll()
        linkSprites.removeAll()

        // Initialize physics engine
        physicsEngine.initializeNodes(from: vault.notes, links: vault.links)

        // Run physics simulation to get stable layout
        physicsEngine.stabilize(maxIterations: 300)

        // Create link sprites
        createLinks()

        // Create note sprites
        for node in physicsEngine.nodes {
            let noteNode = NoteNode(note: node.note, position: node.position)
            noteSprites[node.id] = noteNode
            addChild(noteNode)
        }
    }

    func createLinks() {
        for (sourceId, targetId) in physicsEngine.links {
            guard let sourceNode = physicsEngine.nodes.first(where: { $0.id == sourceId }),
                  let targetNode = physicsEngine.nodes.first(where: { $0.id == targetId }) else {
                continue
            }

            let path = CGMutablePath()
            path.move(to: CGPoint(x: sourceNode.position.x, y: sourceNode.position.y))
            path.addLine(to: CGPoint(x: targetNode.position.x, y: targetNode.position.y))

            let linkNode = SKShapeNode(path: path)
            linkNode.strokeColor = SKColor.white.withAlphaComponent(0.2)
            linkNode.lineWidth = 1.0
            linkNode.zPosition = -1

            linkSprites.append(linkNode)
            addChild(linkNode)
        }
    }

    override func update(_ currentTime: TimeInterval) {
        // Continue physics simulation at low intensity for subtle movement
        physicsEngine.springConstant = 0.001
        physicsEngine.repulsionConstant = 500.0
        physicsEngine.damping = 0.95
        physicsEngine.step()

        // Update sprite positions
        for node in physicsEngine.nodes {
            if let sprite = nodeSprites[node.id] {
                sprite.position = CGPoint(x: node.position.x, y: node.position.y)
            }
        }

        // Update link positions
        updateLinks()
    }

    func updateLinks() {
        for (index, (sourceId, targetId)) in physicsEngine.links.enumerated() {
            guard index < linkSprites.count,
                  let sourceNode = physicsEngine.nodes.first(where: { $0.id == sourceId }),
                  let targetNode = physicsEngine.nodes.first(where: { $0.id == targetId }) else {
                continue
            }

            let path = CGMutablePath()
            path.move(to: CGPoint(x: sourceNode.position.x, y: sourceNode.position.y))
            path.addLine(to: CGPoint(x: targetNode.position.x, y: targetNode.position.y))

            linkSprites[index].path = path
        }
    }

    func shuffleLayout() {
        let modes: [ReorganizeMode] = [.chronological, .frequency, .random]
        let randomMode = modes.randomElement() ?? .random
        physicsEngine.reorganize(mode: randomMode)
    }

    func activateCollisionMode() {
        // TODO: Implement collision mode
        print("Collision mode activated")
    }

    // MARK: - Mouse Events

    override func mouseDown(with event: NSEvent) {
        let location = event.location(in: self)
        let nodesAtPoint = nodes(at: location)

        if let noteNode = nodesAtPoint.compactMap({ $0 as? NoteNode }).first {
            // Drawing mode - start drawing a link
            if isDrawingMode && event.modifierFlags.contains(.option) {
                drawingStartNode = noteNode
                noteNode.alpha = 0.5 // Highlight start node

                // Create drawing line
                let line = SKShapeNode()
                line.strokeColor = .cyan
                line.lineWidth = 3.0
                line.zPosition = 10
                currentDrawingLine = line
                addChild(line)
            } else if event.clickCount == 2 {
                // Double click - open in Obsidian
                openInObsidian(note: noteNode.note)
            } else {
                // Single click - select
                onNoteSelected?(noteNode.note)
                draggedNode = noteNode
            }
        }
    }

    override func mouseDragged(with event: NSEvent) {
        let location = event.location(in: self)

        // Drawing mode
        if isDrawingMode && event.modifierFlags.contains(.option),
           let startNode = drawingStartNode {
            // Update drawing line
            let path = CGMutablePath()
            path.move(to: startNode.position)
            path.addLine(to: location)
            currentDrawingLine?.path = path
        } else if let draggedNode = draggedNode,
           let physicsNode = physicsEngine.nodes.first(where: { $0.id == draggedNode.note.id }) {
            // Drag the node
            physicsNode.position = SIMD2(Double(location.x), Double(location.y))
            physicsNode.velocity = .zero
        } else {
            // Pan the camera
            let deltaX = event.deltaX
            let deltaY = event.deltaY
            cameraNode.position.x -= deltaX
            cameraNode.position.y += deltaY
        }
    }

    override func mouseUp(with event: NSEvent) {
        let location = event.location(in: self)
        let nodesAtPoint = nodes(at: location)

        // Drawing mode - complete the link
        if isDrawingMode && event.modifierFlags.contains(.option),
           let startNode = drawingStartNode,
           let endNode = nodesAtPoint.compactMap({ $0 as? NoteNode }).first,
           startNode.note.id != endNode.note.id {

            // Create the link
            onLinkCreated?(startNode.note.id, endNode.note.id)

            // Visual feedback
            let completedLine = SKShapeNode()
            let path = CGMutablePath()
            path.move(to: startNode.position)
            path.addLine(to: endNode.position)
            completedLine.path = path
            completedLine.strokeColor = .green
            completedLine.lineWidth = 3.0
            completedLine.zPosition = 10
            addChild(completedLine)

            // Animate and remove
            let fadeOut = SKAction.fadeOut(withDuration: 1.0)
            completedLine.run(fadeOut) {
                completedLine.removeFromParent()
            }
        }

        // Clean up drawing state
        currentDrawingLine?.removeFromParent()
        currentDrawingLine = nil
        drawingStartNode?.alpha = 1.0
        drawingStartNode = nil
        draggedNode = nil
    }

    override func scrollWheel(with event: NSEvent) {
        // Zoom with scroll wheel
        let zoomDelta = event.scrollingDeltaY * 0.01
        let newScale = cameraScale + zoomDelta
        cameraScale = max(0.1, min(5.0, newScale))
        cameraNode.setScale(cameraScale)
    }

    func openInObsidian(note: Note) {
        // Open the note in Obsidian using obsidian:// URL scheme
        let notePath = note.filePath.path
        if let encodedPath = notePath.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed),
           let url = URL(string: "obsidian://open?path=\(encodedPath)") {
            NSWorkspace.shared.open(url)
        }
    }
}

/// A single note node in the constellation
class NoteNode: SKShapeNode {
    let note: Note

    init(note: Note, position: SIMD2<Double>) {
        self.note = note
        super.init()

        let radius = CGFloat(note.size)
        self.path = CGPath(ellipseIn: CGRect(
            x: -radius,
            y: -radius,
            width: radius * 2,
            height: radius * 2
        ), transform: nil)

        // Color based on note properties
        let color = NSColor(
            hue: note.color.hue,
            saturation: note.color.saturation,
            brightness: note.color.brightness,
            alpha: 1.0
        )

        self.fillColor = color
        self.strokeColor = color.withAlphaComponent(0.8)
        self.lineWidth = 2.0
        self.glowWidth = 8.0

        self.position = CGPoint(x: position.x, y: position.y)
        self.zPosition = 1

        // Add pulsing animation
        let pulse = SKAction.sequence([
            SKAction.scale(to: 1.1, duration: 2.0),
            SKAction.scale(to: 1.0, duration: 2.0)
        ])
        self.run(SKAction.repeatForever(pulse))
    }

    required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
}

/// Panel showing info about a selected note
struct NoteInfoPanel: View {
    let note: Note

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(note.title)
                .font(.headline)

            Text("\(note.totalConnections) connections")
                .font(.caption)
                .foregroundColor(.secondary)

            if !note.allTags.isEmpty {
                Text(note.allTags.map { "#\($0)" }.joined(separator: " "))
                    .font(.caption)
                    .foregroundColor(.blue)
            }

            Text("Created: \(note.createdDate.formatted(date: .abbreviated, time: .omitted))")
                .font(.caption2)
                .foregroundColor(.secondary)
        }
        .padding()
        .background(.ultraThinMaterial)
        .cornerRadius(12)
    }
}
