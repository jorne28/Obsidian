# Constellations

> A thinking playground for your Obsidian vault

**Constellations** is a native macOS app that transforms your Obsidian vault into an interactive, beautiful constellation of connected ideas. Instead of being a productivity tool, it's designed for playful exploration and serendipitous discovery.

![Constellations Hero](https://img.shields.io/badge/Platform-macOS_14+-blue?style=for-the-badge&logo=apple)
![Swift](https://img.shields.io/badge/Swift-5.9-orange?style=for-the-badge&logo=swift)
![License](https://img.shields.io/badge/License-MIT-green?style=for-the-badge)

## ✨ Features

### 🌌 Visual Network Display

- **Glowing Constellation**: Notes appear as stars with sizes based on their connections
- **Physics-Based Layout**: Smooth, natural positioning using force-directed graph algorithms
- **Color Coding**: Customizable colors by folder, tag, or date
- **Dark Theme**: Night sky aesthetic optimized for long viewing sessions
- **60fps Performance**: Smooth animations even with 1000+ notes

### 🎮 Interaction Modes

#### Exploration Mode (Default)

- **Click**: See note title, preview, and metadata
- **Double-Click**: Open note directly in Obsidian
- **Drag**: Temporarily reposition notes
- **Scroll/Pinch**: Zoom from bird's eye view to reading distance
- **Pan**: Navigate the constellation with mouse/trackpad

#### Shuffle to Reorganize

Access multiple layout algorithms:

- **Chronological**: Creation date spiral showing vault evolution
- **Frequency**: Most-connected notes at center
- **Random**: Fresh perspective on your ideas
- **Semantic**: ML-based clustering by content similarity (coming soon)

#### Collision Mode 🎲

A gamified way to discover connections:

1. App randomly selects two unconnected notes
2. View them side-by-side with highlighted excerpts
3. Find or create a conceptual connection
4. Click "Connect" to create bidirectional wikilinks
5. Tracks your "collisions solved" for motivation

#### Drawing Mode ✏️

Visually create connections:

1. Enable Drawing Mode
2. Hold Option/Alt key
3. Draw lines between notes with your mouse/trackpad
4. On release: Creates bidirectional wikilinks in markdown files
5. Watch the connection animate into the constellation

### 🕰️ Time Travel

- Slider to view vault at any point in time
- Watch your constellation grow and evolve
- See temporal clusters (notes created together)
- Understand your thinking patterns over time

### 🔔 Daily Constellation Widget

- Menu bar widget showing 2-3 random notes each day
- Notifications for notes unused >30 days
- One-click access to full constellation
- Gentle reminder of forgotten ideas

## 🚀 Getting Started

### Prerequisites

- macOS 14.0 (Sonoma) or later
- Xcode 15.0 or later
- An Obsidian vault with markdown files

### Building from Source

1. Clone the repository:

```bash
git clone https://github.com/yourusername/constellations.git
cd constellations
```

2. Open in Xcode:

```bash
open Package.swift
```

Or build with Swift Package Manager:

```bash
swift build -c release
```

3. Run the app:

```bash
swift run
```

### First Launch

1. Click "Open Vault" on the welcome screen
2. Navigate to your Obsidian vault folder
3. Select the folder and click "Open"
4. Watch your constellation come to life!

## 📖 How It Works

### Vault Parsing

Constellations reads your Obsidian vault and parses:

- **Markdown files** (`.md`) in any folder structure
- **Wikilinks**: `[[note title]]` and `[[note title|display]]`
- **YAML frontmatter**: For tags and metadata
- **Inline tags**: `#hashtag` and `#nested/tags`
- **File metadata**: Creation and modification dates

### Physics Engine

The constellation uses a force-directed graph algorithm:

- **Repulsion Forces**: All notes push away from each other
- **Spring Forces**: Connected notes attract each other
- **Centering Force**: Keeps the graph from drifting
- **Damping**: Smooth, natural-looking motion
- **Live Simulation**: Continues at low intensity for subtle movement

### Link Creation

When you create a link through the app:

1. **Drawing Mode**: Adds `[[Target Note]]` to source file
2. **Collision Mode**: Creates bidirectional links + optional connection note
3. **Markdown Integrity**: Preserves existing formatting
4. **Auto-Reload**: Updates constellation in real-time

## 🎨 Design Philosophy

### Aesthetic Goals

- Inspired by: Bloom (Brian Eno), Stellarium, nebula photography
- Soft glow and bloom effects on notes
- Gentle particle effects on interaction
- Smooth easing on all animations
- Optional ambient sound design

### Interaction Feel

- **Tactile and Responsive**: Haptic feedback when available
- **Generous Hit Targets**: Easy to click even when zoomed out
- **Satisfying Micro-Animations**: Every interaction feels good
- **Never Punishing**: Can't break anything, encourages experimentation

### Success Metrics

The app succeeds when users:

- Open it "just to look" without a specific task
- Discover connections they never noticed
- Feel excited rather than anxious about note volume
- Describe it as "beautiful" and "surprising"
- Use it during creative blocks for inspiration

## ⚙️ Settings

Access via **Constellations → Settings** or `⌘,`

### Vault Settings

- Change vault location
- Reload vault data
- Exclude specific folders

### Appearance

- Color scheme: By Folder, Tag, or Date
- Customize color palettes
- Adjust glow intensity
- Toggle sound effects

### Physics Parameters

- Spring strength (connection pull)
- Repulsion strength (note separation)
- Damping (motion smoothness)
- Center gravity

## 🏗️ Architecture

```
Constellations/
├── Models/
│   ├── Note.swift           # Note data structure
│   ├── Link.swift           # Connection between notes
│   └── Vault.swift          # Vault container
├── Services/
│   ├── VaultParser.swift    # Markdown & wikilink parsing
│   ├── PhysicsEngine.swift  # Force-directed layout
│   └── LinkCreator.swift    # Link creation service
├── Views/
│   ├── ConstellationView.swift      # Main visualization
│   ├── CollisionModeView.swift      # Collision game UI
│   ├── TimeTravelView.swift         # Time travel UI
│   ├── DailyConstellationWidget.swift # Menu bar widget
│   └── SettingsView.swift           # Settings panel
└── ConstellationsApp.swift  # App entry point
```

## 🔧 Technical Details

### Performance Optimizations

- **Lazy Loading**: Only load visible notes when zoomed in
- **Level-of-Detail**: Distant notes render as simple circles
- **Efficient Graph**: O(n²) repulsion with spatial partitioning
- **Background Indexing**: Parse vault without blocking UI
- **Metal Rendering**: Hardware-accelerated graphics (planned)

### Supported Obsidian Features

- ✅ Wikilinks: `[[note]]` and `[[note|alias]]`
- ✅ YAML frontmatter tags
- ✅ Inline hashtags
- ✅ Folder structure
- ✅ Creation/modification dates
- ⏳ Block references (planned)
- ⏳ Embeds (planned)
- ⏳ Dataview queries (planned)

## 🤝 Contributing

Contributions are welcome! This project is in active development.

### Development Priorities

1. ✅ Core constellation visualization
2. ✅ Obsidian integration (read/write wikilinks)
3. ✅ Shuffle layouts
4. ✅ Collision Mode
5. ✅ Drawing Mode
6. ✅ Time Travel
7. ⏳ Polish and sound design
8. ⏳ Metal rendering for better performance
9. ⏳ Semantic clustering with ML
10. ⏳ Search with unexpected connections

### How to Contribute

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/amazing-feature`)
3. Commit your changes (`git commit -m 'Add amazing feature'`)
4. Push to the branch (`git push origin feature/amazing-feature`)
5. Open a Pull Request

## 📝 Roadmap

### v1.0 (Current)

- [x] Core constellation visualization
- [x] Physics-based layout
- [x] Exploration mode
- [x] Collision mode
- [x] Drawing mode
- [x] Time travel
- [x] Daily widget

### v1.1 (Next)

- [ ] Sound design and audio feedback
- [ ] Advanced visual effects (particles, trails)
- [ ] Semantic clustering with CoreML
- [ ] Search with "unexpected connections"
- [ ] Export constellation as image/video

### v2.0 (Future)

- [ ] Metal rendering for performance
- [ ] VR/AR mode for spatial exploration
- [ ] Collaborative constellations
- [ ] Plugin system for extensions
- [ ] Mobile companion app

## 📄 License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

## 🙏 Acknowledgments

- **Obsidian**: For creating an amazing note-taking ecosystem
- **Force-Directed Graphs**: D3.js and paper.js for inspiration
- **Visual Design**: Bloom by Brian Eno, Stellarium
- **Community**: All Obsidian users who inspired this project

## 💬 Support

- **Issues**: [GitHub Issues](https://github.com/yourusername/constellations/issues)
- **Discussions**: [GitHub Discussions](https://github.com/yourusername/constellations/discussions)
- **Twitter**: [@yourusername](https://twitter.com/yourusername)

---

**Remember**: This isn't a productivity tool. It's a *thinking playground* that makes intellectual connection-making feel like exploring space. ✨

Made with ❤️ for the Obsidian community
