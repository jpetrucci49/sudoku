<div align="center">

# Sudoku

**A clean, cross-platform Sudoku game built from a single codebase.**

![Status](https://img.shields.io/badge/status-work%20in%20progress-orange)
![iOS](https://img.shields.io/badge/iOS-planned-lightgrey?logo=apple&logoColor=white)
![Android](https://img.shields.io/badge/Android-planned-lightgrey?logo=android&logoColor=white)
![Web](https://img.shields.io/badge/Web-planned-lightgrey?logo=googlechrome&logoColor=white)
![Desktop](https://img.shields.io/badge/Desktop-planned-lightgrey?logo=windowsterminal&logoColor=white)

</div>

---

## About

One shared codebase that runs on **iOS, Android, web, and desktop**. This project is a **work in progress**, built to practice:

- **Cross-platform development**: one app that feels native on phones, browsers, and computers
- **Algorithms**: puzzle generation and backtracking search
- **Testing**: unit tests for the core game logic

> [!NOTE]
> The app is currently a "Hello, World" web scaffold. The features below are planned and not yet implemented.

## Planned features

| Feature | Description |
| --- | --- |
| **Runs everywhere** | iOS, Android, web, and desktop from one shared codebase |
| **Interactive board** | 9x9 grid with touch, mouse, and keyboard input |
| **Puzzle generation** | Easy, medium, and hard difficulty levels |
| **Real-time validation** | Highlights conflicts in rows, columns, and 3x3 boxes |
| **Solver and hints** | Backtracking solver that can complete a puzzle or give a hint |
| **Pencil marks** | Track candidate numbers in each cell |
| **Timer and saved progress** | Resume a game on any device |
| **Themes** | Light and dark modes |
| **Unit tests** | Coverage for validation, solver, and generator logic |

## Getting started

The current scaffold has no build step. Open `index.html` in a browser, or serve the folder locally:

```sh
npx serve .
```

## Roadmap

- [ ] Choose a cross-platform framework
- [ ] Render a 9x9 board
- [ ] Touch, mouse, and keyboard input
- [ ] Real-time conflict validation
- [ ] Puzzle generation with difficulty levels
- [ ] Backtracking solver and hint system
- [ ] Pencil marks
- [ ] Timer and saved progress across devices
- [ ] Light and dark themes
- [ ] Builds for iOS, Android, web, and desktop
- [ ] Unit tests for validation, solver, and generator
