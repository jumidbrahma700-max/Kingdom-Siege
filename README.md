# Kingdom Siege — Asset-ready Godot starter

Blank Godot 4 project for an original RPG / tactical kingdom defense game.

1. Extract the ZIP and import project.godot into Godot Project Manager.
2. F5 opens the empty Main scene. No gameplay code or new art is included.
3. The Tiny Swords Free Pack you supplied is organized locally into assets/spritesheets. All PNG and Aseprite source files are preserved byte-for-byte. 409 PNGs contain transparency; the single opaque water background tile is intentional. Mac metadata was excluded.
4. Keep the asset files private. The .gitignore protects these local files from accidental publication. In particular, don't publish or redistribute the standalone asset pack. See the creator's asset license at https://pixelfrog-assets.itch.io/tiny-swords and confirm the recruitment team's submission requirements for visual assets.
5. Commit your independently written gameplay work. The spritesheets folders retain .gitkeep placeholders in Git. Use the original asset pack to restore local artwork if needed.

## Folder organization
- assets/spritesheets/characters: unit type, then faction color.
- assets/spritesheets/buildings: building type, then faction color.
- assets/spritesheets/terrain: Tileset and Decorations.
- assets/spritesheets/resources: Gold, Meat, Wood, Tools.
- assets/spritesheets/effects: particles.
- assets/spritesheets/ui: game interface resources and original reference banners.
- assets/spritesheets/source_files: editable Aseprite files.
- scenes, scripts, data, docs, tests: ready for your own development.
